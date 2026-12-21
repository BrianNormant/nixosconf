{pkgs, lib, main-user, ...}:
{
	services = {
		lact.enable = true;
	};
	hardware.amdgpu.overdrive.enable = true;
	boot.kernel.sysctl = {
		"vm.swappiness" = 10; # keep swap thrash out of frame times
	};
}
