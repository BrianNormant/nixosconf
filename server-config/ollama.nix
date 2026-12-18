{pkgs, main-user, ...}:
let
	# Never let llama.cpp shrink itself to fit; an offload that does not fit must fail.
	onGpu = {
		n-gpu-layers = 99;
		fit = "off";
	};
in {
	services.llama-cpp = {
		enable = true;
		package = pkgs.llama-cpp-vulkan;
		settings = {
			host = "127.0.0.1";
			port = 11434;
			parallel = 1;
			models-preset = (pkgs.formats.ini { }).generate "models-preset.ini" {
				"Qwen3.8" = onGpu // {
					hf-repo = "unsloth/Qwen3.8-27B-GGUF";
					hf-file = "Qwen3.8-27B-UD-Q4_K_M.gguf";
					# Hermes refuses any model under a 64k window, and 64k of q8_0 KV does not
					# fit beside the weights on 24 GiB: q4_0 KV is the only way to serve it.
					ctx-size = 81920;
					flash-attn = "on";
					cache-type-k = "q4_0";
					cache-type-v = "q4_0";
				};
				"Qwen4" = onGpu // {
					hf-repo = "unsloth/Qwen4-35B-A3B-GGUF";
					hf-file = "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
					# UD-IQ4_XS is 19.1 GiB of weights, the highest Qwen4 tier that fits
					# beside 81920 of context on 24 GiB (Q4_K_M is 22.0 and does not). The
					# 11.5 GiB PLE engram in shard 2 is a sparse lookup: it stays on the
					# NVMe and is faulted in per token instead of being resident.
					ctx-size = 81920;
					flash-attn = "on";
					cache-type-k = "q4_0";
					cache-type-v = "q4_0";
					load-mode = "mmap";
					lazy-mode = "on";
					override-tensor = "per_layer_token_embd=CPU";
					# The MTP head is built into every unsloth quant, so no extra
					# download: it loads only for drafting (0.5-1.7 GiB by quant
					# against the ~2.4 GiB free at 81920 ctx). Depth 2 is the Qwen4
					# starting point; if the head does not fit, drop ctx before
					# reaching for a smaller quant.
					spec-type = "draft-mtp";
					spec-draft-n-max = 2;
				};
				"QwenUncensored" = onGpu // {
					hf-repo = "JonathanColetti/Qwen3.8-27B-Uncensored-GGUF";
					hf-file = "Qwen3.8-27B-Uncensored-noMTP-Q4_K_M.gguf";
					temp = "0.8";
					reasoning = "off";
					ctx-size = 8192;
					flash-attn = "on";
					cache-type-k = "q8_0";
					cache-type-v = "q8_0";
				};
				"SweepEdit" = onGpu // {
					# iGPU (Ryzen 7900X3D, RADV RAPHAEL): keeps the 7900 XTX free for the 27B models.
					device = "Vulkan1";
					hf-repo = "sweepai/sweep-next-edit-1.5B";
					hf-file = "sweep-next-edit-1.5b.q8_0.v2.gguf";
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
