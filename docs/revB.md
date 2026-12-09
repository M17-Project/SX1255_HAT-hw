# SX1255 HAT revision B

Revision B is the current version of the board, for series production. It has the same size, the
same GPIO pins and the same SMA connectors as [revision A](revA.md). [The main page](../README.md)
lists the differences between the revisions.

![SX1255 HAT revision B, top side](images/sx1255-hat-revB.png)

![SX1255 HAT revision B, bottom side](images/sx1255-hat-revB-bottom.png)

## What is new in revision B

- All parts come from the shared [M17 KiCad library](https://github.com/M17-Project/M17_kicad_library)
  (git submodule `lib/`). Each part has its manufacturer, MPN, Mouser and LCSC numbers, so
  JLCPCB can assemble the board from its own stock.
- 4 layer board, JLCPCB stackup `JLC04101H-7628` (1.0 mm). The RF lines are 50 Ω
  grounded coplanar waveguides on the top layer over a solid ground plane, with a via fence.
- Passive parts are 0402. The RF inductors and capacitors are Murata high Q parts.
- ID EEPROM (AT24C32D, address 0x50) as the Raspberry Pi HAT specification requires. With a
  written EEPROM the Raspberry Pi loads the device tree overlay by itself. The ID_SD and ID_SC
  pull-ups are 3.9 kΩ and the WP pull-up is 1 kΩ. Connect test point TP1 (WP) to TP2 (GND) with
  a wire to write the EEPROM.
- The RF supply (+3V3_RF) comes from a low noise LDO (LP5907MFX-3.3) on the 5 V pins of the
  GPIO header, through a ferrite bead. Revision A used the 3.3 V supply of the Raspberry Pi.
  NCP163ASN330T1G and TPS7A2033PDBVR are drop-in alternates.
- TCXO: Epson TG2016SMN 32.0000M-MCGNNM3 (±0.5 ppm). The ECS-TXO-20CSMV4-320-AY of revision A
  fits the same footprint and is a drop-in alternate.
- A 100 pF capacitor connects the TCXO output to the SX1255 XTB pin, as in the Semtech reference
  design.
- DIO0, DIO1 and DIO3 of the SX1255 go to the GPIO header (in revision A they were not connected).
- Series resistors on the SPI, I2S and DIO lines are 120 Ω.
- The pinout table is printed on the bottom side.
- Device tree overlay and EEPROM image in [`sw/`](../sw/README.md).

## GPIO header

The pins of revision A are the same. DIO0, DIO1 and DIO3 are new.

| Header pin | Raspberry Pi | SX1255 |
|---|---|---|
| 19, 21, 23 | SPI0 MOSI, MISO, SCLK (GPIO10, 9, 11) | MOSI, MISO, SCK |
| 24 | SPI0 CE0 (GPIO8) | NSS |
| 22 | GPIO25 | RESET |
| 12 | PCM CLK (GPIO18) | CK_OUT |
| 35 | PCM FS (GPIO19) | DIO2 |
| 38 | PCM DIN (GPIO20) | I_OUT (RX I/Q) |
| 40 | PCM DOUT (GPIO21) | I_IN (TX I/Q) |
| 18 | GPIO24 | DIO0 |
| 16 | GPIO23 | DIO1 |
| 15 | GPIO22 | DIO3 |
| 27, 28 | ID_SD, ID_SC | ID EEPROM |
| 2, 4 | 5 V | LDO input (+3V3_RF) |

## Basic specifications

| Parameter                       | Value |
|---------------------------------|-------|
| Tuning range                    | 400 to 510 MHz (356 to 512 MHz out-of-spec, 512 MHz is the frequency register limit with the 32 MHz TCXO) |
| RF output power                 | +5 dBm typ. (1 dB compression point) |
| Baseband interface              | I2S (master) |
| Sample rate                     | 125, 250 or 500 kHz |
| Frequency synthesizer step size | ~30.5 Hz |
| RX gain range                   | 70 dB |
| Supply                          | 5 V from the GPIO header |
| Board                           | 65 x 30 mm, 4 layers, 1.0 mm |

See the [SX1255 datasheet](https://www.semtech.com/products/wireless-rf/lora-core/sx1255) for more details.

## Order the board

The release [`revB`](https://github.com/M17-Project/SX1255_HAT-hw/releases/tag/revB) has the
ZIP `SX1255_HAT-hw-revB.zip` with all files for the order. Choose one of two ways:

| File in the ZIP | One board | Panel of 4 boards |
|---|---|---|
| Gerbers | `fab/SX1255_HAT-hw_gerbers.zip` | `panel/SX1255_HAT-hw_panel_gerbers.zip` |
| Positions (CPL) | `fab/SX1255_HAT-hw_pos_jlcpcb.csv` | `panel/SX1255_HAT-hw_panel_pos_jlcpcb.csv` |
| BOM | `bom/SX1255_HAT-hw_bom_jlcpcb.csv` | `panel/SX1255_HAT-hw_panel_bom_jlcpcb.csv` |
| Use for | a few boards | 10 boards and more (Standard PCBA: Economic PCBA does not take V-cut panels) |
| Delivery format | single PCB | Panel by Customer (V-cuts, rails, fiducials are in the files) |

Settings in the JLCPCB order form for both ways:

- 4 layers, FR-4, 1.0 mm, impedance control with the stackup `JLC04101H-7628`.
- Outer copper 1 oz, inner copper 0.5 oz.
- Assembly on the top side only.
- J1, J2 (SMA) and J3 (GPIO socket) are not assembled. They are in the Mouser BOM
  (`bom/SX1255_HAT-hw_bom_mouser.csv`), and you solder them by hand.
- Choose the surface finish, the colours and the via covering as you like.

The `README.md` in the ZIP has every value of the order form,
the panel data and the parts list for Mouser.
If a part is not in stock, use a drop-in alternate from `bom/SX1255_HAT-hw_bom_alternates.csv`
in the release ZIP.

After the assembly, write the ID EEPROM ([`sw/README.md`](../sw/README.md)).

## Get the files

Clone the repository with the library submodule:

```sh
git clone --recursive https://github.com/M17-Project/SX1255_HAT-hw.git
```

If you cloned without `--recursive`, get the library:

```sh
git submodule update --init
```

## Build

Install KiCad 10 and KiKit, then run:

```sh
make
```

The build checks the design first. Any ERC or DRC violation stops the build.
Each part on the BOM must have a Mouser number. The outputs are in `build/`.
If a part is not in stock, use a drop-in alternate from `build/bom/SX1255_HAT-hw_bom_alternates.csv`.

To use the same tools as the CI, run the build in Docker:

```sh
make docker
```

To update the library, run `make lib-update`.

## Use the board
### Raspberry Pi setup
The device tree overlay, the ID EEPROM image and a tool to write it are in [`sw/`](../sw/README.md).
With a written EEPROM the Raspberry Pi firmware loads the overlay by itself: the HAT shows up as
`/dev/spidev0.0` and as the ALSA sound card `SX1255` (`hw:SX1255,0` capture = RX I/Q,
`hw:SX1255,1` playback = TX I/Q). [`sw/README.md`](../sw/README.md) explains how to write the EEPROM
and how to use the overlay on a board without one.

The board is tested on a Raspberry Pi 3. It should work on a Raspberry Pi 4 and a Raspberry Pi Zero
2 W, and most likely on a Raspberry Pi 5, which have the same GPIO header. Use a power supply of
at least 5 V 2.5 A for a Raspberry Pi 3 (the official one). With a weaker supply the Pi reports
under-voltage (`vcgencmd get_throttled`) and slows down its CPU. A Raspberry Pi 3 with the HAT and
without a heat sink reached 70 °C in a room while it received, and it throttles at 80 °C. Check
with `vcgencmd measure_temp` whether your Pi needs a heat sink for a station that runs for a long
time.

### RPi sample config code
Sample Raspberry Pi code for SX1255 control can be found [here](https://github.com/M17-Project/LinHT-utils/tree/main/sx1255).
The SX1255 RESET line of the HAT is GPIO25. Sample rate for both RX and TX can be set to 125, 250, or 500kHz.

RX/TX frequency setting (500kHz sample rate):
```
./sx1255-spi -s 500 -r 435000000 -t 438000000
```

### Example RX with ZeroMQ
```
arecord -t raw -f S32_LE -r 192000 -c 2 --device="hw:SX1255,0" | ./int_to_short | ./zmq-pub
```

In which `int_to_short` is a simple `int` to `short` format converter:
```C
while(1)
{
  ioctl(STDIN_FILENO, FIONREAD, &rcvd);
  if(rcvd>0)
  {
    if(read(STDIN_FILENO, inp, rcvd)==rcvd)
    {
      for(int i=0; i<rcvd; i+=8)
      {
        memcpy(&out[i/2  ], &inp[i  +2], 2);
        memcpy(&out[i/2+2], &inp[i+4+2], 2);
      }

      write(STDOUT_FILENO, out, rcvd/2);
    }
  }
}
```

### Example TX with ZeroMQ
```
./zmq-sub 192.168.50.243:17018 | aplay -t raw -f S32_LE -r 192000 -c 2 --device="hw:SX1255,1"
```

### Example GNU Radio flowgraphs
There are 2 demo flowgraphs available:
- [*cari_sx1255_rx_demo.grc*](https://github.com/M17-Project/CARI/blob/main/gr_demos/cari_sx1255_rx_demo.grc)
- [*cari_sx1255_multicarrier_tx_demo.grc*](https://github.com/M17-Project/CARI/blob/main/gr_demos/cari_sx1255_multicarrier_tx_demo.grc)

The RX demo also provides a set of sinc compensating FIR filter taps through the `Decimating FIR Filter` block.

