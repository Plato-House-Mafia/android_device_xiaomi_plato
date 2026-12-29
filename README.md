# Xiaomi 12T (plato) · GrapheneOS QPR2

Sync the public kernel at kernel/xiaomi/mt6895. Install Android Clang r639965
and supply the matching Mali arch10.8 CSF, signing keys and an earlier trusted
signed target-files archive. See plato-local.mk.example for local path overrides.
Copy that file to plato-local.mk to use a separate CSF file. The stock vendor
firmware in the development checkout has a different hash.

From the Android root:

```bash
source build/envsetup.sh
lunch plato cp4a user
m -j4
```

Android.mk attaches the kernel to the product image dependencies and the
verified release to droid. Use m plato-kernel for kernel outputs only and
m plato-release for signed target files and verified images. Individual
image targets do not run the release signer. Use the verified-images directory
under OUT_DIR/plato-releases for publication. The release signer checks the
existing Plato platform and AVB key fingerprints and the previous APK signers.
A new distributor must configure their own trusted signing identity.

Kernel outputs stay in the product object directory. Kbuild checks dependencies
each invocation. The host needs GNU make, rsync, kmod, Python 3.11+, dtc
or Android's dtc prebuilt, and the dependencies listed by the kernel project.
The PORTING-QPR2.md log describes previous builds.

## Source layout

Use branch 17-qpr2 for these repositories.

    android_device_xiaomi_plato             device/xiaomi/plato
    android_device_xiaomi_mt6895-common     device/xiaomi/mt6895-common
    android_device_xiaomi_plato-bootjars    device/xiaomi/plato-bootjars
    android_device_xiaomi_plato-miuicamera  device/xiaomi/plato-miuicamera
    android_device_mediatek_sepolicy_vndr   device/mediatek/sepolicy_vndr
    android_hardware_mediatek               hardware/mediatek
    android_hardware_xiaomi                 hardware/xiaomi

Use branch plato-6.12 for the kernel at kernel/xiaomi/mt6895.
Supply matching proprietary vendor trees separately, including the R54
graphics libraries, updated HAL binaries and patched camera APK.

Before lunch, from a clean Android source root with matching revisions,
check patches/bases.txt, then run in Bash:

```bash
(
  set -e
  p="$PWD/device/xiaomi/plato/patches"
  for mode in check apply; do
    while read -r path base; do
      test "$(git -C "$path" rev-parse HEAD)" = "$base"
      opts=()
      if [ "$mode" = check ]; then opts=(--check); fi
      git -C "$path" apply "${opts[@]}" "$p/${path//\//__}.patch"
    done < "$p/bases.txt"
  done
  device/xiaomi/plato-bootjars/restore.sh
)
```
