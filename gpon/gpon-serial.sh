#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Read the GPON serial number of this unit from the vendor's "factory_conf",
# which is a file in a UBI volume on the partition "ptdata". Nothing is written:
# the script stops if the partition is writable, so UBI attaches it read-only,
# and the volume is mounted read-only. It reads the key GponSN and no other.
#
# usage: gpon-serial.sh		says whether there is one, without showing it
#	 gpon-serial.sh -p	prints it, for a configuration script on the router
#
# Never put the output into a log, an issue or a repository. NOT RUN ON HARDWARE.

PART=ptdata
KEY=GponSN

die() { echo "gpon-serial: $*" >&2; exit 1; }

num=$(sed -n "s/^mtd\([0-9]*\):.*\"$PART\"\$/\1/p" /proc/mtd)
[ -n "$num" ] || die "no partition $PART"
flags=$(cat "/sys/class/mtd/mtd$num/flags") || die "no flags of $PART"
[ $((flags & 0x400)) = 0 ] || die "$PART is writable, set read-only in the device tree"

ubi= mnt=
cleanup() {
	[ -z "$mnt" ] || { umount "$mnt" 2>/dev/null; rmdir "$mnt"; }
	[ -z "$ubi" ] || ubidetach -p "/dev/mtd$num" > /dev/null 2>&1
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

dev=
for d in /sys/class/ubi/ubi[0-9]*; do
	[ -e "$d/mtd_num" ] && [ "$(cat "$d/mtd_num")" = "$num" ] && dev=${d##*/}
done
if [ -z "$dev" ]; then
	ubiattach -p "/dev/mtd$num" > /dev/null || die "cannot attach $PART"
	ubi=1
	for d in /sys/class/ubi/ubi[0-9]*; do
		[ -e "$d/mtd_num" ] && [ "$(cat "$d/mtd_num")" = "$num" ] && dev=${d##*/}
	done
fi
[ "$(cat "/sys/class/ubi/$dev/ro_mode")" = 1 ] || die "$PART is not attached read-only"

mnt=$(mktemp -d) || exit 1
sn=
for v in /sys/class/ubi/"$dev"_*; do
	[ -e "$v/name" ] || continue
	mount -t ubifs -o ro "/dev/${v##*/}" "$mnt" 2>/dev/null || continue
	f=$(find "$mnt" -name factory_conf -type f | head -n 1)
	# KEY=value, KEY value, KEY="value" or <KEY>value</KEY>
	[ -z "$f" ] || sn=$(sed -n "s,</.*,,;s/.*\b$KEY\b[\"'>]*[[:space:]]*[=: ]*[[:space:]\"']*\([0-9A-Za-z]*\).*/\1/p" "$f" | head -n 1)
	umount "$mnt"
	[ -z "$sn" ] || break
done
[ -n "$sn" ] || die "no $KEY found"

# Four letters and eight digits, or all of it as sixteen digits.
echo "$sn" | grep -qE '^([A-Za-z0-9]{4}[0-9A-Fa-f]{8}|[0-9A-Fa-f]{16})$' ||
	die "$KEY has ${#sn} characters, that is no GPON serial number"
if [ "$1" = -p ]; then echo "$sn"; else echo "$KEY found, ${#sn} characters"; fi
