#!/bin/sh
#
# build-kernel.sh — Build FreeBSD system for the Cubieboard from source
#
# Downloads FreeBSD 14.3-RELEASE source, cross-compiles the full userland
# (buildworld) and custom kernel with vt_simplefb, installs to a rootfs
# staging directory, and builds host tools (makefs, mkimg) for image creation.
#
# Usage:
#   ./scripts/build-kernel.sh [options]
#
# Options:
#   --rebuild          Force full rebuild even if artifacts exist
#   --redownload       Force re-download of FreeBSD source
#   --kernconf NAME    Kernel config name (default: CUBIEBOARD)
#   --help             Show this help message
#
# Prerequisites:
#   - Docker (Docker Desktop on macOS)
#
# Output:
#   Docker volume 'cubiebsd-rootfs' Complete FreeBSD root filesystem (configured)
#   .artifacts/kernel/kernel        Custom kernel binary
#   .artifacts/kernel/modules/      Kernel modules (.ko files)
#   .artifacts/tools/makefs         FreeBSD image creation tool
#   .artifacts/tools/mkimg          FreeBSD disk image tool
#
set -e

# --- Configuration -----------------------------------------------------------

FREEBSD_VERSION="14.3"
FREEBSD_SRC_URL="https://download.freebsd.org/releases/amd64/${FREEBSD_VERSION}-RELEASE/src.txz"
DOCKER_IMAGE="cubiebsd-kernel-builder"
KERNCONF="${KERNCONF:-CUBIEBOARD}"

# Directories (relative to repo root)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ARTIFACTS="$REPO_ROOT/.artifacts"
DL_DIR="$ARTIFACTS/download"
KERNEL_ARTIFACT="$ARTIFACTS/kernel"
TOOLS_ARTIFACT="$ARTIFACTS/tools"
FREEBSD_SRC="$ARTIFACTS/freebsd-src"
FREEBSD_OBJ="$ARTIFACTS/freebsd-obj"
# Rootfs uses a Docker named volume (not a bind mount) because macOS's
# case-insensitive filesystem breaks FreeBSD's install (e.g. pae.4 vs PAE.4).
ROOTFS_VOLUME="cubiebsd-rootfs"

# --- Parse Arguments ----------------------------------------------------------

REBUILD=0
REDOWNLOAD=0

while [ $# -gt 0 ]; do
    case "$1" in
        --rebuild)
            REBUILD=1
            shift
            ;;
        --redownload)
            REDOWNLOAD=1
            shift
            ;;
        --kernconf)
            KERNCONF="$2"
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
    for cmd in docker curl; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            error "Missing required tool: $cmd"
        fi
    done

    if ! docker info >/dev/null 2>&1; then
        error "Docker daemon is not running. Start Docker Desktop first."
    fi
}

sha256_file() {
    # Portable SHA-256 helper (macOS: shasum, Linux: sha256sum).
    # Usage: sha256_file path
    if command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
        return 0
    fi
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
        return 0
    fi
    if command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$1" | awk '{print $NF}'
        return 0
    fi
    error "No SHA-256 tool found (need shasum, sha256sum, or openssl)"
}

# --- Main ---------------------------------------------------------------------

info "cubieBSD system builder"
info "FreeBSD version: $FREEBSD_VERSION"
info "Kernel config: $KERNCONF"
echo

check_prereqs

# Create directory structure
mkdir -p "$DL_DIR" "$KERNEL_ARTIFACT" "$TOOLS_ARTIFACT" "$FREEBSD_SRC" "$FREEBSD_OBJ"

# --- Step 1: Build Docker image (if needed) -----------------------------------

if ! docker image inspect "$DOCKER_IMAGE" >/dev/null 2>&1; then
    info "Building Docker image for FreeBSD kernel cross-compilation..."
    docker build -t "$DOCKER_IMAGE" -f "$SCRIPT_DIR/Dockerfile.freebsd-kernel-build" "$SCRIPT_DIR"
else
    info "Docker image '$DOCKER_IMAGE' already exists"
fi

# --- Step 2: Download FreeBSD source -----------------------------------------

if [ -f "$DL_DIR/src.txz" ] && [ "$REDOWNLOAD" -eq 0 ]; then
    info "FreeBSD source archive exists, skipping download (use --redownload to force)"
else
    info "Downloading FreeBSD $FREEBSD_VERSION source..."
    curl -L -o "$DL_DIR/src.txz" "$FREEBSD_SRC_URL"
fi

# Extract if needed (check for a known file)
PATCH_DIR="$SCRIPT_DIR/patches"
FREEBSD_PATCH="$PATCH_DIR/freebsd.patch"
PATCH_STAMP="$FREEBSD_SRC/.cubiebsd-freebsd.patch.sha256"

if [ "$REBUILD" -eq 1 ] && [ -d "$FREEBSD_SRC/usr/src" ]; then
    info "Re-extracting FreeBSD source (clean tree)..."
    rm -rf "$FREEBSD_SRC/usr/src"
fi

if [ "$REBUILD" -eq 0 ] && [ -f "$FREEBSD_PATCH" ] && [ -f "$PATCH_STAMP" ]; then
    CUR_HASH="$(sha256_file "$FREEBSD_PATCH")"
    OLD_HASH="$(cat "$PATCH_STAMP" 2>/dev/null || true)"
    if [ -n "$OLD_HASH" ] && [ "$CUR_HASH" != "$OLD_HASH" ] && [ -d "$FREEBSD_SRC/usr/src" ]; then
        info "FreeBSD patch changed; re-extracting FreeBSD source (clean tree)..."
        rm -rf "$FREEBSD_SRC/usr/src"
    fi
fi

if [ ! -f "$FREEBSD_SRC/usr/src/sys/arm/conf/GENERIC" ]; then
    info "Extracting FreeBSD source..."
    tar xf "$DL_DIR/src.txz" -C "$FREEBSD_SRC"
fi

# --- Step 3: Apply patches and copy kernel config ----------------------------

# Apply FreeBSD source patches (single patch file, as required)
if [ -f "$FREEBSD_PATCH" ]; then
    info "Applying patch: $(basename "$FREEBSD_PATCH")"
    if ! patch -N -d "$FREEBSD_SRC/usr/src" -p1 < "$FREEBSD_PATCH"; then
        error "Failed to apply FreeBSD patch ($FREEBSD_PATCH). Re-run with --rebuild for a clean tree."
    fi
    sha256_file "$FREEBSD_PATCH" > "$PATCH_STAMP"
fi

KERNCONF_FILE="$SCRIPT_DIR/$KERNCONF"
if [ ! -f "$KERNCONF_FILE" ]; then
    error "Kernel config not found: $KERNCONF_FILE"
fi

info "Copying kernel config '$KERNCONF'..."
cp "$KERNCONF_FILE" "$FREEBSD_SRC/usr/src/sys/arm/conf/$KERNCONF"

# --- Step 4: Build world and kernel inside Docker -----------------------------

ROOTFS_CONFIGURED=0
if docker run --rm -v "$ROOTFS_VOLUME":/work/rootfs "$DOCKER_IMAGE" test -f /work/rootfs/.cubiebsd-configured 2>/dev/null; then
    ROOTFS_CONFIGURED=1
fi

PATCH_HASH=""
if [ -f "$FREEBSD_PATCH" ]; then
    PATCH_HASH="$(cat "$PATCH_STAMP" 2>/dev/null || true)"
    if [ -z "$PATCH_HASH" ]; then
        PATCH_HASH="$(sha256_file "$FREEBSD_PATCH")"
    fi
fi

if [ "$ROOTFS_CONFIGURED" -eq 1 ] && [ "$REBUILD" -eq 0 ]; then
    ROOTFS_PATCH_HASH="$(docker run --rm -v "$ROOTFS_VOLUME":/work/rootfs "$DOCKER_IMAGE" sh -c 'cat /work/rootfs/.cubiebsd-freebsd.patch.sha256 2>/dev/null || true' | tr -d '\r\n')"

    if [ -n "$PATCH_HASH" ] && [ "$PATCH_HASH" != "$ROOTFS_PATCH_HASH" ]; then
        info "FreeBSD patch changed; rebuilding kernel only..."

        # Cap parallelism to avoid OOM in Docker Desktop during memory-intensive linking
        NCPU="$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
        NPROC=$((NCPU > 8 ? 8 : NCPU))

        MAKEPY="python3 tools/build/make.py --host-compiler-type=clang --cross-bindir=/usr/bin --no-clean"
        SKIP_LLVM="-DWITHOUT_CLANG -DWITHOUT_LLD -DWITHOUT_LLVM_BINUTILS -DWITHOUT_LLDB -DWITHOUT_CTF -DWITHOUT_RESCUE -DWITHOUT_TESTS"
        TGTFLAGS="TARGET=arm TARGET_ARCH=armv7"
        BINTOOLS="NM=/usr/bin/nm OBJCOPY=/usr/bin/objcopy SIZE=/usr/bin/size STRINGS=/usr/bin/strings"

        docker run --rm \
            -e MAKEOBJDIRPREFIX=/usr/obj \
            -v "$FREEBSD_SRC/usr/src":/build/freebsd-src \
            -v "$FREEBSD_OBJ":/usr/obj \
            -w /build/freebsd-src \
            "$DOCKER_IMAGE" \
            sh -c "
                set -e
                $MAKEPY buildkernel $TGTFLAGS KERNCONF=$KERNCONF $SKIP_LLVM $BINTOOLS -j$NPROC
            "

        info "Installing kernel to existing rootfs..."
        docker run --rm \
            -e MAKEOBJDIRPREFIX=/usr/obj \
            -e CUBIEBSD_PATCH_HASH="$PATCH_HASH" \
            -v "$FREEBSD_SRC/usr/src":/build/freebsd-src \
            -v "$FREEBSD_OBJ":/usr/obj \
            -v "$ROOTFS_VOLUME":/work/rootfs \
            -w /build/freebsd-src \
            "$DOCKER_IMAGE" \
            sh -c "
                set -e
                $MAKEPY installkernel $TGTFLAGS DESTDIR=/work/rootfs KERNCONF=$KERNCONF $SKIP_LLVM -j$NPROC
                if [ -n \"\$CUBIEBSD_PATCH_HASH\" ]; then
                    echo \"\$CUBIEBSD_PATCH_HASH\" > /work/rootfs/.cubiebsd-freebsd.patch.sha256
                fi
            "
    else
        info "System already built, skipping (use --rebuild to force)"
    fi
else
    # Cap parallelism to avoid OOM in Docker Desktop during memory-intensive linking
    NCPU="$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
    NPROC=$((NCPU > 8 ? 8 : NCPU))

    # Common make.py flags: use system clang for both host and cross compilation,
    # skip building clang/lld/llvm from source (we use the system's clang 18).
    MAKEPY="python3 tools/build/make.py --host-compiler-type=clang --cross-bindir=/usr/bin --no-clean"
    SKIP_LLVM="-DWITHOUT_CLANG -DWITHOUT_LLD -DWITHOUT_LLVM_BINUTILS -DWITHOUT_LLDB -DWITHOUT_CTF -DWITHOUT_RESCUE -DWITHOUT_TESTS"
    # Enable makefs/mkimg build as bootstrap tools (needed for image creation)
    IMGTOOLS="-DWITH_DISK_IMAGE_TOOLS_BOOTSTRAP"
    TGTFLAGS="TARGET=arm TARGET_ARCH=armv7"
    # Tools needed by the kernel build that aren't in STRICT_TMPPATH
    # (because we skip _cross-tools to avoid building clang from source).
    BINTOOLS="NM=/usr/bin/nm OBJCOPY=/usr/bin/objcopy SIZE=/usr/bin/size STRINGS=/usr/bin/strings"

    info "Building world and kernel (this takes 1-2 hours on first run)..."
    # buildworld runs the full sequence: _worldtmp → _legacy → _bootstrap-tools →
    # _cross-tools → _build-tools → _libraries → everything.
    # With SKIP_LLVM, _cross-tools skips clang/lld (uses system clang 18 instead).
    # IMGTOOLS enables makefs/mkimg in _bootstrap-tools via MK_DISK_IMAGE_TOOLS_BOOTSTRAP.
    docker run --rm \
        -e MAKEOBJDIRPREFIX=/usr/obj \
        -v "$FREEBSD_SRC/usr/src":/build/freebsd-src \
        -v "$FREEBSD_OBJ":/usr/obj \
        -w /build/freebsd-src \
        "$DOCKER_IMAGE" \
        sh -c "
            set -e
            $MAKEPY buildworld $TGTFLAGS $SKIP_LLVM $IMGTOOLS $BINTOOLS -j$NPROC && \
            $MAKEPY buildkernel $TGTFLAGS KERNCONF=$KERNCONF $SKIP_LLVM $BINTOOLS -j$NPROC
        "

    # --- Step 4b: Install world + kernel into rootfs ----------------------------
    # Uses a Docker named volume for case-sensitive filesystem (macOS APFS is
    # case-insensitive, which breaks FreeBSD's install hardlinks like pae.4/PAE.4).

    info "Installing world, kernel, and distribution to rootfs..."
    docker volume rm "$ROOTFS_VOLUME" 2>/dev/null || true
    docker volume create "$ROOTFS_VOLUME"

    docker run --rm \
        -e MAKEOBJDIRPREFIX=/usr/obj \
        -v "$FREEBSD_SRC/usr/src":/build/freebsd-src \
        -v "$FREEBSD_OBJ":/usr/obj \
        -v "$ROOTFS_VOLUME":/work/rootfs \
        -w /build/freebsd-src \
        "$DOCKER_IMAGE" \
        sh -c "
            set -e
            $MAKEPY installworld $TGTFLAGS DESTDIR=/work/rootfs $SKIP_LLVM -j$NPROC && \
            $MAKEPY installkernel $TGTFLAGS DESTDIR=/work/rootfs KERNCONF=$KERNCONF $SKIP_LLVM -j$NPROC && \
            $MAKEPY distribution $TGTFLAGS DESTDIR=/work/rootfs $SKIP_LLVM
        "

    # --- Step 4c: Configure rootfs -----------------------------------------------
    # Runs inside Docker because the rootfs is in a Docker volume.

    info "Configuring rootfs..."
    docker run --rm \
        -e CUBIEBSD_PATCH_HASH="$PATCH_HASH" \
        -v "$ROOTFS_VOLUME":/work/rootfs \
        "$DOCKER_IMAGE" \
        sh -c '
            set -e

            cat > /work/rootfs/etc/fstab << EOF
# Device          Mountpoint    FStype    Options    Dump    Pass
/dev/mmcsd0s2a    /             ufs       rw         1       1
/dev/mmcsd0s1     /boot/msdos   msdosfs   rw         0       0
EOF

            cat > /work/rootfs/etc/rc.conf << EOF
hostname="cubiebsd"
ifconfig_emac0="DHCP"
sshd_enable="YES"
sendmail_enable="NONE"
growfs_enable="YES"
EOF

            cat > /work/rootfs/boot/loader.conf << EOF
# Prefer the EFI-provided DTB so we preserve the U-Boot injected
# `simple-framebuffer` node (needed for HDMI handoff via vt_simplefb).
boot_multicons="YES"
console="comconsole,vidconsole"
comconsole_speed="115200"
EOF

            # Enable ttyu0 serial console (change "off" to "on")
            if grep -q "^ttyu0.*off" /work/rootfs/etc/ttys 2>/dev/null; then
                sed "s/^ttyu0\\(.*\\)off\\(.*\\)/ttyu0\\1on\\2/" \
                    /work/rootfs/etc/ttys > /work/rootfs/etc/ttys.tmp
                mv /work/rootfs/etc/ttys.tmp /work/rootfs/etc/ttys
            fi

            mkdir -p /work/rootfs/boot/msdos
            if [ -n "$CUBIEBSD_PATCH_HASH" ]; then
                echo "$CUBIEBSD_PATCH_HASH" > /work/rootfs/.cubiebsd-freebsd.patch.sha256
            fi
            touch /work/rootfs/.cubiebsd-configured
        '
    info "Rootfs configured (Docker volume: $ROOTFS_VOLUME)"
fi

# Copy artifacts out (always, even for kernel-only rebuild)
info "Extracting kernel artifacts..."
KERN_OBJ="$FREEBSD_OBJ/build/freebsd-src/arm.armv7/sys/$KERNCONF"

if [ ! -d "$KERN_OBJ" ]; then
    # Try alternate object directory layout
    KERN_OBJ="$(find "$FREEBSD_OBJ" -type d -name "$KERNCONF" 2>/dev/null | head -1)"
fi

if [ -z "$KERN_OBJ" ] || [ ! -d "$KERN_OBJ" ]; then
    error "Cannot find kernel build output. Check Docker build logs."
fi

cp "$KERN_OBJ/kernel" "$KERNEL_ARTIFACT/kernel"

# Copy only .ko module files (skip .o, .debug, .full, .kld build intermediates)
if [ -d "$KERN_OBJ/modules" ]; then
    rm -rf "$KERNEL_ARTIFACT/modules"
    mkdir -p "$KERNEL_ARTIFACT/modules"
    find "$KERN_OBJ/modules" -name "*.ko" -exec cp {} "$KERNEL_ARTIFACT/modules/" \;
fi

info "Kernel built: $KERNEL_ARTIFACT/kernel"

# Extract makefs and mkimg host tools (built by _bootstrap-tools)
info "Extracting image tools (makefs, mkimg)..."
MAKEFS_BIN="$(find "$FREEBSD_OBJ" -path "*/legacy/bin/makefs" -type f 2>/dev/null | head -1)"
MKIMG_BIN="$(find "$FREEBSD_OBJ" -path "*/legacy/bin/mkimg" -type f 2>/dev/null | head -1)"

if [ -n "$MAKEFS_BIN" ] && [ -n "$MKIMG_BIN" ]; then
    cp "$MAKEFS_BIN" "$TOOLS_ARTIFACT/makefs"
    cp "$MKIMG_BIN" "$TOOLS_ARTIFACT/mkimg"
    chmod +x "$TOOLS_ARTIFACT/makefs" "$TOOLS_ARTIFACT/mkimg"
    info "Image tools: $TOOLS_ARTIFACT/makefs, $TOOLS_ARTIFACT/mkimg"
else
    error "Could not find makefs/mkimg in build output. _build-tools may have failed."
fi

# --- Step 5: Verify ----------------------------------------------------------

info "Verifying kernel binary..."
FILE_TYPE=$(file "$KERNEL_ARTIFACT/kernel")
case "$FILE_TYPE" in
    *ELF*32-bit*ARM*)
        info "Kernel is a valid ARM ELF binary"
        ;;
    *)
        error "Kernel binary does not appear to be ARM ELF:
$FILE_TYPE"
        ;;
esac

# --- Done ---------------------------------------------------------------------

KERN_SIZE=$(ls -lh "$KERNEL_ARTIFACT/kernel" | awk '{print $5}')
MOD_COUNT=$(find "$KERNEL_ARTIFACT/modules" -name "*.ko" 2>/dev/null | wc -l | tr -d ' ')

echo
info "Build complete:"
info "  Rootfs:      Docker volume '$ROOTFS_VOLUME'"
info "  Kernel:      $KERNEL_ARTIFACT/kernel ($KERN_SIZE, $MOD_COUNT modules)"
info "  Image tools: $TOOLS_ARTIFACT/makefs, $TOOLS_ARTIFACT/mkimg"
info ""
info "Next: run ./scripts/build-image.sh to create a bootable SD card image"
