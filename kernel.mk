# SPDX-License-Identifier: Apache-2.0
# Kbuild owns incremental dependency tracking. Preserve unchanged timestamps.
.PHONY: plato-kernel-check plato-kernel
plato-kernel-check:
_plato_image := $(PLATO_KERNEL)/Image.gz
_plato_dtb := $(PLATO_KERNEL)/dtb/mt6895.dtb
_plato_outputs := $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES) $(BOARD_VENDOR_KERNEL_MODULES) $(_plato_dtb) $(PLATO_KERNEL)/dtbo.img
$(_plato_image): .KATI_IMPLICIT_OUTPUTS := $(_plato_outputs)
.KATI_RESTAT: $(_plato_image)
$(_plato_image): plato-kernel-check $(PLATO_CSF) $(PLATO_CLANG)/bin/clang $(PLATO_KERNEL_SRC)/build-plato.sh
	@echo "Building Plato kernel and modules"
	$(hide) /bin/bash device/xiaomi/plato/prepare-kernel.sh "$(PLATO_KERNEL_SRC)" "$(PLATO_CLANG)" "$(PLATO_CSF)" "$(PLATO_KERNEL)"

plato-kernel: $(_plato_image)
$(PRODUCT_OUT)/kernel: $(_plato_image)
	$(copy-file-to-target)
$(PRODUCT_OUT)/dtb.img: $(_plato_dtb)
	$(copy-file-to-target)
