#!/bin/bash

# =============================================================================
# Script: magisk_avb_prepare.sh
# Description: Prepare Magisk by downloading, unpacking and copying files.
# =============================================================================
#
# Run `source magisk avb_setenv.sh` to set parameters before running this.
#
# USAGE EXAMPLE:
#   ./magisk_avb_prepare.sh
#
# =============================================================================

set -euo pipefail

echo ""
echo "============================================"
echo " Magisk AVB Environment Variables"
echo "============================================"
echo ""
echo "  MAGISK_VERSION:   $MAGISK_VERSION"
echo "  MAGISK_BASEDIR:   $MAGISK_BASEDIR"
echo "  MAGISK_APKNAME:   $MAGISK_APKNAME"
echo "  MAGISK_APKFILE:   $MAGISK_APKFILE"
echo "  MAGISK_APKPATH:   $MAGISK_APKPATH"
echo "  MAGISK_APKURL:    $MAGISK_APKURL"
echo "  MAGISK_UNPACKDIR: $MAGISK_UNPACKDIR"
echo "  MAGISK_RUNDIR:    $MAGISK_RUNDIR"
if [ -v MAGISK_SEEDFILE ]; then
    echo "  MAGISK_SEEDFILE:  $MAGISK_SEEDFILE"
else
    echo "  MAGISK_SEEDFILE:  (not used)"
fi
echo ""
echo "============================================"

# Check if parameters are set
if [ ! -v MAGISK_APKPATH ] || [ ! -v MAGISK_UNPACKDIR ] || 
   [ ! -v MAGISK_RUNDIR ]; then
    echo "Error: One of more required environment variables not set"
    echo "Run '{parameters} source magisk_avb_setenv.sh' to set environment first"
    exit 1
fi

SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

echo "Preparing $MAGISK_APKFILE in $MAGISK_UNPACKDIR..."

if [[ -e "$MAGISK_UNPACKDIR" ]]; then
    echo "Warning: $MAGISK_UNPACKDIR already exists, skipping download/unpack"
else
    if [[ -f "$MAGISK_APKPATH" ]]; then
        echo "$MAGISK_APKPATH exists, not downloading"
    else
        echo "$MAGISK_APKPATH does not exist, downloading from $MAGISK_APKURL..."
        mkdir -p "$(dirname "$MAGISK_APKPATH")"
        curl --output "$MAGISK_APKPATH" --location "$MAGISK_APKURL" --fail
    fi
    echo "Unpacking $MAGISK_APKFILE to $MAGISK_UNPACKDIR..."
    mkdir -p "$MAGISK_UNPACKDIR"
    unzip -q -o "$MAGISK_APKPATH" -d "$MAGISK_UNPACKDIR"
fi

mkdir -p "$MAGISK_RUNDIR"

# pregenerate deterministic seed, if needed
if [ -v MAGISK_SEEDFILE ]; then
    if [ -f "$MAGISK_SEEDFILE" ]; then
        echo "$MAGISK_SEEDFILE already exists"
    else
        echo "$MAGISK_SEEDFILE does not exist, generating"
        dd if=/dev/urandom of="$MAGISK_SEEDFILE" bs=128 count=1 2>/dev/null
    fi
fi

# Copy required files to run dir
echo "Copying files to $MAGISK_RUNDIR..."
cp -p "$SCRIPT_DIR/patch/avbtool_intercept.sh" "$MAGISK_RUNDIR/"
cp -p "$SCRIPT_DIR/patch/run_magisk_patch.sh" "$MAGISK_RUNDIR/"
cp -p "$SCRIPT_DIR/patch/toybox_intercept.sh" "$MAGISK_RUNDIR/"
if [ -v MAGISK_SEEDFILE ]; then
    cp -p "$SCRIPT_DIR/patch/run_magisk_patch_deterministic.sh" "$MAGISK_RUNDIR/"
    if [ "$MAGISK_SEEDFILE" != "$MAGISK_RUNDIR/magisk_seed.bin" ]; then
        cp -p "$MAGISK_SEEDFILE" "$MAGISK_RUNDIR/magisk_seed.bin"
    fi
fi

echo "Done!"
