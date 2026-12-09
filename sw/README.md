# Software for the SX1255 HAT

This folder holds what the Raspberry Pi needs to use the HAT:

| Path | What |
|---|---|
| `overlay/sx1255-hat.dts` | Device tree overlay: SPI, I2S, ALSA sound card and GPIO names |
| `eeprom/sx1255-hat-eeprom.txt` | Contents of the ID EEPROM (vendor, product, GPIO settings) |
| `hat-eeprom.sh` | Tool that builds the overlay and the EEPROM image, writes and checks the EEPROM |

Supported boards: Raspberry Pi 3, 4, Zero and Zero 2 (all 40 pin boards with the BCM283x/BCM2711
peripherals). Tested on a Raspberry Pi 3 Model B with Raspberry Pi OS Lite (Debian 13 trixie, 64 bit).
The Raspberry Pi 5 is not tested.

## What the overlay does

The SX1255 is controlled over SPI and streams its I/Q samples over I2S. The overlay sets up both
and makes the HAT appear as a sound card:

| Function | Raspberry Pi | Linux |
|---|---|---|
| SX1255 control | SPI0, chip select CE0 (GPIO8) | `/dev/spidev0.0` |
| RX I/Q samples (SX1255 to Pi) | PCM / I2S, the SX1255 drives the clocks | ALSA `hw:SX1255,0` (capture) |
| TX I/Q samples (Pi to SX1255) | PCM / I2S | ALSA `hw:SX1255,1` (playback) |
| SX1255 RESET (active high) | GPIO25 | GPIO line `SX1255_RESET` |
| SX1255 DIO0, DIO1, DIO3 | GPIO24, GPIO23, GPIO22 | GPIO lines `SX1255_DIO0`, `SX1255_DIO1`, `SX1255_DIO3` |

The SX1255 is the I2S clock master: CK_OUT is the bit clock (GPIO18), DIO2 the frame clock (GPIO19).
One frame carries I and Q as two 32 bit words (ALSA format `S32_LE`, 2 channels). The sample rate is
set in the SX1255 over SPI (125, 250 or 500 kSa/s); the rate ALSA asks for does not matter, any
accepted value works. SPI0 has one chip select only, GPIO7 (CE1) stays free.

The GPIO lines have names, so a program or the command line can find them without numbers:

```sh
gpioinfo -c gpiochip0 | grep SX1255
gpioset -c gpiochip0 SX1255_RESET=1     # hold the SX1255 in reset
```

Note: the reset is on GPIO25. Programs written for other SX1255 boards may use another pin
(for example GPIO22, which is DIO3 here): give them offset 25.

## What the ID EEPROM is for

Every Raspberry Pi HAT carries a small EEPROM on the ID_SD/ID_SC pins (GPIO0/GPIO1). The Raspberry Pi
firmware reads it at each boot, before Linux starts, and then:

- loads the device tree overlay stored in the EEPROM, so the HAT works on a fresh Raspberry Pi OS
  without any file or line in `config.txt`,
- sets the GPIO pins of the HAT (function and pull-up/pull-down) as the EEPROM says,
- shows the vendor, the product and a unique ID of the board in `/proc/device-tree/hat/`.

The HAT uses the original HAT format (version 1) of the Raspberry Pi
[HAT specification](https://github.com/raspberrypi/hats). It stores the whole compiled overlay,
so the overlay does not have to be part of the Raspberry Pi kernel. The newer HAT+ format stores only
the name of an overlay that ships with Raspberry Pi OS; it can be used once `sx1255-hat` is part of
the Raspberry Pi kernel.

The image holds:

| Field | Value |
|---|---|
| vendor | `M17 Foundation` |
| product | `SX1255 HAT rev B` |
| product ID | `0x1255` |
| product version | `0x0002` (revision B) |
| product UUID | random, new for every board |
| GPIO settings | SPI0 and PCM pins in ALT0, GPIO22-25 inputs with pull-down |
| device tree | `sx1255-hat.dtbo` (about 3 KiB of the 4 KiB EEPROM) |

The EEPROM (AT24C32D, I2C address 0x50) is write protected by a 1 kΩ pull-up on its WP pin.
To write it, connect test point **TP1 (WP)** to test point **TP2 (GND)** with a short wire; a solder
bridge does not work. Remove the wire after writing.

## Write the EEPROM

On the Raspberry Pi with the HAT plugged in:

1. Install the tools and get this repository:

   ```sh
   sudo apt install git device-tree-compiler raspi-utils-eeprom i2c-tools gpiod
   git clone https://github.com/M17-Project/SX1255_HAT-hw.git
   cd SX1255_HAT-hw/sw
   ```

2. Check that the EEPROM answers and that it is write protected:

   ```sh
   sudo ./hat-eeprom.sh check
   ```

   A new board reports `the EEPROM holds no HAT image` and `write protection: protected`.

3. Power the Raspberry Pi off. Connect TP1 to TP2 with a wire. Power it on.

4. Write the EEPROM:

   ```sh
   sudo ./hat-eeprom.sh write
   ```

   The tool builds the overlay and a new image with a new UUID, refuses to go on if the EEPROM is
   still protected, writes it and reads it back to compare.

5. Power the Raspberry Pi off. Remove the wire. Power it on.

6. Check the result:

   ```sh
   sudo ./hat-eeprom.sh check
   ```

   It must show the contents above, `loaded at boot: SX1255 HAT rev B` and
   `write protection: protected`. The firmware log tells the same:

   ```sh
   sudo vclog -m | grep "HAT overlay"      # Loaded HAT overlay
   arecord -l | grep SX1255
   ```

Do not leave the wire in place: a stray write could then damage the image.

## Without a written EEPROM

A board without a written EEPROM (revision A has none) can load the same overlay from the SD card:

```sh
sudo ./hat-eeprom.sh install-overlay    # copies the overlay to /boot/firmware/overlays, edits config.txt
sudo reboot
```

`sudo ./hat-eeprom.sh remove-overlay` undoes it. Remove it before you use a board with a written
EEPROM, or the overlay is loaded twice.

To try a change of the overlay, build it with `./hat-eeprom.sh build` and install it this way first;
write the EEPROM when it works.

## First test

With the overlay loaded:

```sh
ls /dev/spidev0.0
arecord -l | grep SX1255        # card SX1255, device 0
aplay -l | grep SX1255          # card SX1255, device 1
```

Configure the SX1255 with [libsx1255](https://github.com/M17-Project/libsx1255) or
[sx1255-spi](https://github.com/M17-Project/LinHT-utils/tree/main/sx1255) (reset on GPIO25, see above),
then record I/Q samples:

```sh
arecord -D hw:SX1255,0 -f S32_LE -c 2 -r 48000 -t raw -d 5 iq.raw
```

The recording only runs while the SX1255 sends clocks, that is after its sample rate was set.

## License

The files in this folder are software and are licensed under the GNU General Public License
version 2 (`SPDX-License-Identifier: GPL-2.0` in each file), as the device tree overlays of the
Linux kernel. The hardware design in the rest of the repository keeps its CC BY-NC-SA 4.0 license.
