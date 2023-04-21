#!/bin/bash

# =============================================================================
# Script: magisk_avb_clearenv.sh
# Description: Clear environment for Magisk AVB patch. This script must be 
#              sourced. Run to reset environment so that resetting to defaults
#              works.
# =============================================================================
# =============================================================================

# Check if script is being sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "Error: This script must be sourced, not executed."
    echo "Usage: source $0"
    exit 1
fi

unset ${!MAGISK_@}

# Pretty print all exported variables
echo ""
echo "============================================"
echo " Magisk AVB Environment Variables Cleared"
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
echo "  MAGISK_SEEDFILE:  $MAGISK_SEEDFILE"
echo ""
echo "============================================"


