{pkgs, lib, ...}: {
	# Create and enable a local postgresql server to test and thinker with sql
	# Here is the connection string for vim's DB and DBUI
	# The service won't autostart to save resources
	# postgresql://brian@%2Frun%2Fpostgresql/brian
	services.postgresql = {
		enable = true;
		ensureUsers = [
			{
				name = "brian";
				ensureDBOwnership = true;
			}
		];
		ensureDatabases = [
			"brian"
		];
	};
	systemd.services.postgresql = {
		wantedBy = lib.mkForce [];
	};

	security.polkit = {
		enable = true;
		extraConfig = ''
			polkit.addRule(function(action, subject) {
					if (action.id == "org.freedesktop.systemd1.manage-units" &&
							subject.user == "brian" &&
							action.lookup("unit") == "postgresql.service"
							&&
							(action.lookup("verb") == "start" ||
							 action.lookup("verb") == "stop" ||
							 action.lookup("verb") == "restart" ||
							 action.lookup("verb") == "status")) {
					return polkit.Result.YES;
					}
					});
		'';
	};
}
