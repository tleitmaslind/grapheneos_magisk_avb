#!/bin/bash

# =============================================================================
# Script: magisk_avb_inject.sh
# Description: Inject modified commands into otatools.zip
# =============================================================================
#
# Run `magisk_avb_prepare.sh` to prepare working directory before use.
#
# USAGE EXAMPLE:
#   ./magisk_avb_inject.sh {otatools_path}
#
# =============================================================================

if [ -z "$1" ]; then
    echo "Error: Provide path to otatools.zip as first parameter"
    echo "Usage example: $0 {otatools_path}"
    exit 1
fi

set -euo pipefail

OTA_PATH="$1"
OTA_BACKUPPATH="${OTA_PATH%.zip}.backup.zip"

# Check if OTA_PATH exists
if [ ! -f "$OTA_PATH" ]; then
    echo "Error: File '$OTA_PATH' does not exist"
    exit 1
fi

echo ""
echo "============================================"
echo " Magisk AVB Environment Variables"
echo "============================================"
echo ""
echo "  MAGISK_RUNDIR:    $MAGISK_RUNDIR"
echo ""
echo "============================================"


if unzip -l "$OTA_PATH" | grep -q "avbtool_orig"; then
    echo "$OTA_PATH has been modified already (contains 'avbtool_orig')"
    
    # Generate backup filename by replacing .zip with .backup.zip
    
    if [ -f "$OTA_BACKUPPATH" ]; then
        read -p "Backup file '$OTA_BACKUPPATH' exists. Restore from backup and re-inject? (y/n): " answer
        if [ "$answer" = "y" ] || [ "$answer" = "Y" ]; then
            cp "$OTA_BACKUPPATH" "$OTA_PATH"
            echo "Restored '$OTA_PATH' from backup '$OTA_BACKUPPATH'"
        else
            echo "Exiting without changes"
            exit 0
        fi
    else
        echo "Backup file '$OTA_BACKUPPATH' not found, cannot re-inject"
        exit 1
    fi
fi

# Make backup of $OTA_PATH to $OTA_BACKUPPATH
if [ -f "$OTA_BACKUPPATH" ]; then
    if ! cmp -s "$OTA_PATH" "$OTA_BACKUPPATH"; then
        # should never get here but worth checking so we don't replace backup
        echo "Error: Backup file '$OTA_BACKUPPATH' exists but differs from '$OTA_PATH'"
        exit 1
    fi
else
    cp -p "$OTA_PATH" "$OTA_BACKUPPATH"
    echo "Created backup: $OTA_BACKUPPATH"
fi

# Create temp working directory & with clean-up
OTA_WORK_DIR=$(mktemp -d)
trap 'rm -rf "$OTA_WORK_DIR"' EXIT

# Copy otatools to working directory, this copy will be modified
cp -p "$OTA_PATH" "$OTA_WORK_DIR/otatools.zip"

# Unpack only bin/avbtool and bin/toybox
OTA_UNPACK_DIR="$OTA_WORK_DIR/unpack"
mkdir -p "$OTA_UNPACK_DIR"
unzip -q -o "$OTA_WORK_DIR/otatools.zip" "bin/avbtool" "bin/toybox" -d "$OTA_UNPACK_DIR"

# Backup original files
mv "$OTA_UNPACK_DIR/bin/avbtool" "$OTA_UNPACK_DIR/bin/avbtool_orig"
mv "$OTA_UNPACK_DIR/bin/toybox" "$OTA_UNPACK_DIR/bin/toybox_orig"

# Replace with intercept scripts
cp -p "$MAGISK_RUNDIR/avbtool_intercept.sh" "$OTA_UNPACK_DIR/bin/avbtool"
cp -p "$MAGISK_RUNDIR/toybox_intercept.sh" "$OTA_UNPACK_DIR/bin/toybox"
chmod +x "$OTA_UNPACK_DIR/bin/avbtool"
chmod +x "$OTA_UNPACK_DIR/bin/toybox"

# Update zip with modified files
zip -d "$OTA_WORK_DIR/otatools.zip" "bin/avbtool" "bin/toybox"
(cd "$OTA_UNPACK_DIR" && zip -ur "$OTA_WORK_DIR/otatools.zip" "./bin")

# Copy modified zip to original location
cp -p "$OTA_WORK_DIR/otatools.zip" "$OTA_PATH"


echo "Successfully injected intercept scripts into $OTA_PATH"
echo "Ready to intercept avbtool signing of boot.img to apply Magisk Patch first"
echo 'Ensure ota packaging is run from an environment with $MAGISK_RUNDIR defined'
echo "e.g. current environment"

if [[ "$MAGISK_RUNDIR" != /* ]]; then
    echo "Warning: MAGISK_RUNDIR is not an absolute path: $MAGISK_RUNDIR" >&2
    echo "avtool intercept may not working correctly" >&2
fi

