# Phase 8: NAND Flash (Research)

## Goal

Document the current state of NAND flash support, analyze the gap, and outline what would be required to bring NAND support to FreeBSD on the Allwinner A10. This phase is **research-only** — no implementation is planned.

## Prerequisites

- Phase 7 completed (working FreeBSD system on Cubieboard)
- Understanding of FreeBSD kernel driver architecture

## Steps

### 8.1 Document the Current NAND Situation

Review and update:
- [NAND Overview](../docs/nand/nand-overview.md)
- [FreeBSD NAND Gap Analysis](../docs/nand/freebsd-nand-gap.md)
- [Linux NAND Status](../docs/nand/linux-nand-status.md)
- [ADR-007: NAND Strategy](../decisions/007-nand-strategy.md)

### 8.2 Study the Hardware

From a running FreeBSD system on the Cubieboard:

```sh
# Check if any NAND-related devices appear
dmesg | grep -i nand

# Check device tree for NAND node
# (likely present in DTS but no driver to attach)
sysctl dev | grep nand
```

From the device tree, the NAND controller is at:
- Base address: `0x01C03000`
- Compatible: `allwinner,sun4i-a10-nand`

### 8.3 Analyze the Linux Driver

Study the Linux mainline NAND driver as a reference for what a FreeBSD port would need:

- Linux source: `drivers/mtd/nand/raw/sunxi_nand.c`
- Device tree binding: `Documentation/devicetree/bindings/mtd/allwinner,sun4i-a10-nand.yaml`

Key components:
1. **NAND controller initialization** — clock enable, pin configuration, DMA setup
2. **Command/data interface** — send commands, read/write data pages
3. **ECC engine** — hardware BCH ECC calculation and verification
4. **Bad block management** — factory bad block table, runtime bad block detection
5. **Timing configuration** — NAND chip timing parameters

### 8.4 Analyze the Former FreeBSD NAND Framework

FreeBSD had a NAND framework (`sys/dev/nand/` and `nandfs`) introduced in 10.0, but it was **removed in FreeBSD 13.0** (commit rS349352, July 2019) as broken and unused. To study it:

- Historical source: [zxombie/freebsd-nand](https://github.com/zxombie/freebsd-nand) on GitHub
- Or check out the FreeBSD 12.x source tree where `sys/dev/nand/` still existed
- The framework provided: `nand_softc`, `nand_chip_params`, basic read/write/erase operations
- It was incomplete and never supported Allwinner hardware

### 8.5 Estimate Porting Effort

| Component | Effort | Complexity |
| --- | --- | --- |
| NAND subsystem/framework (removed in 13.0) | 4-8 weeks | High |
| Controller register interface | 2-3 weeks | Medium |
| DMA support | 1-2 weeks | Medium |
| Hardware ECC engine | 2-3 weeks | High |
| Bad block management | 2-3 weeks | High |
| Wear leveling / FTL | 4-8 weeks | Very High |
| Integration with FreeBSD VFS | 2-4 weeks | High |
| Testing and debugging | 4-8 weeks | High |
| **Total estimate** | **5-10 months** | - |

### 8.6 Document Alternative Storage Options

For users who need more than SD card storage:

| Option | Pros | Cons |
| --- | --- | --- |
| **SATA drive** | Fast, reliable, well-supported | External drive, needs power |
| **USB storage** | Easy, portable | Slower, occupies USB port |
| **NFS root** | Unlimited size | Needs network, complex setup |
| **Larger SD card** | Simple | Write endurance concerns |

### 8.7 Write Recommendations

For the project documentation:

1. **For learning/development**: SD card is sufficient
2. **For production-like use**: Add a SATA SSD for data, keep SD card for boot
3. **For NAND development**: Start with reading the Linux driver, contribute to FreeBSD NAND framework
4. **For the FreeBSD community**: File a feature request or create a bounty for Allwinner NAND support

## Options & Decisions

- NAND deferred — see [ADR-007](../decisions/007-nand-strategy.md)

## Expected Outcomes

- Comprehensive documentation of the NAND gap
- Realistic assessment of porting effort
- Clear recommendations for alternative storage
- Reference material for anyone who wants to tackle NAND support in the future

## Known Risks

- Information about the Allwinner NAND controller may be incomplete (some registers are undocumented)
- The Linux driver may have changed significantly since the initial A10 support was added
- FreeBSD's NAND framework may evolve, changing the porting landscape

## Verification

- Documentation accurately reflects the current state of NAND support in both Linux and FreeBSD
- Effort estimates are realistic based on driver complexity
- Alternative storage options are practical and tested

## Log Template

Copy to `log/phase8-results.md` when implementing:

```markdown
# Phase 8 Results: NAND Research

## Date

## What Was Done

## Key Findings

## Deviations from Roadmap

## Lessons Learned

## Recommendations

## Time Spent
```
