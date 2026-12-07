{pkgs, config, main-user, lib, ...}:
let inherit (config.users.users.${main-user}) home;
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
	};
	
	#================================[ GPUoc ]===================================
	# Enable overclocking for amdgpu
	hardware.amdgpu.overdrive = {
		enable = true;
		ppfeaturemask = "0xffffffff";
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
		environment = {
			STEAMVR_LH_ENABLE = "1";
			XRT_COMPOSITOR_DESIRED_MODE = "0"; # 0 for 2560*2560 | 1 for 1920 * 1920
			# XRT_COMPOSITOR_SCALE_PERCENTAGE = "100"; Leave as default
			XRT_COMPOSITOR_COMPUTE = "1";
			XRT_CURATED_GUI = "1";
			XRT_DEBUG_GUI = "1";

			# Exit on idle
			# IPC_EXIT_WHEN_IDLE = "1";
			# IPC_EXIT_WHEN_IDLE_DELAY_MS = "5000";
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
			"${home}/Xrizer" = {
				L = {
					group = "users";
					user = main-user;
					mode = "0444";
					argument = "${pkgs.xrizer}/lib/xrizer";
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
					argument = "${home}/.local/share/Steam/steamapps/common/SteamVR/steamxr_linux64.json";
				};
			};
			"${home}/.config/openvr/openvrpaths.vrpath" = {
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
		};
	};
}
