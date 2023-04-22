#!/bin/bash

# =============================================================================
# Script: magisk_avb_setenv.sh
# Description: Set environment for Magisk AVB patch. This script must be 
#              sourced to set the environment variables for other magisk_avb
#              scripts and the Magisk path itself.
# =============================================================================
#
# PARAMETERS:
#   These parameters have defaults but normally user should set this when 
#   invoking script.
#
#   $MAGISK_VERSION - The version number of Magisk to use
#       Example: MAGISK_VERSION=v25.0
#       Default (if not set): MAGISK_VERSION=v26.1
#       Purpose: Identifies which Magisk to use. Should correspond to an 
#       Magisk release that can be downloaded form GitHub, or that is
#       already present at $MAGISK_BASEDIR/apk/Magisk-$MAGISK_VERSION
#       Ensure you include leading 'v' character!
#
#   $MAGISK_BASEDIR - The base directory to use for locating, downloading
#       and/or unpacking Magisk 
#       Example: MAGISK_BASEDIR=$HOME/magisk
#       Default (if not set): MAGISK_VERSION=`mktemp -d -t magisk.XXXXXX`
#       Purpose: Specifies where to deploy/copy files
#                APK directory (APKs here or downlaoded here): $MAGISK_BASEDIR/apk
#                Magisk directory (APKs unpacked here): $MAGISK_BASEDIR/$MAGISK_APKNAME
#                Run directory (Magisk patch executed here): $MAGISK_BASEDIR/$MAGISK_APKNAME/run
#
#   $MAGISK_USESEED - Flag to enable deterministic Magisk output using a seed file
#       Example: MAGISK_USESEED=1
#       Purpose: When set (to any value), enables the use generation of a seed file,
#       Default: Not set (disabled)
#       Note: Not needed in Magisk 26.2 or later. 
#             See MAGISK_SEEDFILE for more information.
#
#   $MAGISK_SEEDFILE - File containing a consistent 128-byte seed used in 
#       to produce deterministic output by intercepting /dev/urandom for
#       Magisk v26.1 and earlier
#       Example: MAGISK_SEEDFILE=$HOME/magisk_seed.bin
#       Purpose: Specifies the seed file for deterministic Magisk output.
#                Only used when MAGISK_USESEED is set (any value) OR when
#                MAGISK_SEEDFILE is explicitly provided by the user.
#       Default (if MAGISK_USESEED is set but MAGISK_SEEDFILE is not):
#                $MAGISK_BASEDIR/$MAGISK_APKNAME/run/magisk_seed.bin
#       Note: Not needed in Magisk v26.2 or later. For earlier versions,
#             if neither MAGISK_USESEED nor MAGISK_SEEDFILE is set, 
#             no seed file is used and Magisk will produce non-deterministic output.
#
# OVERRIDE PARAMETERS:
#   These parameters can usually be left at default values.
#
#   $MAGISK_APKNAME - Specify a specific Magisk name (base filename without 
#       extension)
#       Normally: Magisk-$MAGISK_VERSION
#       Purpose: Override if you need to specify a name that doesn't
#                match the default scheme
#
#   $MAGISK_APKFILE - Specify a specific Magisk filename with extension
#       Normally: $MAGISK_APKNAME.apk
#       Purpose: Override if you need to specify a filename that doesn't
#                match the default scheme
#
#   $MAGISK_APKURL - Specify a URL to download Magisk APK from
#       Normally: https://github.com/topjohnwu/Magisk/releases/download/$MAGISK_VERSION/Magisk-$MAGISK_VERSION.apk
#       Purpose: Override if you need to specify a custom URL. Note that
#                download is only performed if the APK file doesn't exist 
#                already
#
#
# USAGE EXAMPLE:
#   MAGISK_VERSION=v25.0 MAGISK_BASEDIR=$HOME/magisk source ./magisk_avb_setenv.sh
#
# =============================================================================

# Check if script is being sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "Error: This script must be sourced, not executed."
    echo "Usage example: MAGISK_VERSION=v26.1 MAGISK_BASEDIR=~/magisk source $0"
    exit 1
fi

# Check if MAGISK_RUNDIR is already set
if [ -v MAGISK_RUNDIR ]; then
    echo "Error: MAGISK_RUNDIR is already set to: $MAGISK_RUNDIR"
    echo "Run 'source magisk_avb_clearenv.sh' to clear environment first"
    return 1
fi

# Set defaults if variables missing
# Or set to predetermined values based on previous variables
if [ ! -v MAGISK_VERSION ]; then
    export MAGISK_VERSION="v26.1"
fi

if [ ! -v MAGISK_BASEDIR ]; then
    export MAGISK_BASEDIR=`mktemp -d -t "magisk.XXXXXX"`
fi

# convert to absolute path
export MAGISK_BASEDIR=`realpath "$MAGISK_BASEDIR"`

if [ ! -v MAGISK_APKNAME ]; then
    export MAGISK_APKNAME="Magisk-$MAGISK_VERSION"
fi

if [ ! -v MAGISK_APKFILE ]; then
    export MAGISK_APKFILE="$MAGISK_APKNAME.apk"
fi

if [ ! -v MAGISK_APKURL ]; then
    export MAGISK_APKURL="https://github.com/topjohnwu/Magisk/releases/download/$MAGISK_VERSION/Magisk-$MAGISK_VERSION.apk"
fi


# Download dir / or dir to expect apk to be located in
export MAGISK_APKPATH="$MAGISK_BASEDIR/apk/$MAGISK_APKFILE"

# apk is decompressed to this dir
export MAGISK_UNPACKDIR="$MAGISK_BASEDIR/$MAGISK_APKNAME"

# working directory; files from this repo cloned into here and used
# as working directory when running magic. MUST be within $MAGISK_UNPACKDIR
export MAGISK_RUNDIR=$MAGISK_UNPACKDIR/run

# Only set MAGISK_SEEDFILE if MAGISK_USESEED is set or if user provided MAGISK_SEEDFILE
if [ -v MAGISK_USESEED ] || [ -v MAGISK_SEEDFILE ]; then
    if [ ! -v MAGISK_SEEDFILE ]; then
        export MAGISK_SEEDFILE="$MAGISK_RUNDIR/magisk_seed.bin"
    fi
fi

# Helper function to ensure variable is exported
# ensures the variable is exported if script sourced with temp variable
export_var() {
    local var_name="$1"
    local var_value="${!var_name}"
    unset "$var_name"
    export "$var_name"="$var_value"
}

# Export all variables
export_var MAGISK_VERSION
export_var MAGISK_BASEDIR
export_var MAGISK_APKNAME
export_var MAGISK_APKFILE
export_var MAGISK_APKPATH
export_var MAGISK_APKURL
export_var MAGISK_UNPACKDIR
export_var MAGISK_RUNDIR
if [ -v MAGISK_SEEDFILE ]; then export_var MAGISK_SEEDFILE; fi

# Pretty print all exported variables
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

