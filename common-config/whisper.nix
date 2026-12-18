{pkgs, ...}: let
	# Same pinned models as the upstream download script, so a transcription
	# never depends on a hand-run fetch; they land under /etc/whisper.
	model = name: hash:
		pkgs.fetchurl {
			url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-${name}.bin";
			inherit hash;
		};
in {
	# CPU by default: whisper is a one-shot CLI beside a resident Qwen4, and
	# the dGPU's 24 GiB are worth more to the LLM.
	environment.systemPackages = [pkgs.whisper-cpp];

	environment.etc = {
		"whisper/ggml-base.bin".source = model "base" "sha256-YO1bw90U7qhWST0zQ0m0BXgt3K8AKNS130CINF+6Lv4=";
		"whisper/ggml-small.bin".source = model "small" "sha256-G+OpsgY4Z7k35k4ux0gzZKeZF+FX+pjF2UtcH//qmHs=";
	};
}
