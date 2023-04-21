#!/bin/bash

##############################################################################
# avbtool root script
# Copyright (c) 2023 Tleitmas Lind
# v1.0 2023-04-16 First release.
#
# File: avbtool_intercept.sh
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
# This script is designed to intercept avbtool signing requests
# to perform rooting of boot.img
# Should be renamed avbtool with original avbtool renamed avbtool_orig
##############################################################################

# IMPORTANT! The following variables must be setup to use this script
# Uncomment and set correctly here, or ensure these are set in the environment
# before the script is invoked

# Absolute path to working directory (must be within subdirectory with APK files)
# MAGISK_RUNDIR=/home/tleitmas/magisk/$MAGISK_APKNAME/run


# Script proper begins
SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

# Keep track of all times avbtool is invoked; for debugging purposes
echo "# " `date`: avbtool "$*" >> "$MAGISK_RUNDIR/avbtool-invokes.log"

# To intercept signining signing request for boot.img, expect:
# parameter $1 to be "add_hash_footer"
# parameter $7 to be "boot"
# parameter $3 to be path to the boot.img file
if [[ "$1" == "add_hash_footer" ]] && [[ "$7" == "boot" ]] ;
then
  IMG_NAME=`realpath $3`
  ROOTED_NAME="$MAGISK_RUNDIR/new-boot.img"
  LOGFILE="$MAGISK_RUNDIR/magisk_root.log"
  echo "###### avbtool intercept ######" > "$LOGFILE"
  echo " Rooting $3..." >> "$LOGFILE"
  if [ -f "$SCRIPT_DIR/magisk_seed.bin" ]; then
    # Use deterministic version if seed is present
    unshare --mount --map-root-user /bin/bash "$MAGISK_RUNDIR/run_magisk_patch_deterministic.sh" "$3" >> "$LOGFILE" 2>&1
  else
    unshare --mount --map-root-user /bin/bash "$MAGISK_RUNDIR/run_magisk_patch.sh" "$3" >> "$LOGFILE" 2>&1
  fi
  cat "$LOGFILE"
  echo " Copying $ROOTED_NAME to $IMG_NAME..." >> "$LOGFILE"
  cp "$ROOTED_NAME" "$IMG_NAME"
  echo " Continuing with avbtool..." >> "$LOGFILE"
fi

# Invoke original avbtool
"$SCRIPT_DIR/avbtool_orig" $*

