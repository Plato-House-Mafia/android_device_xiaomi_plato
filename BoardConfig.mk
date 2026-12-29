#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/plato

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := plato

# Display
TARGET_SCREEN_DENSITY := 440
TARGET_USES_VULKAN := true

# Properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_SYSTEM_EXT_PROP += $(DEVICE_PATH)/system_ext.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Security Patch Level
BOOT_SECURITY_PATCH := 2026-09-01
VENDOR_SECURITY_PATCH := $(BOOT_SECURITY_PATCH)

# Sepolicy
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/private

# Inherit from mt6895-common
include device/xiaomi/mt6895-common/BoardConfigCommon.mk

# Inherit the proprietary files
include vendor/xiaomi/plato/BoardConfigVendor.mk

# Inherit from miuicamera-plato
-include device/xiaomi/plato-miuicamera/BoardConfig.mk

-include $(DEVICE_PATH)/plato-local.mk
PLATO_KERNEL_SRC ?= kernel/xiaomi/mt6895
PLATO_CLANG ?= prebuilts/clang/host/linux-x86/clang-r639965
PLATO_CSF ?= vendor/xiaomi/mt6895-common/proprietary/vendor/firmware/mali_csffw.bin
PLATO_KEYS ?= keys/plato-local
PLATO_REFERENCE ?= $(PLATO_KEYS)/reference.zip
PLATO_KERNEL := $(OUT_DIR)/target/product/plato/obj/PLATO_KERNEL/dist
PLATO_LISTS := $(DEVICE_PATH)/kernel-lists
TARGET_PREBUILT_KERNEL := $(PLATO_KERNEL)/Image.gz
BOARD_PREBUILT_DTBIMAGE_DIR :=
BOARD_PREBUILT_DTBOIMAGE := $(PLATO_KERNEL)/dtbo.img
BOARD_KERNEL_CMDLINE += ramoops.record_size=65536 pstore.kmsg_bytes=49152 pstore.compress=none panic=5
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(addprefix $(PLATO_KERNEL)/early/,$(strip $(file <$(PLATO_LISTS)/early.list)))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(strip $(file <$(PLATO_LISTS)/modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(strip $(file <$(PLATO_LISTS)/modules.load.recovery))
BOARD_VENDOR_KERNEL_MODULES := $(addprefix $(PLATO_KERNEL)/modules/,$(strip $(file <$(PLATO_LISTS)/modules.list)))
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(strip $(file <$(PLATO_LISTS)/vendor.load))
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE += device/xiaomi/plato/configs/framework_matrix.xml

# Local AVB signing. Keep the private key outside the device repository.
BOARD_AVB_KEY_PATH := $(PLATO_KEYS)/avb.pem
ifeq ($(wildcard $(BOARD_AVB_KEY_PATH)),)
$(error Missing Plato AVB signing key at $(BOARD_AVB_KEY_PATH))
endif
BOARD_AVB_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := $(BOARD_AVB_KEY_PATH)
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := $(BOARD_AVB_ALGORITHM)
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := $(BOARD_AVB_KEY_PATH)
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := $(BOARD_AVB_ALGORITHM)
BOARD_AVB_RECOVERY_KEY_PATH := $(BOARD_AVB_KEY_PATH)
BOARD_AVB_RECOVERY_ALGORITHM := $(BOARD_AVB_ALGORITHM)

# Plato uses the standard recovery UI and has no Pixel Citadel chip.
$(call soong_config_set_bool,plato,without_pixel_citadel,true)

# GrapheneOS does not ship org.lineageos.euicc, the Xiaomi overlay target.
$(call soong_config_set_bool,plato,without_lineage_euicc,true)

# 39-bit userspace VA on the MT6895 kernel.
$(call soong_config_set,plato,compact_malloc,enabled)
