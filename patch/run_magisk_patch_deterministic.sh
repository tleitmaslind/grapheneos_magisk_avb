#!/bin/bash

##############################################################################
# avbtool root script
# Copyright (c) 2023 Tleitmas Lind
# v1.0 2023-04-16 First release.
#
# File: run_magisk_patch_deterministic.sh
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
# This script is designed to invoke run_magisk_patch.sh within a mount namespace
# to allow deterministic run by setting random seed to fixed value.
#
# Usage: 
#   1) Save pregenerated seed in the same directory as the script:
#   cat /dev/urandom | head -c 128 >magisk_seed.bin
#   2) Run as:
#   run_magisk_patch_deterministic.sh <boot.img file>
##############################################################################

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
echo $SCRIPT_DIR
if [ -n "$1" ]; then
  # Run in mount namespace, mounting magisk_seed.bin as /dev/urandom
  RUN_CMD="mount --bind "$SCRIPT_DIR/magisk_seed.bin" /dev/urandom && source "$SCRIPT_DIR/run_magisk_patch.sh" "$1""
  unshare --mount --map-root-user /bin/bash -c "$RUN_CMD"
else 
  echo "Please specify a boot.img file to patch"
fi

