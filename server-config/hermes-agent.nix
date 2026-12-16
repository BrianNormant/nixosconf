{
	services.hermes-agent = {
		enable = true;
		addToSystemPackages = true;
		settings.model = {
			base_url = "http://127.0.0.1:11434/v1";
			default = "Qwen3.8";
		};
	};
}
