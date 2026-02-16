#!/bin/sh
#
# build-image.sh — Build a bootable cubieBSD SD card image
#
# Compiles U-Boot with EFI support for the Cubieboard (Allwinner A10),
# then assembles a bootable SD card image using the FreeBSD rootfs and
# image tools (makefs, mkimg) produced by build-kernel.sh.
#
# Usage:
#   ./scripts/build-image.sh [options]
#
# Options:
#   --rebuild-uboot    Force U-Boot rebuild even if artifact exists
#   --uboot-tag TAG    U-Boot git tag to checkout (default: v2026.01)
#   --help             Show this help message
#
# Prerequisites:
#   - Docker (Docker Desktop on macOS)
#   - Run ./scripts/build-kernel.sh first (produces rootfs + makefs/mkimg)
#
# Output:
#   .artifacts/image/cubiebsd.img
#
set -e

# --- Configuration -----------------------------------------------------------

UBOOT_TAG="${UBOOT_TAG:-v2026.01}"
UBOOT_REPO="https://source.denx.de/u-boot/u-boot.git"
DOCKER_IMAGE="cubiebsd-uboot-builder"
KERNEL_DOCKER_IMAGE="cubiebsd-kernel-builder"

# Directories (relative to repo root)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACTS="$REPO_ROOT/.artifacts"
DL_DIR="$ARTIFACTS/download"
UBOOT_ARTIFACT="$ARTIFACTS/u-boot"
IMG_DIR="$ARTIFACTS/image"
UBOOT_SRC="$ARTIFACTS/u-boot-src"
ROOTFS_VOLUME="cubiebsd-rootfs"
TOOLS="$ARTIFACTS/tools"

# --- Parse Arguments ----------------------------------------------------------

REBUILD_UBOOT=0

while [ $# -gt 0 ]; do
    case "$1" in
        --rebuild-uboot)
            REBUILD_UBOOT=1
            shift
            ;;
        --uboot-tag)
            UBOOT_TAG="$2"
            shift 2
            ;;
        --help)
            sed -n '2,/^$/s/^# \{0,1\}//p' "$0"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            echo "Run with --help for usage" >&2
            exit 1
            ;;
    esac
done

# --- Helper Functions ---------------------------------------------------------

info() {
    echo "==> $*"
}

error() {
    echo "ERROR: $*" >&2
    exit 1
}

check_prereqs() {
    if ! command -v docker >/dev/null 2>&1; then
        error "Missing required tool: docker"
    fi

    if ! docker info >/dev/null 2>&1; then
        error "Docker daemon is not running. Start Docker Desktop first."
    fi

    # Check that build-kernel.sh has been run (rootfs is in a Docker volume)
    if ! docker run --rm -v "$ROOTFS_VOLUME":/work/rootfs "$KERNEL_DOCKER_IMAGE" test -f /work/rootfs/.cubiebsd-configured 2>/dev/null; then
        error "Rootfs not found in Docker volume '$ROOTFS_VOLUME'.
  Run ./scripts/build-kernel.sh first to build the FreeBSD system."
    fi

    if [ ! -f "$TOOLS/makefs" ] || [ ! -f "$TOOLS/mkimg" ]; then
        error "Image tools (makefs, mkimg) not found at $TOOLS/
  Run ./scripts/build-kernel.sh first."
    fi
}

# --- Main ---------------------------------------------------------------------

info "cubieBSD image builder"
info "U-Boot tag: $UBOOT_TAG"
echo

check_prereqs

# Create directory structure
mkdir -p "$DL_DIR" "$UBOOT_ARTIFACT" "$IMG_DIR"

# --- Step 1: Build Docker image (if needed) -----------------------------------

if ! docker image inspect "$DOCKER_IMAGE" >/dev/null 2>&1; then
    info "Building Docker image for U-Boot cross-compilation..."
    docker build -t "$DOCKER_IMAGE" -f "$SCRIPT_DIR/Dockerfile.uboot-build" "$SCRIPT_DIR"
else
    info "Docker image '$DOCKER_IMAGE' already exists"
fi

# --- Step 2: Build U-Boot inside Docker ---------------------------------------

if [ -f "$UBOOT_ARTIFACT/u-boot-sunxi-with-spl.bin" ] && [ "$REBUILD_UBOOT" -eq 0 ]; then
    info "U-Boot artifact exists, skipping build (use --rebuild-uboot to force)"
else
    info "Building U-Boot ($UBOOT_TAG) for Cubieboard..."

    # Clone or update the U-Boot source on the host (keeps the cache between runs)
    if [ -d "$UBOOT_SRC/.git" ]; then
        info "Updating existing U-Boot source..."
        git -C "$UBOOT_SRC" fetch --tags
    else
        info "Cloning U-Boot source..."
        git clone "$UBOOT_REPO" "$UBOOT_SRC"
    fi

    git -C "$UBOOT_SRC" checkout "$UBOOT_TAG"

    # Clean any previous build artifacts
    info "Cleaning previous build..."
    git -C "$UBOOT_SRC" clean -fdx
    git -C "$UBOOT_SRC" checkout .

    # Apply U-Boot patches (idempotent — patch -N skips already-applied)
    UBOOT_PATCH_DIR="$SCRIPT_DIR/patches"
    for p in "$UBOOT_PATCH_DIR"/uboot-*.patch; do
        [ -f "$p" ] || continue
        info "Applying patch: $(basename "$p")"
        patch -N -d "$UBOOT_SRC" -p1 < "$p" || true
    done

    # Configure and build inside the container
    # EFI is required for loader.efi boot path.
    # AHCI is disabled (not needed for SD card boot, avoids slow SATA probe).
    info "Configuring U-Boot (Cubieboard_defconfig + EFI)..."
    docker run --rm \
        -v "$UBOOT_SRC":/build/u-boot \
        -w /build/u-boot \
        "$DOCKER_IMAGE" \
        sh -c '
            make Cubieboard_defconfig && \
            ./scripts/config --enable CONFIG_EFI_LOADER && \
            ./scripts/config --enable CONFIG_EFI_GRUB_ARM32_WORKAROUND && \
            ./scripts/config --enable CONFIG_VIDEO_DT_SIMPLEFB && \
            ./scripts/config --disable CONFIG_AHCI && \
            ./scripts/config --disable CONFIG_SCSI
        '

    info "Compiling U-Boot..."
    docker run --rm \
        -v "$UBOOT_SRC":/build/u-boot \
        -w /build/u-boot \
        "$DOCKER_IMAGE" \
        make CROSS_COMPILE=arm-none-eabi- -j"$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"

    # Copy artifact out
    cp "$UBOOT_SRC/u-boot-sunxi-with-spl.bin" "$UBOOT_ARTIFACT/"
    info "U-Boot built: $UBOOT_ARTIFACT/u-boot-sunxi-with-spl.bin"
fi

# Verify eGON header
info "Verifying U-Boot eGON header..."
MAGIC=$(hexdump -C -n 12 "$UBOOT_ARTIFACT/u-boot-sunxi-with-spl.bin" | head -1)
case "$MAGIC" in
    *eGON.BT0*)
        info "eGON.BT0 magic verified"
        ;;
    *)
        error "eGON.BT0 magic NOT found in U-Boot binary. Build may have failed.
hexdump output: $MAGIC"
        ;;
esac

# --- Step 3: Create SD card image with makefs/mkimg --------------------------

info "Creating SD card image..."

# Ensure kernel-builder Docker image exists (needed to run makefs/mkimg)
if ! docker image inspect "$KERNEL_DOCKER_IMAGE" >/dev/null 2>&1; then
    error "Docker image '$KERNEL_DOCKER_IMAGE' not found.
  Run ./scripts/build-kernel.sh first."
fi

# Create the image inside Docker (makefs/mkimg are Linux ELF binaries).
# Layout (sector size = 512 bytes):
#   Sector 0:         MBR partition table
#   Sector 16 (8KB):  U-Boot SPL + U-Boot proper (~565KB)
#   Sector 2048 (1MB): FAT16 boot partition (32MB) — EFI/BOOT/BOOTARM.EFI
#   After FAT:         FreeBSD slice — BSD disklabel with UFS root (3GB) + swap (512MB)
docker run --rm \
    -v "$ROOTFS_VOLUME":/work/rootfs:ro \
    -v "$TOOLS":/work/tools:ro \
    -v "$UBOOT_ARTIFACT":/work/uboot:ro \
    -v "$IMG_DIR":/work/output \
    "$KERNEL_DOCKER_IMAGE" \
    sh -c '
        set -e

        # Prepare FAT boot partition content
        mkdir -p /tmp/msdos/EFI/BOOT
        cp /work/rootfs/boot/loader.efi /tmp/msdos/EFI/BOOT/BOOTARM.EFI

        # Build intermediate images in /tmp (container-local ext4) instead
        # of the bind-mounted /work/output (macOS virtiofs) for speed.

        echo "==> Creating FAT16 boot partition (32MB)..."
        /work/tools/makefs -t msdos \
            -o fat_type=16 \
            -o sectors_per_cluster=1 \
            -o volume_label=MSDOSBOOT \
            -s 32m \
            /tmp/boot.fat /tmp/msdos/

        echo "==> Creating UFS2 root filesystem (3GB)..."
        /work/tools/makefs -B little \
            -o label=rootfs \
            -o version=2 \
            -o softupdates=1 \
            -s 3g \
            /tmp/rootfs.ufs /work/rootfs/

        echo "==> Creating BSD slice (UFS + 512MB swap)..."
        /work/tools/mkimg -s bsd \
            -p freebsd-ufs:=/tmp/rootfs.ufs \
            -p freebsd-swap::512m \
            -o /tmp/freebsd.part

        # --- Assemble final image manually ---
        # mkimg does not support partition offset for MBR scheme, so we
        # build the image with dd + sfdisk to place partition 1 at 1MB
        # (leaving room for U-Boot SPL at 8KB).

        FAT_SECTORS=65536       # 32MB
        FAT_START=2048          # 1MB offset (in 512-byte sectors)
        FAT_END=$((FAT_START + FAT_SECTORS))
        BSD_SIZE=$(stat -c %s /tmp/freebsd.part)
        BSD_SECTORS=$((BSD_SIZE / 512))
        BSD_START=$FAT_END
        TOTAL_SECTORS=$((BSD_START + BSD_SECTORS))

        TOTAL_BYTES=$(( (BSD_START + BSD_SECTORS) * 512 ))
        echo "==> Assembling disk image ($(( TOTAL_BYTES / 1048576 )) MB)..."

        # Create sparse image (instant — no actual I/O)
        truncate -s $TOTAL_BYTES /work/output/cubiebsd.img

        # Write MBR partition table using printf + dd
        # le32: output a 32-bit integer as 4 little-endian bytes
        le32() {
            n=$1
            b0=$((n & 255)); b1=$(((n >> 8) & 255))
            b2=$(((n >> 16) & 255)); b3=$(((n >> 24) & 255))
            printf "\\$(printf %03o $b0)\\$(printf %03o $b1)\\$(printf %03o $b2)\\$(printf %03o $b3)"
        }
        # mbr_entry: 16 bytes — status + CHS + type + CHS + LBA_start + LBA_size
        # Uses octal escapes only (\NNN) — \xNN is not POSIX and fails in dash.
        mbr_entry() {
            printf "\000\376\377\377"
            printf "\\$(printf %03o $1)"
            printf "\376\377\377"
            le32 $2
            le32 $3
        }
        {
            mbr_entry 6 $FAT_START $FAT_SECTORS
            mbr_entry 165 $BSD_START $BSD_SECTORS
            dd if=/dev/zero bs=32 count=1 2>/dev/null
            printf "\125\252"
        } | dd of=/work/output/cubiebsd.img bs=1 seek=446 conv=notrunc 2>/dev/null

        # Write partition contents at correct offsets (bs=1M for speed)
        FAT_OFF_MB=$((FAT_START * 512 / 1048576))
        BSD_OFF_MB=$((BSD_START * 512 / 1048576))

        echo "==> Writing FAT16 boot partition at ${FAT_OFF_MB}MB..."
        dd if=/tmp/boot.fat of=/work/output/cubiebsd.img \
           bs=1M seek=$FAT_OFF_MB conv=notrunc status=progress

        echo "==> Writing FreeBSD slice at ${BSD_OFF_MB}MB..."
        dd if=/tmp/freebsd.part of=/work/output/cubiebsd.img \
           bs=1M seek=$BSD_OFF_MB conv=notrunc status=progress

        echo "==> Writing U-Boot at 8KB offset..."
        dd if=/work/uboot/u-boot-sunxi-with-spl.bin \
           of=/work/output/cubiebsd.img \
           bs=1k seek=8 conv=notrunc

        # Clean up intermediate files
        # Intermediate files in /tmp are discarded when the container exits
    '

# --- Step 4: Verify ----------------------------------------------------------

info "Verifying image layout..."

# Check eGON header at 8KB
MAGIC_IMG=$(hexdump -C -n 12 -s 8192 "$IMG_DIR/cubiebsd.img" | head -1)
case "$MAGIC_IMG" in
    *eGON.BT0*)
        info "eGON.BT0 magic verified at sector 16"
        ;;
    *)
        error "eGON.BT0 magic NOT found at 8KB offset in cubiebsd.img
hexdump output: $MAGIC_IMG"
        ;;
esac

# Verify MBR partition table: boot signature, partition offsets, no U-Boot overlap
read_u8() {
    dd if="$IMG_DIR/cubiebsd.img" bs=1 skip="$1" count=1 2>/dev/null | od -A n -t u1 | tr -d ' \n'
}
read_le32() {
    set -- $(dd if="$IMG_DIR/cubiebsd.img" bs=1 skip="$1" count=4 2>/dev/null | od -A n -t u1)
    echo $(($1 + $2 * 256 + $3 * 65536 + $4 * 16777216))
}

SIG=$(dd if="$IMG_DIR/cubiebsd.img" bs=1 skip=510 count=2 2>/dev/null | od -A n -t x1 | tr -d ' \n')
[ "$SIG" = "55aa" ] || error "MBR boot signature missing (got: $SIG)"

P1_TYPE=$(read_u8 450)
P1_LBA=$(read_le32 454)
P1_SIZE=$(read_le32 458)
[ "$P1_TYPE" -eq 6 ] || error "Partition 1 type $P1_TYPE, expected 6 (FAT16B)"
[ "$P1_LBA" -ge 2048 ] || error "Partition 1 starts at LBA $P1_LBA, overlaps U-Boot (need >= 2048)"

P2_TYPE=$(read_u8 466)
P2_LBA=$(read_le32 470)
P2_SIZE=$(read_le32 474)
[ "$P2_TYPE" -eq 165 ] || error "Partition 2 type $P2_TYPE, expected 165 (FreeBSD/0xA5)"

info "  Part 1: FAT16B  LBA $P1_LBA ($((P1_SIZE * 512 / 1048576))MB)"
info "  Part 2: FreeBSD LBA $P2_LBA ($((P2_SIZE * 512 / 1048576))MB)"
info "Partition layout OK"

# --- Done ---------------------------------------------------------------------

IMG_SIZE=$(ls -lh "$IMG_DIR/cubiebsd.img" | awk '{print $5}')

echo
info "Image ready: $IMG_DIR/cubiebsd.img ($IMG_SIZE)"
info ""
info "To write to SD card on macOS:"
info "  diskutil list                  # find your SD card device"
info "  diskutil unmountDisk /dev/diskN"
info "  sudo dd if=$IMG_DIR/cubiebsd.img of=/dev/rdiskN bs=1m"
info ""
info "WARNING: Double-check the device name. Writing to the wrong device"
info "         will destroy its contents."
