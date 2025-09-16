#!/bin/bash
# generate-patches.sh

set -e

# Usage check
if [[ "$1" == "-h" || "$1" == "--help" || $# -lt 3 ]]; then
    echo "Usage: $0 KERNEL_DIR PATCHES_DIR BASE_COMMIT"
    echo "Examples:"
    echo "  $0 ~/linux-6.13 ~/patches/6.13 ffd294d346d185b70e28b1a28abe367bbfe53c04"
    exit 1
fi

KERNEL_DIR="$1"
PATCHES_DIR="$(realpath "$2")"
BASE_COMMIT="$3"

# Validate inputs
[[ ! -d "$KERNEL_DIR" ]] && { echo "Error: KERNEL_DIR '$KERNEL_DIR' not found"; exit 1; }
git -C "$KERNEL_DIR" rev-parse --git-dir >/dev/null 2>&1 || { echo "Error: Not a git repo"; exit 1; }
git -C "$KERNEL_DIR" rev-parse "$BASE_COMMIT" >/dev/null 2>&1 || { echo "Error: Commit '$BASE_COMMIT' not found"; exit 1; }
mkdir -p "$PATCHES_DIR" || { echo "Error: Cannot create patches dir"; exit 1; }

# Files to patch
FILES=(
    arch/arm64/include/asm/syscall_wrapper.h
    arch/riscv/include/asm/syscall_wrapper.h
    arch/x86/include/asm/syscall_wrapper.h
    arch/x86/mm/mmap.c
    drivers/Kconfig
    drivers/Makefile
    fs/Kconfig
    fs/Makefile
    fs/binfmt_elf.c
    fs/exec.c
    fs/ioctl.c
    fs/namespace.c
    fs/open.c
    include/linux/compat.h
    include/linux/syscalls.h
    kernel/module/main.c
    kernel/reboot.c
    kernel/sys.c
    mm/util.c
    net/core/dev.c
    net/socket.c
)

cd "$KERNEL_DIR"

# Generate patches
for file in "${FILES[@]}"; do
    if [[ ! -f "$file" ]]; then
        echo "⚠ Missing: $file"
        continue
    fi

    if git diff --quiet "$BASE_COMMIT" -- "$file"; then
        echo "⚪ No changes: $file"
        continue
    fi

    patch_dir="$PATCHES_DIR/$(dirname "$file")"
    patch_name="$(basename "$file").patch"
    mkdir -p "$patch_dir"
    git diff "$BASE_COMMIT" -- "$file" > "$patch_dir/$patch_name"
    echo "✅ $file -> $patch_name"
done

echo "Done! Patches in $PATCHES_DIR"
