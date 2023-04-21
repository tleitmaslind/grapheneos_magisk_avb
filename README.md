# GrapheneOS with Magisk and Android Verified Boot

This repository provides instructions and relevant scripts to incorporate Magisk installation into the boot image during the build process of GrapheneOS to generate signed versions of the release package and OTA update files. These can be used to install (and update) versions of GrapheneOS with root and the bootloader locked.

Acknowledgements: Thank you to the developers of [GrapheneOS](https://grapheneos.org/), [Magisk](https://github.com/topjohnwu/Magisk) and [Mohammad Rezaei](https://gist.github.com/mohrezaei), whose [gist](https://gist.github.com/mohrezaei/69dae8c7d43c543b38ee5d33f67400b5) this method is based on.

## Warnings and notes

**The use of root with GrapheneOS is not officially supported as it is considered to compromise security**. I do not recommend you use this unless you understand the compromise being made. Nevertheless, incorporation of Magisk installation into the build is relatively straightforward and can be done with a few simple scripts.

**Do not disable OEM unlocking (via the checkbox in "Developer options" in the device settings) when using a locked bootloader with root**. This is critical since root could potentially corrupt the system and make it unbootable. Without the ability to unlock the bootloader and reflash, your device could be hard bricked!

This method only uses GrapheneOS being built from the official sources, Magisk itself, and a few small scripts provided in the repository. **Ensure you obtain the GrapheneOS sources and Magisk from the official sites only**. You can and should examine these scripts yourself so that you understand what is being done, rather than trusting this random git repository.

Key your release keys in a safe location and ensure these are encrypted with a secure password. You will need these keys to generate updated builds.

The implementation here uses a fixed seed when performing Magisk installation. This allows the run to be deterministic i.e. byte identical (unsigned) `boot.img` files with Magisk are produced each run (however, the signing process itself uses a random salt so the signed images are not byte identical).

As an alternative to building from source, if you would like to apply Magisk root and resign the official GrapheneOS images, this should be possible using [avbroot](https://github.com/chenxiaolong/avbroot). See the instructions on XDA by FireRattus (here)[https://forum.xda-developers.com/t/guide-to-lock-bootloader-while-using-rooted-grapheneos-magisk-root.4510295/].

## Implementation details

1) The repository contains `avbtool_intercept.sh` and `toybox_intercept.sh` shell scripts. These scripts are designed to replace the original `avbtool` and `toybox` commands during the step to generated a signed release build (e.g. `script/release.sh flame`). The original files are expected to be saved as `avbtool_orig` and `toybox_orig`.
2) `avbtool_intercept.sh` intercepts signing requests for partition images. When a signing request for the boot image is detected, it will invoke the `run_magisk_patch_deterministic.sh` script before continuing. The script always runs the original `avbtool` command with the original options before exiting.
3) `run_magisk_patch_deterministic.sh` creates a mount namespace to run Magisk in and mounts a pregenerate file of bits as `/dev/urandom` within this namespace. This ensures the Magisk installation is deterministic. `run_magisk_patch.sh` is then invoked.
4) `run_magisk_patch.sh` sets up the environment for invoking Magisk itself, by copying the relevant Magisk files and setting the environment variables, and then invoking the Magisk `boot_patch.sh` script to install Magisk in the boot image.
5) `toybox_intercept.sh` intercepts the `toybox` utility, as this produces an error when later processing the modified `boot.img` during the build. This script allows this error to be ignored by invoking the original command by absorbing the error code when the offending command is detected. For other commands, the script simply invokes the original command. This may be an optional step, as the build may still complete regardless of the toybox error.

## How to use
1) Ensure you are able to build GrapheneOS from source for your device, based on the [instructions provided by the GrapheneOS team](https://grapheneos.org/build). You should generate your own release keys, and be able to produce a signed release build (i.e. all the way to the `script/release.sh` step).
2) Download the Magisk APK file from the [official git repository](https://github.com/topjohnwu/Magisk/releases).
3) Clone this git repository
1) Edit `avbtool_intercept.sh` to update `MAGISKDIR` and `MAGISKVERSION`. `MAGISKDIR` should be an absolute path for a working directory for performing the Magisk commands. While `MAGISKVERSION` is the version of Magisk being used, to match the `.apk` name (e.g. `Magisk-v26.1.apk`). The script will need to be modified further if you want to use non-major release of Magisk
MAGISKDIR=/buildroot/magisk

Newer Magisk versions (v25.2 or later) require a `preinit` device setting, which has been hardcoded into the `run_magisk_patch.sh` script. You will need to check this is correct for your device by installing Magisk on your device and running "Install/Select and Patch a File" in Magisk to patch a `boot.img` file (see also [Magisk preinit device in the avbroot README](https://github.com/chenxiaolong/avbroot#magisk-preinit-device). You can use the unrooted version you built for your device. Alternatively, the `boot.img` file from an official GrapheneOS build for your device could be used (located within the `image-$DEVICE-$BUILD_NUMBER.zip` file, which is within the `$DEVICE-factory-$BUILD_NUMBER.zip` file)


Example of the `avbtool` command to sign a boot image:
```
#  Xxx Jan 01 00:00:01 UTC 2023: avbtool add_hash_footer --image /tmp/ramdisk/tmpj_93qt1l --partition_size 67108864 --partition_name boot --prop com.android.build.boot.os_version:13 --prop com.android.build.boot.fingerprint:google/flame/flame:13/TP1A.221005.002.B2/2023041100:user/release-keys --prop com.android.build.boot.security_patch:2022-11-01
```

Example of a `toybox` command that generates an error:
```
Example of the avbtool command to sign a boot image:
#  Xxx Jan 01 00:01:01 UTC 2023: toybox cpio -F /tmp/ramdisk/boot_2rs9abgd.img/uncompressed_ramdisk -i
cpio: create .backup/.magisk: Permission denied
cpio: create .backup/.rmlist: Permission denied
cpio: create .backup/first_stage_ramdisk/fstab.sm8150: Permission denied
cpio: .backup/init: Permission denied

```

PREINITDEVICE
```
# Modify the following as required
# This is the version of Magisk being used; used to derive APK name for download
export MAGISK_VERSION=v26.1
# This is the working directory used for Magisk
export MAGISK_DIR=`realpath ~/magisk`


# The following derive other variables from the above
# the APK being used should be $MAGISK_APKNAME.apk
export MAGISK_APKNAME=Magisk-$MAGISK_VERSION
export MAGISK_DIR=~/magisk

# directory used to download APK to 
export MAGISK_APKDLDIR=$MAGISK_DIR/apk 
# directory used to decompress APK to
export MAGISK_APKDIR=$MAGISK_DIR/$MAGISK_APKNAME
# working directory; files from this repo cloned into here and used
# as working directory when running magic. MUST be within $MAGISK_APKDIR
export MAGISK_RUNDIR=$MAGISK_APKDIR/run

# check everything has been set up
echo $MAGISK_VERSION
echo $MAGISK_APKNAME
echo $MAGISK_DIR
echo $MAGISK_APKDLDIR
echo $MAGISK_APKDIR
echo $MAGISK_RUNDIR

# make dirs, download Magisk and unzip
mkdir -p $MAGISK_DIR
mkdir -p $MAGISK_APKDLDIR
mkdir -p $MAGISK_APKDIR
mkdir -p $MAGISK_RUNDIR
cd "$MAGISK_APKDLDIR" && curl -OL "https://github.com/topjohnwu/Magisk/releases/download/$MAGISK_VERSION/$MAGISK_APKNAME.apk"
unzip -o "$MAGISK_APKDLDIR/$MAGISK_APKNAME.apk" -d "$MAGISK_APKDIR"


# pregenerate deterministic seed, if needed
MAGISK_SEEDFILE=$MAGISK_RUNDIR/magisk_seed.bin
if [ -f "$MAGISK_SEEDFILE" ]; then
    echo "$MAGISK_SEEDFILE already exists"
else
    echo "$MAGISK_SEEDFILE does not exists, generating"
    cat /dev/urandom | head -c 128 >"$MAGISK_SEEDFILE"
fi

# git clone 

```

1) This repository repackages the `otatools.zip` file generated by the `m otatools-package` command to package new versions of `avbtool` and `toybox`. The new versions are simple shell scripts that intercept these commands and invoke the original files as needed. The original files are saved as `avbtool_orig` and `toybox_orig`.
2) The new `avbtool` shell script detects when a signing request for 

## Initial installation to your device

1) Flash as per the [GrapheneOS CLI Install instructions](https://grapheneos.org/install/cli) using the factory image (`$DEVICE-factory-$BUILD_NUMBER.zip`) you built. You can verify your the signature of the file using your signify public key, if desired (use your own `factory.pub` at the signify step).
2) Prior to locking the bootloader, install the Magisk APK on your phone. On first run, Magisk may ask to perform additional installation and reboot.
3) Confirm root is working (e.g. running a terminal emulator and issuing an `su` command).
4) (Optional) Verify that AVB is working correctly by running `dmesg | grep libfs_avb` as root in a terminal or shell. You should get:
```
init: [libfs_avb]Returning avb_handle with status: Success
```
5) Lock the bootloader as per the GrapheneOS instructions. Verify OEM unlocking is still enabled in the Developer options of your phone. DO NOT disable OEM unlocking in your phone!

## Updating to a new version

1) Generate an updated build with your release keys and this tool (to root). 
2) The OTA update zip file (`$DEVICE-ota-update-$BUILD_NUMBER.zip`) can be sideloaded with `adb sideload` to update your device. See [GrapheneOS/Usage guide/Updates/Sideloading](https://grapheneos.org/usage#updates-sideloading).

## Further notes

It should be possible to root/unroot a device that has a locked bootloader using rooted or non-rooted OTA update files and `adb sideload`, as long as the updates or of the same version or later, and signed with the same release keys.

Tested with `flame` using Magisk v26.0 and v26.1, GrapheneOS TP1A.221005.002.B2.2023041100 and TP1A.221005.002.B2.2023030400.

## License
Copyright © 2023 Tleitmas Lind.
All code in this repository is licensed under GPLv3.




