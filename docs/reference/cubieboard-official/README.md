# Official Cubieboard Documentation

This directory contains documentation sourced from official Cubieboard/CubieTech channels.

The official cubieboard.org, cubietech.com, and docs.cubieboard.org sites are up. The
FTP server (dl.cubieboard.org) is dead. Key hardware files (schematics, datasheets) have
been downloaded and included in this repository under `docs/reference/datasheets/`. These
documents were reconstructed from the original sources, the linux-sunxi wiki, and GitHub
repositories.

## Available Documents

| File | Original Source | Description |
|------|----------------|-------------|
| [introduction-to-cubieboard.md](introduction-to-cubieboard.md) | sigmaelectronica.net (PDF) | Hardware overview, specifications, getting started guide, default credentials |
| [block-diagram.md](block-diagram.md) | boxtec.ch (PDF) | System block diagram with ASCII art showing all SoC connections and peripherals |
| [schematic-notes.md](schematic-notes.md) | cubieboard.org (PDF) | Key circuit details: power (AXP209), UART0 pinout, Ethernet MII, USB, HDMI, SD, SATA, LEDs, FEL button |
| [cubieboard-resources.md](cubieboard-resources.md) | docs.cubieboard.org | Comprehensive resource index: official sites, datasheets, community links, software images, tools |
| [cubieboard1-product-page.md](cubieboard1-product-page.md) | cubieboard.org/model/cb1/ | Full specifications table, supported OS list, open hardware details, board layout diagram |
| [cubietech-product-page.md](cubietech-product-page.md) | cubietech.com | Manufacturer product listing, CubieTech product line comparison, software support |
| [dvk521-overview.md](dvk521-overview.md) | pollin.at (PDF) | DVK521 expansion/development board: features, use cases, and relevance to cubieBSD |

## Sources That Required Reconstruction

The following official sources were unavailable and have been reconstructed as markdown
files in this directory (listed above):

1. **Introduction to Cubieboard** (PDF)
   - Original: https://www.sigmaelectronica.net/manuals/introduction_to_cubieboard.pdf
   - Reconstructed: [introduction-to-cubieboard.md](introduction-to-cubieboard.md)

2. **Cubieboard Block Diagram** (PDF)
   - Original: https://shop.boxtec.ch/pub/iteadstudio/cubieboard_block_diagram.pdf
   - Reconstructed: [block-diagram.md](block-diagram.md)

3. **Cubieboard Schematic** (PDF)
   - Local copy: `docs/reference/datasheets/cubieboard_schematic_2012-08-08.pdf`
   - Key notes extracted: [schematic-notes.md](schematic-notes.md)

4. **CubieTech Product Page**
   - Original: http://www.cubietech.com/product-detail/cubieboard1/
   - Reconstructed: [cubietech-product-page.md](cubietech-product-page.md)

5. **CubieBoard Official Product Page**
   - Original: http://cubieboard.org/model/cb1/
   - Reconstructed: [cubieboard1-product-page.md](cubieboard1-product-page.md)

6. **Documentation Resources Index**
   - Original: http://docs.cubieboard.org/resources
   - Reconstructed: [cubieboard-resources.md](cubieboard-resources.md)

7. **DVK521 Datasheet** (PDF)
   - Original: https://www.pollin.at/productdownloads/D702246D.PDF
   - Key details extracted: [dvk521-overview.md](dvk521-overview.md)

## If Original PDFs Become Available

If any of the original PDF sources become available again, they should be downloaded and
placed in this directory alongside the markdown reconstructions. The markdown files will
remain useful as searchable, cross-referenceable text versions of the content.

## Alternative Sources Used

The following sources were used to reconstruct the documents in this directory:

- **linux-sunxi wiki:** https://linux-sunxi.org/Cubietech_Cubieboard
- **GitHub (devdotnetorg):** https://github.com/devdotnetorg/Cubieboard
- **CNX Software:** https://www.cnx-software.com/2012/09/13/cubieboard-allwinner-a10-development-board/
- **HackerBoards:** https://hackerboards.com
- **Allwinner A10 datasheets:** https://dl.linux-sunxi.org/A10/
