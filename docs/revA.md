# SX1255 HAT revision A

Revision A is the first version of the board (February 2025, Wojciech SP5WWP): a 2 layer board
with 0603 parts. Its design files are in the repository at the tag
[`revA`](https://github.com/M17-Project/SX1255_HAT-hw/tree/revA), and the release
[`revA`](https://github.com/M17-Project/SX1255_HAT-hw/releases/tag/revA) has its fabrication files.
For a new build, use [revision B](revB.md). [The main page](../README.md) lists the differences.

The text below is the README of revision A as it was. It uses the I2S overlay of another
project, under which the sound card has the devices `hw:0,1` (RX) and `hw:0,0` (TX). The overlay
in [`sw/`](../sw/README.md) should work on revision A too, because the GPIO pins are the same, and
then the devices are `hw:SX1255,0` (RX) and `hw:SX1255,1` (TX). It was tested on revision B only.
Revision A has no ID EEPROM, so the overlay must be loaded from `config.txt`
([`sw/README.md`](../sw/README.md#without-a-written-eeprom)).

![SX1255 HAT revision A](images/sx1255-hat-revA.png)

## Original description

Raspberry Pi Zero shield with the SX1255 RF transceiver chip.

> [!NOTE]
> In case the TCXO used in the project is not available, `TG2016SMN 32.0000M-MCGNNM0` is a valid replacement (0.5ppm frequency stability).
> Alternatively, `ECS-TXO-20CSMV-320-EY` can be used (2.5ppm frequency stability).

## Basic specifications
| Parameter                       | Value                                                                                                 |
|---------------------------------|-------------------------------------------------------------------------------------------------------|
| Tuning range                    | 400 to 510MHz (356 to 512MHz out-of-spec, 512MHz is the frequency register limit with the 32MHz TCXO) |
| RF output power                 | +5dBm typ. (1dB compression point)                                                                    |
| Baseband interface              | I2S (master)                                                                                          |
| Frequency synthesizer step size | ~30.5Hz                                                                                               |
| RX gain range                   | 70dB                                                                                                  |

See the [SX1255 datasheet](https://www.semtech.com/products/wireless-rf/lora-core/sx1255) for more details.

## Usage
### RPi sample config code
Sample Raspberry Pi code for SX1255 control can be found [here](https://github.com/M17-Project/LinHT-utils/tree/main/sx1255).<br>
[I2S slave overlay](https://github.com/AkiyukiOkayasu/RaspberryPi_I2S_Slave) is required. Sample rate for both RX and TX can be set to 125, 250, or 500kHz.

RX/TX frequency setting (500kHz sample rate):
```
./sx1255-spi -s 500 -r 435000000 -t 438000000
```

### Example RX with ZeroMQ
```
arecord -t raw -f S32_LE -r 192000 -c 2 --device="hw:0,1" | ./int_to_short | ./zmq-pub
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
./zmq-sub 192.168.50.243:17018 | aplay -t raw -f S32_LE -r 192000 -c 2 --device="hw:0,0"
```

## Example GNU Radio flowgraphs
There are 2 demo flowgraphs available:
- [*cari_sx1255_rx_demo.grc*](https://github.com/M17-Project/CARI/blob/main/gr_demos/cari_sx1255_rx_demo.grc)
- [*cari_sx1255_multicarrier_tx_demo.grc*](https://github.com/M17-Project/CARI/blob/main/gr_demos/cari_sx1255_multicarrier_tx_demo.grc)

The RX demo also provides a set of sinc compensating FIR filter taps through the `Decimating FIR Filter` block.

## License
This work is licensed under a
[Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International License][cc-by-nc-sa].

[![CC BY-NC-SA 4.0][cc-by-nc-sa-image]][cc-by-nc-sa]

[cc-by-nc-sa]: http://creativecommons.org/licenses/by-nc-sa/4.0/
[cc-by-nc-sa-image]: https://licensebuttons.net/l/by-nc-sa/4.0/88x31.png
[cc-by-nc-sa-shield]: https://img.shields.io/badge/License-CC%20BY--NC--SA%204.0-lightgrey.svg
