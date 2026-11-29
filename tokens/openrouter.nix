{main-user,...}: {
	age.secrets."openrouter-token" = {
		file = ../secrets/openrouter-token.age;
		owner = main-user;
		group = "users";
	};
}
