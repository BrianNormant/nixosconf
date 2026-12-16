{...}: {
	age.secrets."hermes-webapp-auth" = {
		file = ../secrets/hermes-webapp-auth.age;
		owner = "brian";
		group = "users";
	};
	age.secrets."hermes-env" = {
		file = ../secrets/hermes-env.age;
		owner = "brian";
		group = "users";
	};
}
