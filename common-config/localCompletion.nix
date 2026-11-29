{pkgs, main-user, ...}:
{
	services.llama-cpp = {
		enable = true;
		package = pkgs.llama-cpp-vulkan;
		settings = {
			host = "127.0.0.1";
			port = 11435;
			models-preset = (pkgs.formats.ini { }).generate "models-preset.ini" {
				"SweepEdit" = {
					hf-repo = "sweepai/sweep-next-edit-1.5B";
					hf-file = "sweep-next-edit-1.5b.q8_0.v2.gguf";
					sleep-idle-seconds = 160;
				};
			};
		};
	};
	systemd.services.llama-cpp = {
		environment = {
			XDG_CACHE_HOME = "/var/cache/llama-cpp";
			MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp";
		};
	};
}
