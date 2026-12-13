#!/usr/bin/env python3
"""Make a boot image for the SPI flash or the I2C EEPROM from a RAM-linked binary.

The image is the boot packet (20-byte header + payload) placed at offset 0 of the device
(--size is only the capacity check; the bench models start erased, 0xFF). Output is one byte per line in hex, read by the testbench
(+FLASH_IMAGE=<file>, +EEPROM_IMAGE=<file>). The UART packet is written too (<output>.packet), so one program can be sent
by every boot source.

Damaged images for the failure paths:
  --bad-magic            the magic word is wrong
  --bad-range            the load address is below the allowed RAM range
  --corrupt-payload N    payload byte N is changed after the CRC was computed (CRC mismatch)
  --blank                the whole device is erased (0xFF), no image
"""

import argparse
import struct
import zlib
from pathlib import Path

MAGIC = 0x5352414D

def integer(text: str) -> int:
    return int(text, 0)

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("binary", type=Path, help="raw binary linked for RAM")
    parser.add_argument("output", type=Path, help="output hex file (byte per line); <output>.packet is the UART packet")
    parser.add_argument("--size", type=integer, default=65536, help="device size in bytes (default 65536)")
    parser.add_argument("--load-address", type=integer, default=0x80002000)
    parser.add_argument("--entry-address", type=integer, default=0x80002000)
    parser.add_argument("--bad-magic", action="store_true")
    parser.add_argument("--bad-range", action="store_true")
    parser.add_argument("--corrupt-payload", type=integer, default=None, metavar="N")
    parser.add_argument("--blank", action="store_true")
    args = parser.parse_args()

    payload = args.binary.read_bytes()
    crc = zlib.crc32(payload) & 0xFFFFFFFF
    magic = MAGIC ^ 0x1 if args.bad_magic else MAGIC
    load_address = 0x80000000 if args.bad_range else args.load_address
    header = struct.pack("<IIIII", magic, load_address, args.entry_address, len(payload), crc)
    if args.corrupt_payload is not None:
        damaged = bytearray(payload)
        damaged[args.corrupt_payload] ^= 0xFF
        payload = bytes(damaged)
    packet = header + payload
    if len(packet) > args.size:
        raise SystemExit("image of %d bytes does not fit in %d bytes" % (len(packet), args.size))

    device = bytes([0xFF]) if args.blank else packet
    args.output.write_text("".join("{:02x}\n".format(value) for value in device))
    Path(str(args.output) + ".packet").write_bytes(packet)
    print("{}: {} bytes of image, capacity {} bytes, crc32=0x{:08x}{}".format(
        args.output, len(packet), args.size, crc,
        " (blank)" if args.blank else ""))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
