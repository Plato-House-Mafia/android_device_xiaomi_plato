# Plato · GrapheneOS 17 QPR2

Use source build/envsetup.sh, lunch plato-cp4a-userdebug, then m nothing
to validate the full build graph before compiling. Local AVB signing uses keys/plato-local/avb.pem, a symlink outside the device repo. APK, APEX and OTA release signing remains separate.

Kernel inputs are prebuilts from PlatoNext review-tmpkq88oznj, lab 27,
6.12.122 ThinLTO. Keep kernel-6.12 together, including the early diagnostic
module. Update Image.gz, DTB, packed DTBO and both module sets together.
The camera buffer changes in 27 still need device validation.

RHPorts Mali r54p1-11eac0 UK 1.38 from @Raphraphan replaces the 64-bit
GPU libraries. Keep the existing Vulkan loader shim and firmware.
Do not install the module ZIP over the ROM. Verify Vulkan version, EGL,
SurfaceFlinger, camera previews and suspend on hardware.

Local integration spans device/xiaomi/plato-bootjars (outside the device
repository), hardware/mediatek, hardware/xiaomi, device/xiaomi/plato,
device/xiaomi/mt6895-common and vendor/xiaomi/mt6895-common.
Preserve the following extra LineageOS checkouts before moving the tree.
- device/lineage/sepolicy d6071a6cf321eb14fbab96b9c2910ea5eccb5baa
- hardware/lineage/interfaces 17defbdde35213d2fe2cb64815b128b0b690b10f
- hardware/lineage/compat f94b92825fe40b51ad03cc000abea3405ed148f4
- hardware/nxp/nfc 0b8bf91ca3a41a207ccb7429a553dac771433ca2
- hardware/nxp/secure_element 4b5f88a55ec8413ef08f7eae94a368630c71a0a9
- vendor/qcom/opensource/vibrator d07eecb0ca03839ad5ef12a92f8c5dbffd370b8c
- hardware/google/pixel 8bd3c71cf2be40cfbe8f5a4b9bf5574ee9fbc624

## 2026-12-28 — First confirmed QPR2 boot

Signed qpr2-4vnqpkyh reached sys.boot_completed=1. The running kernel had
39-bit VA and lacked grapheneos_flags. SystemUI missed 833 of 3899 frame
deadlines. ART repeatedly tried to execute a missing dex2oat32.

Pending hardware verification after rebuilding the kernel and ROM:
- Check 48-bit VA, /proc/self/attr/grapheneos_flags and actual allocator use.
- Verify torch on/off, camera takeover and LED shutdown after service exit.
- Compare physical display against screenshots during camera preview and
  video. The display decompression change is experimental.
- Check ART logs and frame deadlines again after first-boot compilation.

Run PlatoNext/plato-6.12/kernel/plato/update-qpr2.sh before build-signed.sh.
Keep the previous signed set for rollback. The 48-bit VA change affects all
kernel modules. Do not mix the two sets.

## 2026-12-28 — 39-bit VA retry

qpr2-4y5wy_5k bootlooped. The device was already back on the earlier kernel
when inspected. No previous boot trace survived in pstore. Cause unconfirmed.

Use the 39-bit kernel with GrapheneOS SELinux flags. The Plato allocator
reserves 1 GiB per size class plus a randomized gap, with one arena. This
reduces address randomization and per-class capacity versus 32 GiB. Keep
the normal large allocation table, guards, quarantine and canaries.
Check the QPR2 build for CONFIG_CLASS_REGION_SIZE=1073741824 and after
boot check the system_server maps for malloc slab region gap and read
/proc/self/attr/grapheneos_flags. Verify actual app restrictions separately.
Compare SystemUI frame deadlines under a repeatable workload after ART settles.

## 2026-12-28 — 39-bit boot confirmed

qpr2-82g3q9gx booted. The device vbmeta digest matched the signed set.
system_server had hardened_malloc slab mappings. SystemUI reported
grapheneos_flags 0x1ff. Enforcement has not been tested.

Pending verification: ISP71 PQDIP buffer sizes restored from Plato 5.10
after two tombstones showed writes beyond a 1 MiB PQDIP_MEM_C_ID mapping.
The binary torch tile now handles CLICK. Early SurfaceFlinger durations
previously read as zero at 120 Hz. Retest the new fallback at all modes.
Reverted the ineffective display decompression experiment.

## 2026-12-28 — Plato display and messaging

The owner confirmed Android and recovery boot on qpr2-nrfuqovf with
6.12.122-android16-7-plato. This confirmation predates the changes below.

During the green preview, SurfaceFlinger reported a 1600x1200 uncompressed
NV21 camera layer with DEVICE composition and ROT_90. The kernel reported
818 MML component 3 buffer preparation failures and a zero output format.
The shipped HWC issues 0xc220644e (544 bytes). The 6.12 DRM driver now
routes this exact legacy command through the existing 5.10 converter on
MT6895 with xiaomi,plato-mm-handoff. It also preserves submission errors.
Retest live preview, rotation, Recents, recording and video playback.
Check dmesg for "buf_prepare fail comp 3" and "core prepare fail".

Added the existing Messaging product package. Check SMS role assignment
after upgrade. Enabled scheduler stack end checks and deferrable KFENCE
sampling. Kernel configuration, VINTF and three display objects passed
host checks. Full build and on-device validation pending.

## 2026-12-28 — Camera sensor and APUSYS follow-up

The MT6895 HAL sends 0x80044dcd for the current sensor clock. Support both
clock widths and restrict the legacy seamless scenario reply to 20 entries.
Translate RV2 userspace memory and inference requests 0xc0284121 and
0xc0604122 on Plato. Run bash kernel/plato/testing/check-plato-hal.sh from
the kernel root to check layouts on the host. Runtime inference is untested.
The RGBW sensor library now uses three exact vendor properties. The empty
vibration frequency map corresponds to a HAL without frequency control.
No PSDS endpoint or hardware rollback resistance is assumed.

Retest preview, still capture, rotation and video. Inspect early logs for
MDW allocation, fence and execution errors, sensor command 8193, PLine
and tripod metadata. Check the RGBW property accesses and verify no new
SELinux denials. Keep the last working signed image set available.
