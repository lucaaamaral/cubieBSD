# eGON Boot Header Format

Source: https://linux-sunxi.org/EGON

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

The eGON header is a boot image header format used by Allwinner SoCs. The BROM (Boot ROM) validates this header when loading the first-stage bootloader (Boot0/SPL) from boot media. The name "eGON" is an Allwinner-internal designation.

There are two primary header formats:

1. **eGON.BT0** — Used for Boot0 / SPL images (loaded by BROM)
2. **eGON.BT1** — Used for Boot1 / U-Boot images (loaded by Boot0)

Additionally, newer SoCs with secure boot support use a **TOC0** header format as an alternative.

## eGON.BT0 Header (Boot0 / SPL)

This is the header that the BROM looks for at the boot media offset (8KB on SD card for A10). The BROM reads this header, verifies the magic and checksum, and if valid, loads the full image into SRAM and executes it.

### Structure

```c
struct boot_file_head {
    uint32_t  jump_instruction;   /* 0x00: ARM branch instruction to skip header */
    uint8_t   magic[8];           /* 0x04: "eGON.BT0" */
    uint32_t  check_sum;          /* 0x0C: Additive checksum of the entire image */
    uint32_t  length;             /* 0x10: Image length in bytes (must be multiple of 512) */
    uint32_t  pub_head_size;      /* 0x14: Size of this header (32 bytes = 0x20, or more) */
    uint32_t  fel_script_address; /* 0x18: Used for script/config data address */
    uint32_t  fel_uEnv_length;    /* 0x1C: Length of FEL script data */
    uint32_t  dt_name_offset;     /* 0x20: Offset to device tree name string */
    uint32_t  dram_size;          /* 0x24: DRAM size (filled in by SPL at runtime) */
    uint32_t  boot_media;         /* 0x28: Boot media type (0=SD, 1=NAND, etc.) */
    uint32_t  string_pool[13];    /* 0x2C: Reserved / string pool */
};
```

**Note:** The exact layout varies slightly between SoC generations and U-Boot versions. The fields above represent the commonly used layout in mainline U-Boot for sunxi.

### Field Details

#### jump_instruction (offset 0x00)

A 32-bit ARM branch instruction that jumps past the header to the start of executable code. This allows the image to be executed directly — the CPU branches over the header data to the actual code.

Typical value: `0xEA000000 + (header_size/4 - 2)` — an ARM `B` (branch) instruction.

#### magic (offset 0x04)

An 8-byte ASCII string identifying the image type:

- `eGON.BT0` — Boot0 / SPL image (validated by BROM)
- `eGON.BT1` — Boot1 image (validated by Boot0)

The BROM checks for an exact match of `eGON.BT0`.

#### check_sum (offset 0x0C)

A 32-bit additive checksum over the entire image. The checksum algorithm is:

1. Set the `check_sum` field in the header to the seed value `0x5F0A6C39`
2. Sum all 32-bit words in the image (from offset 0 to `length`)
3. Store the result in the `check_sum` field

```c
uint32_t calc_checksum(void *buf, uint32_t length) {
    uint32_t *p = (uint32_t *)buf;
    uint32_t sum = 0;
    uint32_t i;

    /* Set checksum field to seed */
    p[3] = 0x5F0A6C39;  /* offset 0x0C */

    for (i = 0; i < length / 4; i++)
        sum += p[i];

    return sum;
}
```

The seed value `0x5F0A6C39` is a constant defined by Allwinner. When the BROM computes the checksum, it replaces the check_sum field with the seed, sums all words, and compares the result with the stored check_sum value.

#### length (offset 0x10)

Total length of the image in bytes. Must be a multiple of 512 bytes. The BROM uses this to know how many bytes to load from the boot medium.

For Boot0/SPL, this is typically in the range of 24KB–32KB (limited by SRAM size).

#### pub_head_size (offset 0x14)

Size of the public header in bytes. Typically 0x20 (32 bytes) for the basic header, but may be larger if additional fields are included.

#### boot_media (offset 0x28)

Identifies the boot medium:

| Value | Boot Media  |
|-------|-------------|
| 0     | SD/MMC      |
| 1     | NAND Flash  |
| 2     | SPI NOR     |
| 3     | SPI NAND    |

This field is typically filled in by the BROM or SPL to indicate how the image was loaded.

## eGON.BT1 Header (Boot1 / U-Boot)

The BT1 header is similar in structure to BT0 but is used for the second-stage bootloader. It is validated by Boot0/SPL rather than the BROM.

The magic string is `eGON.BT1` instead of `eGON.BT0`. The rest of the structure is largely the same, though additional fields may be present for DRAM configuration passing between Boot0 and Boot1.

## TOC0 Header (Secure Boot)

On newer Allwinner SoCs that support secure boot (A64, H5, H6, and later), the **TOC0** (Table of Contents 0) header format is used as an alternative to eGON.BT0 when secure boot is enabled.

### TOC0 Structure

```c
struct toc0_main_info {
    uint8_t  name[8];      /* "TOC0.GLH" */
    uint32_t magic;        /* 0x89119800 */
    uint32_t check_sum;    /* Additive checksum */
    uint32_t serial_num;   /* Serial number */
    uint32_t status;       /* Status flags */
    uint32_t num_items;    /* Number of TOC items */
    uint32_t length;       /* Total length */
    uint8_t  platform[4];  /* Platform info */
    uint8_t  reserved[8];  /* Reserved */
    uint8_t  end[4];       /* End marker */
};
```

### TOC0 vs eGON

| Feature        | eGON            | TOC0              |
|----------------|-----------------|-------------------|
| Magic          | "eGON.BT0"     | "TOC0.GLH"        |
| Security       | No signing      | RSA-2048 signed   |
| Certificate    | None            | X.509 certificate |
| Encryption     | None            | AES encryption possible |
| SoC support    | All             | A64, H5, H6+      |
| BROM validation| Checksum only   | Full chain of trust|

When secure boot eFuses are not blown, the SBROM on newer SoCs will accept both eGON and TOC0 headers.

## Inspecting eGON Headers

### Using hexdump

```sh
# Check magic at 8KB offset on SD card
hexdump -C -s 8192 -n 64 /dev/sdX
```

Expected output for a valid SPL:
```
00002000  XX XX XX ea 65 47 4f 4e  2e 42 54 30 XX XX XX XX  |....eGON.BT0....|
00002010  XX XX XX XX 20 00 00 00  XX XX XX XX XX XX XX XX  |.... ...........|
```

The `eGON.BT0` string at bytes 0x04–0x0B confirms a valid header.

### Using sunxi-tools

```sh
# If the board is in FEL mode, you can read the boot area:
sunxi-fel read 0x00000000 64 spl_header.bin
hexdump -C spl_header.bin
```

### Using mkimage (U-Boot)

The U-Boot `mkimage` tool can also parse and create images with sunxi headers. The U-Boot build system automatically adds the eGON header when building `sunxi-spl.bin`.

## Checksum Verification Script

```python
#!/usr/bin/env python3
"""Verify eGON.BT0 checksum of a sunxi SPL/Boot0 image."""
import struct
import sys

STAMP_VALUE = 0x5F0A6C39

def verify_egon(filename):
    with open(filename, 'rb') as f:
        data = bytearray(f.read())

    magic = data[4:12]
    if magic != b'eGON.BT0':
        print(f"Not an eGON.BT0 image (magic: {magic})")
        return False

    stored_checksum = struct.unpack_from('<I', data, 0x0C)[0]
    length = struct.unpack_from('<I', data, 0x10)[0]

    print(f"Magic:    {magic.decode()}")
    print(f"Length:   {length} bytes ({length // 1024} KB)")
    print(f"Checksum: 0x{stored_checksum:08X}")

    # Replace checksum with seed
    struct.pack_into('<I', data, 0x0C, STAMP_VALUE)

    # Calculate checksum
    calc_sum = 0
    for i in range(0, length, 4):
        word = struct.unpack_from('<I', data, i)[0]
        calc_sum = (calc_sum + word) & 0xFFFFFFFF

    if calc_sum == stored_checksum:
        print("Checksum: VALID")
        return True
    else:
        print(f"Checksum: INVALID (calculated 0x{calc_sum:08X})")
        return False

if __name__ == '__main__':
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <spl-image>")
        sys.exit(1)
    sys.exit(0 if verify_egon(sys.argv[1]) else 1)
```

## Summary

The eGON header is the fundamental boot image format for Allwinner SoCs. Key points:

- `eGON.BT0` magic at offset 0x04 identifies Boot0/SPL images
- Simple additive checksum with seed `0x5F0A6C39` provides basic integrity checking
- The length field determines how much data the BROM loads
- The jump instruction at offset 0x00 allows direct execution
- TOC0 is the secure-boot alternative on newer SoCs
- U-Boot's build system automatically generates correct eGON headers for sunxi platforms
