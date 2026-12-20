{ pkgs, ... }:
{
	# Naya Create keyboard (OpenFlow): USB serial ports reachable by the logged-in
	# user. home-manager cannot install udev rules, so the system side owns them.
	# The 70- numbering matters: 73-seat-late.rules only converts a uaccess tag
	# into an ACL when the tag is already set, and services.udev.extraRules would
	# land in 99-local.rules — after 73-seat-late — too late.
	services.udev.packages = [ pkgs.openflow-udev ];
}