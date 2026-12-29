# SPDX-License-Identifier: Apache-2.0
LOCAL_PATH := $(call my-dir)
ifeq ($(TARGET_DEVICE),plato)
include $(LOCAL_PATH)/kernel.mk
include $(LOCAL_PATH)/release.mk
endif
