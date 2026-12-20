{pkgs, config, main-user, lib, ...}:
let
	inherit (config.users.users.${main-user}) home;

	# amdgpu power profile knob, by profile name. card1 is the RX 7900 XTX but
	# DRM card numbering is not stable across boots, so match the PCI ID; the
	# iGPU exposes no pp_power_profile_mode anyway. The active profile is
	# marked with a '*' glued to its name (COMPUTE*), hence the stripping.
	# Tools are pinned by store path: the callers' PATH is a systemd unit
	# environment, not a login shell.
	gpuPowerProfile = pkgs.writeShellScript "gpu-power-profile" ''
		found=0
		for sys in /sys/class/drm/card*/device; do
			${pkgs.gnugrep}/bin/grep -q "PCI_ID=1002:744C" "$sys/uevent" 2>/dev/null || continue
			found=1
			mode="$sys/pp_power_profile_mode"
			index=$(${pkgs.gawk}/bin/awk -v p="$1" '{ n = $2; sub(/[ *:]+$/, "", n); if (n == p) { print $1; exit } }' "$mode" 2>/dev/null)
			[ -n "$index" ] || { echo "gpu-power-profile: no '$1' profile on $sys" >&2; exit 1; }
			echo "$index" > "$mode"
		done
		[ "$found" = 1 ] || { echo "gpu-power-profile: no RX 7900 XTX (1002:744C) found" >&2; exit 1; }
	'';

	# monado.service is socket-activated and exits once no XR client has talked
	# to it for IPC_EXIT_WHEN_IDLE_DELAY_MS, so its lifetime is exactly one VR
	# session. llama-cpp lives in the system manager; the polkit rule below is
	# what lets this user-session script stop and start it, and the sudoers
	# rule lets it write the GPU power profile.
	llamaCppVrGuard = pkgs.writeShellScript "llama-cpp-vr-guard" ''
		state="$XDG_RUNTIME_DIR/llama-cpp-vr.paused"
		case "$1" in
			session-start)
				# A deliberately stopped llama-cpp stays stopped.
				if systemctl is-active --quiet llama-cpp.service; then
					touch "$state"
					systemctl stop llama-cpp.service
				fi
				;;
			session-end)
				if [ -e "$state" ]; then
					rm "$state"
					systemctl start llama-cpp.service
				fi
				;;
		esac
	'';
in {
	#================================[ Kernel ]===================================
	boot = {
		kernelPackages = pkgs.linuxPackages_7_3;
		kernelPatches = [
			{
				name = "beyond_patch";
				patch = ./bigscreen-beyond-kernel.patch;
			}
		];
		kernelParams = [ "amdgpu.tmz=0" "amdgpu.dcdebugmask=0x10" "amdgpu.gpu_recovery=1" ];
	};
	
	#================================[ GPUoc ]===================================
	# Enable overclocking for amdgpu
	hardware.amdgpu.overdrive = {
		enable = true;
		ppfeaturemask = "0xfffd7fff";
	};


	#================================[ Monado ]===================================
	services = {
		udev.extraRules = ''
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="35bd", ATTRS{idProduct}=="0101", MODE="0666"
		'';
		monado = {
			package = pkgs.monado;
			enable = true;
			highPriority = true;
			defaultRuntime = true;
		};
	};

	systemd.user.services.monado = {
		wantedBy = lib.mkForce [];
		path = [ "/run/current-system/sw" ];
		serviceConfig = {
			# Free the GPU before the compositor claims it, and hand it back when
			# the session ends. The '-' keeps a guard failure from blocking monado.
			ExecStartPre = [
				"-${llamaCppVrGuard} session-start"
				"-/run/wrappers/bin/sudo -n ${gpuPowerProfile} VR"
			];
			ExecStopPost = "-${llamaCppVrGuard} session-end";
		};
		environment = {
			STEAMVR_LH_ENABLE = "1";
			# XRT_COMPOSITOR_SCALE_PERCENTAGE = "100"; Leave as default
			XRT_COMPOSITOR_COMPUTE = "1";
			XRT_CURATED_GUI = "1";
			XRT_DEBUG_GUI = "0";

			U_PACING_COMP_MIN_TIME_MS = "8";
			U_PACING_APP_USE_MIN_FRAME_PERIOD = "1";

			# Exit on idle
			# IPC_EXIT_WHEN_IDLE = "1";
			IPC_EXIT_WHEN_IDLE_DELAY_MS = "10000";
		};
	};

	# The VR guard runs in the user session and needs to start and stop the
	# system llama-cpp unit.
	security.polkit.extraConfig = ''
		polkit.addRule(function(action, subject) {
			if (action.id == "org.freedesktop.systemd1.manage-units" &&
					subject.user == "${main-user}" &&
					action.lookup("unit") == "llama-cpp.service" &&
					(action.lookup("verb") == "start" ||
					 action.lookup("verb") == "stop")) {
				return polkit.Result.YES;
			}
		});
	'';

	# The guard runs unprivileged in the user session but the profile knob is
	# root-only. The script only ever writes an index read back from the
	# driver's own pp_power_profile_mode table.
	security.sudo.extraRules = [
		{
			users = [ main-user ];
			commands = [
				{
					command = "${gpuPowerProfile}";
					options = [ "NOPASSWD" ];
				}
			];
		}
	];

	# llama-cpp runs as a DynamicUser with PrivateUsers and
	# ProtectKernelTunables, so a hook inside that unit cannot write /sys at
	# all. A root oneshot runs ahead of it instead, on every start including
	# boot, and restores the COMPUTE baseline the session switched away from.
	systemd.services.llama-cpp.wants = [ "gpu-power-profile-compute.service" ];
	systemd.services.gpu-power-profile-compute = {
		description = "Switch the GPU to the COMPUTE power profile";
		before = [ "llama-cpp.service" ];
		serviceConfig = {
			Type = "oneshot";
			ExecStart = "${gpuPowerProfile} COMPUTE";
		};
	};

	#===========================[ OpenComposite && XRizer ]==============================
	systemd.tmpfiles.settings = {
		"11-vr" = {
			"${home}/OpenComposite" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${pkgs.opencomposite}/lib/opencomposite";
				};
			};
			"${home}/VapoR" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${pkgs.vapor}/lib/VapoR";
				};
			};
			"${home}/Xrizer" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${pkgs.xrizer}/lib/xrizer";
				};
			};
			"${home}/Xrizer32" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${pkgs.pkgsi686Linux.xrizer}/lib/xrizer";
				};
			};
			"${home}/.config/openxr/1/active_runtime-monado.json" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${pkgs.monado}/share/openxr/1/openxr_monado.json";
				};
			};
			"${home}/.config/openxr/1/active_runtime-steam.json" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${home}/.local/share/Steam/steamapps/common/SteamVR/steamxr_linux64_patched.json";
				};
			};
			"${home}/.config/openvr/openvrpaths.vrpath-monado" = {
				f = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = ''
{
	"config" : 
	[
		"${home}/.local/share/Steam/config"
	],
	"external_drivers" : 
	[
		"${home}/GamesSSD/SteamLibrary/steamapps/common/Bigscreen Beyond Driver"
	],
	"jsonid" : "vrpathreg",
	"log" :
	[
		"${home}/.local/share/Steam/logs"
	],
	"runtime" : 
	[
		"${home}/Xrizer/"
	],
	"version" : 1
}
						'';
					};
				};
			"${home}/.config/openvr/openvrpaths.vrpath-steam" = {
				f = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = ''
{
	"config" : 
	[
		"${home}/.local/share/Steam/config"
	],
	"external_drivers" : null,
	"jsonid" : "vrpathreg",
	"log" :
	[
		"${home}/.local/share/Steam/logs"
	],
	"runtime" : 
	[
		"${home}/.local/share/Steam/steamapps/common/SteamVR"
	],
	"version" : 1
}
						'';
					};
				};
		};
	};
}
