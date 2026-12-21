final: prev:
let
	# Proton Renegade is a fork of Valve's Proton bleeding-edge that carries
	# fixes Valve's Proton does not; it ships ready-made tarballs per release.
	proton-renegade-bin = final.mkProtonBinDerivation (finalAttrs: {
		steamDisplayName = "Proton Renegade";
		pname = "proton-renegade-bin";
		version = "11.0-20261218";
		variants."x86_64-linux" = {
			# The tarball's top-level directory, and the name inside compatibilitytool.vdf.
			toolName = "proton-renegade-${finalAttrs.version}";
			src = final.fetchzip {
				url = "https://github.com/Patola/Proton/releases/download/proton-renegade-${finalAttrs.version}/proton-renegade-${finalAttrs.version}.tar.xz";
				hash = "sha256-VuPsj4ixFcIAZAQH45vivwbRs+KIufb1tkSU9HWD2p4=";
			};
		};
		meta = {
			description = "Unofficial Proton build carrying game fixes Valve's Proton does not";
			homepage = "https://github.com/Patola/Proton";
			license = final.lib.licenses.bsd3;
		};
	});
in {
	inherit proton-renegade-bin;
}
