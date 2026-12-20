prev: final:
let build = { fetchurl, dpkg, stdenvNoCC }:
	stdenvNoCC.mkDerivation rec {
		pname = "openflow-udev-rules";
		version = "0.7.1";
		# The rules file is extracted verbatim from the same .deb the
		# home-manager openflow package builds from, so it never drifts from
		# what upstream ships. version and hash must track
		# home-manager/pkgs/openflow.nix.
		src = fetchurl {
			url = "https://github.com/create-collective/openflow/releases/download/openflow-v${version}/OpenFlow-${version}-linux-amd64.deb";
			hash = "sha256-clobrkOJrBCI6PDI63SVPhlnroF+R+ONgA9G3g7GHjM=";
		};
		nativeBuildInputs = [ dpkg ];
		dontConfigure = true;
		dontBuild = true;
		unpackPhase = ''
			runHook preUnpack
			dpkg-deb -x $src .
			runHook postUnpack
		'';
		installPhase = ''
			runHook preInstall
			install -Dm644 usr/lib/udev/rules.d/70-openflow.rules $out/lib/udev/rules.d/70-openflow.rules
			runHook postInstall
		'';
	};
in {
	openflow-udev = build {
		inherit (prev) fetchurl dpkg stdenvNoCC;
	};
}