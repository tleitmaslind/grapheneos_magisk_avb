#!/bin/bash


##############################################################################
# avbtool root script
# Copyright (c) 2023 Tleitmas Lind
# v1.0 2023-04-16 First release.
#
# File: toybox_intercept.sh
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
# This script is designed to intercept toybox to 
# Should be renamed toybox with original toybox renamed toybox_orig
##############################################################################

# IMPORTANT! The following variables must be setup to use this script
# Uncomment and set correctly here, or ensure these are set in the environment
# before the script is invoked

# Absolute path to working directory
# MAGISK_RUNDIR=/home/tleitmas/magisk/$MAGISK_APKNAME/run


# Script proper begins
SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

# Keep track of all times toybox is invoked; for debugging purposes
echo "# " `date`: toybox "$*" >> "$MAGISK_RUNDIR/toybox-invokes.log"

# Avoid the following error: 
# common.py - WARNING : Unable to get boot image build props: Failed to run command '['toybox', 'cpio', '-F', '/buildroot/tmp/boot_6wtew77y.img/uncompressed_ramdisk', '-i']' (exit code 1):

# Signing request for boot.img, perform rooting first
if [[ "$1" == "cpio" ]] && [[ "$2" == "-F" ]] ;
then
  echo "###### toybox intercept ######" >> "$MAGISK_RUNDIR/toybox-invokes.txt"
  "$SCRIPT_DIR/toybox_orig" $* >> "$MAGISK_RUNDIR/toybox-invokes.txt" 2>&1
  echo "Ignoring if error above, exit with return code to 0" >> "$MAGISK_RUNDIR/toybox-invokes.txt"
  exit 0
fi

# Invoke original toybox
"$SCRIPT_DIR/toybox_orig" $*
