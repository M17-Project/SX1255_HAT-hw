[![CC BY-NC-SA 4.0][cc-by-nc-sa-shield]][cc-by-nc-sa]

# SX1255_HAT-hw

Raspberry Pi Zero shield (HAT) with the Semtech SX1255 RF transceiver: 400 to 510 MHz,
I/Q samples over I2S, RX and TX on two SMA connectors. It fits all Raspberry Pi boards with the
40 pin GPIO header.

## Revisions

There are two revisions of the board. The revision is printed on the top side, under
"SX1255 Shield". **For a new build, order revision B.** The files of revision A stay
available for everybody who has or builds the first version.

| | Revision A (2025) | Revision B (2026) |
|---|---|---|
| | ![Revision A](docs/images/sx1255-hat-revA.png) | ![Revision B](docs/images/sx1255-hat-revB.png) |
| Manual | [docs/revA.md](docs/revA.md) | [docs/revB.md](docs/revB.md) |
| Design files | tag [`revA`](https://github.com/M17-Project/SX1255_HAT-hw/tree/revA) | tag [`revB`](https://github.com/M17-Project/SX1255_HAT-hw/tree/revB), branch `main` |
| Files to order | release [`revA`](https://github.com/M17-Project/SX1255_HAT-hw/releases/tag/revA) | release [`revB`](https://github.com/M17-Project/SX1255_HAT-hw/releases/tag/revB): ZIP with one board and a panel of 4 |

### Differences

| | Revision A | Revision B |
|---|---|---|
| Layers, thickness | 2, 1.6 mm | 4, 1.0 mm (JLCPCB stackup `JLC04101H-7628`) |
| RF lines | top layer, 1.6 mm over the bottom ground | 50 Ω grounded coplanar waveguide over a solid ground plane, via fence |
| Passive parts | 0603 | 0402, Murata high Q parts in the RF path |
| RF supply | 3.3 V of the Raspberry Pi | own low noise LDO (LP5907) from the 5 V pins |
| TCXO | ECS-TXO-20CSMV4-320-AY (±2.5 ppm) | Epson TG2016SMN MCGNNM3 (±0.5 ppm), the ECS part fits too |
| TCXO to XTB | direct | 100 pF, as in the Semtech reference design |
| ID EEPROM | no, add the overlay in `config.txt` | yes (HAT specification), the overlay loads by itself |
| SX1255 DIO0, DIO1, DIO3 | not connected | on GPIO24, GPIO23, GPIO22 |
| Pinout table | no | printed on the bottom side |
| Part numbers | values only | manufacturer, MPN, Mouser and LCSC numbers, alternates |
| Fabrication files | made by hand | made by the CI, with a JLCPCB panel |

The SPI, I2S, RESET pins and the SMA connectors are the same, so software for revision A works
on revision B.

## Basic specifications

| Parameter                       | Value |
|---------------------------------|-------|
| Tuning range                    | 400 to 510 MHz (356 to 512 MHz out-of-spec, 512 MHz is the frequency register limit with the 32 MHz TCXO) |
| RF output power                 | +5 dBm typ. (1 dB compression point) |
| Baseband interface              | I2S (master) |
| Sample rate                     | 125, 250 or 500 kHz |
| Frequency synthesizer step size | ~30.5 Hz |
| RX gain range                   | 70 dB |

See the [SX1255 datasheet](https://www.semtech.com/products/wireless-rf/lora-core/sx1255) for more details.

## Software

- [`sw/`](sw/README.md): device tree overlay, ID EEPROM image and a tool to write it. The board
  shows up as `/dev/spidev0.0` and as the ALSA sound card `SX1255`.
- [LinHT-utils/sx1255](https://github.com/M17-Project/LinHT-utils/tree/main/sx1255): sample code
  to set up the SX1255.
- GNU Radio demos: [RX](https://github.com/M17-Project/CARI/blob/main/gr_demos/cari_sx1255_rx_demo.grc),
  [multicarrier TX](https://github.com/M17-Project/CARI/blob/main/gr_demos/cari_sx1255_multicarrier_tx_demo.grc).

## Repository

| Path | Content |
|---|---|
| `SX1255_HAT-hw.kicad_*` | KiCad 10 project of revision B |
| `lib/` | [M17 KiCad library](https://github.com/M17-Project/M17_kicad_library) (git submodule) |
| `kicad-fab.toml`, `panel.json` | fabrication and panel settings for [kicad-builder](https://github.com/slintak/kicad-builder) |
| `sw/` | overlay and EEPROM |
| `docs/` | manuals of both revisions, pictures |

Clone with the submodule: `git clone --recursive https://github.com/M17-Project/SX1255_HAT-hw.git`.
To build the files, see [docs/revB.md](docs/revB.md#build). A tag `rev*` on `main` makes a
release with all files.

## License
This work is licensed under a
[Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International License][cc-by-nc-sa].

[![CC BY-NC-SA 4.0][cc-by-nc-sa-image]][cc-by-nc-sa]

[cc-by-nc-sa]: http://creativecommons.org/licenses/by-nc-sa/4.0/
[cc-by-nc-sa-image]: https://licensebuttons.net/l/by-nc-sa/4.0/88x31.png
[cc-by-nc-sa-shield]: https://img.shields.io/badge/License-CC%20BY--NC--SA%204.0-lightgrey.svg
