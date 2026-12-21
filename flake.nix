{
	inputs = {
		nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
		nixpkgs-xr.url = "github:nix-community/nixpkgs-xr";
		portfolio.url = "github:BrianNormant/portfolio";
		winapps.url = "github:winapps-org/winapps";
		agenix.url = "github:ryantm/agenix";
		nix-minecraft.url = "github:Infinidoge/nix-minecraft";
	};

	outputs = inputs@{nixpkgs, ... }: {
		nixosConfigurations =
		let
			system = "x86_64-linux";
			overlays = i: {
				nixpkgs = {
					overlays =
						# every overlay in custom-pkgs/, each file being a `final: prev:` attrset
						map (f: import f) (nixpkgs.lib.filter (nixpkgs.lib.hasSuffix ".nix") (nixpkgs.lib.filesystem.listFilesRecursive ./custom-pkgs))
						++ [
							(final: prev: {
								inherit (inputs.winapps.packages.${system}) winapps;
								inherit (inputs.winapps.packages.${system}) winapps-launcher;
								inherit (inputs.agenix.packages.${system}) agenix;
							})
							inputs.nix-minecraft.overlay
						];
				};
			};
			mkNixos = {user, hostname, modules}: nixpkgs.lib.nixosSystem {
				inherit system modules;
				specialArgs = { main-user = user; inherit hostname; };
			};
		in import ./configuration.nix {
			inherit mkNixos;
			inherit inputs;
			inherit overlays;
		};
	};
}
