# GrapheneOS with Magisk and Android Verified Boot

This repository provides scripts to perform Magisk patching of the boot image during the build process of GrapheneOS to generate signed and rooted versions of the release package and OTA update files. These can be used to install (and update) versions of GrapheneOS with root and the bootloader locked.

Acknowledgements: Thank you to the developers of [GrapheneOS](https://grapheneos.org/), [Magisk](https://github.com/topjohnwu/Magisk) and [Mohammad Rezaei](https://gist.github.com/mohrezaei), whose [Gist](https://gist.github.com/mohrezaei/69dae8c7d43c543b38ee5d33f67400b5) this method is based on.

## Warnings and notes

**USE AT YOUR OWN RISK**. This has been only undergone very limited testing by myself.

**The use of root with GrapheneOS is not officially supported as it is considered to compromise security**. I do not recommend you use this unless you understand the compromise being made. Nevertheless, incorporation of Magisk installation into the build is relatively straightforward and can be done with a few simple scripts.

**Do not disable OEM unlocking (via the checkbox in "Developer options" in the device settings) when using a locked bootloader with root**. This is critical since root could potentially corrupt the system and make it unbootable. Without the ability to unlock the bootloader and reflash, your device could be hard bricked!

This method only uses GrapheneOS being built from the official sources, Magisk itself, and a few small scripts provided in the repository. **Ensure you obtain the GrapheneOS sources and Magisk from the official sites only**. You can and should examine these scripts yourself so that you understand what is being done, rather than trusting this random git repository.

Key your release keys in a safe location and ensure these are encrypted with a secure password. You will need these keys to generate updated builds.

As an alternative to building from source, if you would like to apply Magisk root and resign the official GrapheneOS images, this should be possible using [avbroot](https://github.com/chenxiaolong/avbroot). See the instructions on XDA by FireRattus [here](https://forum.xda-developers.com/t/guide-to-lock-bootloader-while-using-rooted-grapheneos-magisk-root.4510295/).

## Implementation details

1) Signing during GrapheneOS build takes place in the final step (generating the release) and makes use of the `otatools.zip` package generated in the previous step. The general idea is to modify `otatools.zip` so that a Magisk patch is incorporated prior to signing.
2) The script `magisk_avb_setenv.sh` is used to set environment variables for the patch, e.g. `MAGISK_VERSION=v26.1 MAGISK_BASEDIR=$HOME/magisk source ./magisk_avb_setenv.sh`. To clear these run `./magisk_avb_clearenv.sh`
3) The script `magisk_avb_prepare.sh` is used to download, unpack and copy relevant files from this repository to a working directory for running the Magisk patching.
4) The script `magisk_avb_inject.sh` is used to inject the hijack into `otatools.zip`, run with `./magisk_avb_inject.sh {otatools_path}`.
5) Details of the injection: This repository contains `avbtool_intercept.sh` and `toybox_intercept.sh` shell scripts in `/patch`. These scripts are used to replace the original `avbtool` and `toybox` in the `otatools.zip` package. The original files are saved as `avbtool_orig` and `toybox_orig` so these can be invoked downstream.
6) `avbtool_intercept.sh` intercepts signing requests for partition images. When a signing request for the boot image is detected, it will invoke the `run_magisk_patch.sh` or `run_magisk_patch_deterministic.sh` script before continuing. The script then runs the original `avbtool` command with the original options before exiting.
7) `run_magisk_patch.sh` runs the Magisk `boot_patch.sh` script to patch the boot image and install Magisk.
8) `run_magisk_patch_deterministic.sh` does the same but within a mount namespace that uses a 'seed file' with pregenerated random bits to feed to `/dev/urandom` within this namespace. Magisk versions before v26.1 used `/dev/urandom` when patching so this ensures the Magisk patch is deterministic i.e. produces byte-identical unsigned `boot.img` files. Not needed in later Magisk versions. Note that signing uses random salt so the signed images differ in the AVB footer and are not entirely byte identical.
9) `toybox_intercept.sh` intercepts the `toybox` utility to silently ignore an error produced by when processing the modified `boot.img` later in the build, i.e. the original command is run but exit code 0 is always returned by the script (only for the offending `toybox` call, for other calls script simply invokes the original command to return the original result). It is unclear if this is strictly necessary—the build may still complete regardless of the `toybox` error but I haven't tested this.

## How to use
1) Ensure you are able to build GrapheneOS from source for your device, based on the [instructions provided by the GrapheneOS team](https://grapheneos.org/build). You should generate your own release keys, and be able to produce a signed release build. You should test signed (unrooted) build on your device to make sure everything is working. You can relock your bootloader at this stage—as long as you are signing with the same AVB custom key, the rooted version can be installed on a locked bootloader.
2) Clone this git repository to a suitable location (e.g. a subdir in your build dir or your home dir). `cd` to the root of the repository to run the preparation scripts:
   a) Set environment: `MAGISK_VERSION=v26.1 MAGISK_BASEDIR=$HOME/magisk source ./magisk_avb_setenv.sh`
      Change `MAGISK_VERSION` as required. `MAGISK_BASEDIR` is used as the root directory within which Magisk is downloaded and unpacked, and a working directory for patching prepared. See comments in `magisk_avb_setenv.sh` for more details. If you are using Magisk v26.1 or earlier and want to use the deterministic patch, set `MAGISK_USESEED` or provide a pregenerated 128-byte seed file with `MAGISK_SEEDFILE`. If you need to change parameters, these must be cleared first with `source ./magisk_avb_clearenv.sh`.
   b) Prepare Magisk: `./magisk_avb_prepare.sh`
      This will download and unpack the selected Magisk version to `MAGISK_BASEDIR`, and prepare `MAGISK_RUNDIR` which is the working directory for the Magisk patch. Parameters can be set to provide a custom URL for download or to use predownloaded Magisk APK instead, see `magisk_avb_setenv.sh`.
   c) Inject into `otatools.zip`: `./magisk_avb_inject.sh {otatools_path}` e.g. `./magisk_avb_inject.sh {otatools_path}`. `{otatools_path` is usually `$OUT/otatools.zip` (with `$OUT` set by your build environment).
3) Confirm Magisk settings. These are hardcoded in the `run_magisk_patch.sh` script (edit the copy inside `MAGISK_RUNDIR`):
   a) `PREINITDEVICE` setting. The default is `PREINITDEVICE=metadata`. Required by newer Magisk versions (v25.2 or later). You will need to check this is correct for your device by installing Magisk on your device and running "Install/Select and Patch a File" in Magisk to patch a `boot.img` file (see also [Magisk preinit device in the avbroot README](https://github.com/chenxiaolong/avbroot#magisk-preinit-device)). You can use the unrooted `boot.img` you built for your device. Alternatively, the `boot.img` file from an official GrapheneOS build for your device could be used (located within the `image-$DEVICE-$BUILD_NUMBER.zip` file, which is within the `$DEVICE-factory-$BUILD_NUMBER.zip` file)

   b) Confirm the `BOOTMODE`, `KEEPVERIFY` and `CPU_ABI` settings. These generally should not need to be changed.
4) Run the command to generated a signed release, e.g. `script/release.sh {target}`.
5) Log files of the Magisk patch and intercepted calls to `avbroot` and `toybox` are saved in `MAGISK_RUNDIR` for debugging purposes.

## Installation to your device

1) Flash as per the [GrapheneOS CLI Install instructions](https://grapheneos.org/install/cli) using the factory image (`$DEVICE-factory-$BUILD_NUMBER.zip`) you built. You can verify your the signature of the file using your signify public key, if desired (use your own `factory.pub` at the signify step).
2) Install the Magisk APK on your phone. On first run, Magisk may ask to perform additional installation and reboot.
3) Confirm root is working (e.g. running a terminal emulator and issuing an `su` command).
4) If you have not locked your bootloader, optionally verify that AVB is working correctly by running `dmesg | grep libfs_avb` as root in a terminal or shell. You should get:
```
init: [libfs_avb]Returning avb_handle with status: Success
```
5) Lock the bootloader as per the GrapheneOS instructions. Verify OEM unlocking is still enabled in the Developer options of your phone. DO NOT disable OEM unlocking in your phone!

## Updating to a new version

1) Generate an updated build with your release keys and this tool (to root). 
2) The OTA update zip file (`$DEVICE-ota-update-$BUILD_NUMBER.zip`) can be sideloaded with `adb sideload` to update your device. See [GrapheneOS/Usage guide/Updates/Sideloading](https://grapheneos.org/usage#updates-sideloading).

## Further notes

It is possible to root/unroot a device that has a locked bootloader using rooted or non-rooted OTA update files and `adb sideload`, as long as the updates are of the same version or later, and signed with the same release keys.

Tested with `flame` using Magisk v26.0 and v26.1, GrapheneOS TP1A.221005.002.B2.2023041100 and TP1A.221005.002.B2.2023030400.

## Change log

- v1.01 2024-10-22
    - Update for Magisk v28.0 (allow copy `libmagisk.so` and `libinit-ld.so` 
      if `libmagisk64` doesn't exit)

- v1.0 2023-11-22
    - First release, tested with Magisk v26.1


### Appendix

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

## License
Copyright © 2023 Tleitmas Lind.
All code in this repository is licensed under GPLv3.
