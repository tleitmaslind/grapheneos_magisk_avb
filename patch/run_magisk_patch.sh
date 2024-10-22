#!/bin/bash

##############################################################################
# avbtool root script
# Copyright (c) 2023 Tleitmas Lind
# v1.0 2023-04-16 First release.
#
# File: run_magisk_patch.sh
#
##############################################################################
#
# This program is free software: you can redistribute it and/or modify it under 
# the terms of the GNU General Public License as published by the 
# Free Software Foundation, either version 3 of the License, 
# or (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful, 
# but WITHOUT ANY WARRANTY; without even the implied warranty of 
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. 
# See the GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License along with 
# this program. If not, see <https://www.gnu.org/licenses/>.
#
##############################################################################

##############################################################################
# This script is designed to copy required files from Magisk
# and perform rooting of boot.img
#
# Expected to be called from run_magisk_patch_deterministic.sh
##############################################################################

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# This script should be located in a directory within
# decompressed magisk.apk (parallel to assets and lib subdirs)
# e.g. 
# magisk
#  assets
#  lib
#  run <- locate in here

# boot_patch.sh from Magisk v26.0 uses ./ to call commands
# so path does not help find commands
# cd to correct working dir before calling script
# export PATH=$PATH:$SCRIPT_DIR

# Default options set for modern Pixel devices
# These may need to be changed for other devices
export BOOTMODE=true
export KEEPVERITY=true
export PREINITDEVICE=metadata
export CPU_ABI=arm64-v8a

cp $SCRIPT_DIR/../assets/boot_patch.sh $SCRIPT_DIR/
cp $SCRIPT_DIR/../assets/util_functions.sh $SCRIPT_DIR/
cp $SCRIPT_DIR/../lib/arm64-v8a/libmagiskinit.so $SCRIPT_DIR/magiskinit
# Updated boot_patch.sh (at least v28.0) uses magisk and init-ld
if [ -f $SCRIPT_DIR/../lib/arm64-v8a/libmagisk64.so ]; then 
    cp $SCRIPT_DIR/../lib/arm64-v8a/libmagisk64.so $SCRIPT_DIR/magisk64
else
    cp $SCRIPT_DIR/../lib/arm64-v8a/libmagisk.so $SCRIPT_DIR/magisk
    cp $SCRIPT_DIR/../lib/arm64-v8a/libinit-ld.so $SCRIPT_DIR/init-ld
fi
cp $SCRIPT_DIR/../lib/x86/libmagiskboot.so $SCRIPT_DIR/magiskboot
cp $SCRIPT_DIR/../assets/stub.apk $SCRIPT_DIR/

# Get absolute path of image
IMG_NAME=`realpath $1`

# Use SOURCEDMODE in boot_patch.sh
# so that ./util_functions.sh are not source in that script
# Instead, source util_functions.sh here, so can override grep_get_prop
export SOURCEDMODE=true

# Switch to directory containing the script
cd "$SCRIPT_DIR"
source ./util_functions.sh

# Override grep_get_prop to return value in $CPU_ABI
grep_get_prop() {
    if [ "$1" = "ro.product.cpu.abi" ]; then
        echo "$CPU_ABI"
    fi
}
api_level_arch_detect

source ./boot_patch.sh "$IMG_NAME"

