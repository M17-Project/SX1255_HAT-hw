#!/bin/sh
# SPDX-License-Identifier: GPL-2.0
#
# Build, write and check the ID EEPROM of the SX1255 HAT on a Raspberry Pi.
# See sw/README.md for the background and the whole procedure.
#
#   hat-eeprom.sh build            build overlay/sx1255-hat.dtbo and build/sx1255-hat.eep
#   sudo hat-eeprom.sh check       read the EEPROM, show its contents, test the write protection
#   sudo hat-eeprom.sh write       build a new image (new UUID) and write it (WP must be bridged)
#   sudo hat-eeprom.sh install-overlay   for a HAT without a written EEPROM: load the overlay
#                                  from /boot/firmware/overlays through config.txt
#   sudo hat-eeprom.sh remove-overlay    undo install-overlay
#
# Needs: device-tree-compiler, raspi-utils-eeprom (eepmake, eepdump, eepflash.sh), i2c-tools.

set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
DTS="$HERE/overlay/sx1255-hat.dts"
SETTINGS="$HERE/eeprom/sx1255-hat-eeprom.txt"
OUT="$HERE/build"
DTBO="$OUT/sx1255-hat.dtbo"
EEP="$OUT/sx1255-hat.eep"

BUS=9            # software I2C on GPIO0/GPIO1 (ID_SD/ID_SC), as eepflash.sh uses it
ADDR=0x50        # HAT ID EEPROM address
TYPE=24c32       # AT24C32D, 4 KiB
TEST_ADDR_HI=0x0f
TEST_ADDR_LO=0xff   # last byte of the EEPROM, beyond the image

BOOT=/boot/firmware
[ -d "$BOOT/overlays" ] || BOOT=/boot
CONFIG="$BOOT/config.txt"
MARK="# SX1255 HAT overlay (hat-eeprom.sh install-overlay)"

die() { echo "error: $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "$1 not found; install: sudo apt install $2"; }
need_root() { [ "$(id -u)" = 0 ] || die "run as root (sudo $0 $1)"; }

build() {
	need dtc device-tree-compiler
	need eepmake raspi-utils-eeprom
	mkdir -p "$OUT"
	dtc -@ -q -I dts -O dtb -o "$DTBO" "$DTS"
	# product_uuid is zero in the settings, so eepmake makes a new UUID each time
	eepmake -v1 "$SETTINGS" "$EEP" "$DTBO" >/dev/null
	size=$(wc -c < "$EEP")
	[ "$size" -le 4096 ] || die "$EEP is $size bytes, the EEPROM holds 4096"
	echo "built $DTBO ($(wc -c < "$DTBO") bytes)"
	echo "built $EEP ($size bytes of 4096)"
}

id_bus() {
	need i2ctransfer i2c-tools
	modprobe i2c_dev
	if [ ! -e /dev/i2c-$BUS ]; then
		dtoverlay i2c-gpio i2c_gpio_sda=0 i2c_gpio_scl=1 bus=$BUS
		sleep 1
	fi
	[ -e /dev/i2c-$BUS ] || die "I2C bus $BUS on GPIO0/GPIO1 did not appear"
	i2ctransfer -f -y $BUS w2@$ADDR 0x00 0x00 r1 >/dev/null 2>&1 \
		|| die "no EEPROM answers at $ADDR on the ID pins (is the HAT seated?)"
}

read_byte() { i2ctransfer -f -y $BUS w2@$ADDR $TEST_ADDR_HI $TEST_ADDR_LO r1; }

# Prints "protected" or "writable". Writes one test byte to the last address
# and puts the old value back if the write went through.
wp_state() {
	old=$(read_byte)
	if [ "$old" = 0x5a ]; then new=0xa5; else new=0x5a; fi
	i2ctransfer -f -y $BUS w3@$ADDR $TEST_ADDR_HI $TEST_ADDR_LO $new 2>/dev/null || true
	sleep 0.02
	now=$(read_byte)
	if [ "$now" = "$old" ]; then
		echo protected
	else
		i2ctransfer -f -y $BUS w3@$ADDR $TEST_ADDR_HI $TEST_ADDR_LO "$old"
		sleep 0.02
		echo writable
	fi
}

show() {
	tmp=$(mktemp -d)
	eepflash.sh -y -r -t=$TYPE -d=$BUS -a=${ADDR#0x} -f="$tmp/read.eep" >/dev/null 2>&1
	if [ "$(head -c 4 "$tmp/read.eep")" = "R-Pi" ]; then
		eepdump "$tmp/read.eep" "$tmp/read.txt" >/dev/null 2>&1 || true
		grep -E '^(product_uuid|product_id|product_ver|vendor|product) ' "$tmp/read.txt" || true
		grep -c '^setgpio' "$tmp/read.txt" | sed 's/^/GPIO settings: /'
		grep -q '^dt_blob' "$tmp/read.txt" && echo "device tree overlay: present"
	else
		echo "the EEPROM holds no HAT image (blank or foreign data)"
	fi
	rm -rf "$tmp"
}

check() {
	need_root check
	need eepflash.sh raspi-utils-eeprom
	need eepdump raspi-utils-eeprom
	id_bus
	echo "EEPROM contents:"
	show | sed 's/^/  /'
	if [ -d /proc/device-tree/hat ]; then
		echo "loaded at boot: $(tr -d '\0' < /proc/device-tree/hat/product)," \
			"UUID $(tr -d '\0' < /proc/device-tree/hat/uuid)"
	else
		echo "loaded at boot: no HAT EEPROM was read at the last boot"
	fi
	state=$(wp_state)
	echo "write protection: $state"
	[ "$state" = protected ] || echo "  remove the wire between TP1 and TP2 to protect the EEPROM"
}

write() {
	need_root write
	need eepflash.sh raspi-utils-eeprom
	build
	id_bus
	if [ "$(wp_state)" != writable ]; then
		echo "The EEPROM is write protected. Power the Pi off, connect test point TP1 (WP)"
		echo "to TP2 (GND) with a wire, power on and run this command again."
		exit 1
	fi
	eepflash.sh -y -w -t=$TYPE -d=$BUS -a=${ADDR#0x} -f="$EEP" >/dev/null 2>&1
	eepflash.sh -y -r -t=$TYPE -d=$BUS -a=${ADDR#0x} -f="$OUT/readback.eep" >/dev/null 2>&1
	cmp -s -n "$(wc -c < "$EEP")" "$EEP" "$OUT/readback.eep" || die "read back differs from $EEP"
	echo "written and verified:"
	show | sed 's/^/  /'
	if grep -q "^$MARK" "$CONFIG" 2>/dev/null; then
		echo "note: config.txt still loads the overlay from the SD card; run: sudo $0 remove-overlay"
	fi
	echo "Next: power off, remove the wire between TP1 and TP2, power on, run: sudo $0 check"
}

install_overlay() {
	need_root install-overlay
	build
	cp "$DTBO" "$BOOT/overlays/sx1255-hat.dtbo"
	if ! grep -q "^$MARK" "$CONFIG"; then
		printf '\n%s\ndtoverlay=sx1255-hat\ngpio=22-25=ip,pd\n' "$MARK" >> "$CONFIG"
	fi
	echo "installed $BOOT/overlays/sx1255-hat.dtbo and added it to $CONFIG; reboot to load it"
}

remove_overlay() {
	need_root remove-overlay
	rm -f "$BOOT/overlays/sx1255-hat.dtbo"
	sed -i -e "/^$MARK\$/d" -e '/^dtoverlay=sx1255-hat$/d' -e '/^gpio=22-25=ip,pd$/d' "$CONFIG"
	# drop the empty lines that install-overlay left at the end of the file
	sed -i -e ':a' -e '/^\n*$/{$d;N;ba' -e '}' "$CONFIG"
	echo "removed the overlay from $BOOT; reboot to load it from the HAT EEPROM only"
}

case "${1:-}" in
	build) build ;;
	check) check ;;
	write) write ;;
	install-overlay) install_overlay ;;
	remove-overlay) remove_overlay ;;
	*) sed -n '4,15p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
