# SPDX-License-Identifier: Apache-2.0
# Only a full product build or explicit release goal signs target files.
.PHONY: plato-release
droid: plato-release
_plato_tf := $(call intermediates-dir-for,PACKAGING,target_files)/$(TARGET_PRODUCT)$(if $(filter debug,$(TARGET_BUILD_TYPE)),_debug)-target_files.zip
plato-release: target-files-package otatools device/xiaomi/plato/sign-qpr2.py $(PLATO_REFERENCE)
	$(hide) OUT_DIR="$(OUT_DIR)" PLATO_HOST="$(HOST_OUT)" PLATO_KEYS="$(PLATO_KEYS)" \
	    PLATO_REFERENCE="$(PLATO_REFERENCE)" \
	    PLATO_TARGET_FILES="$(_plato_tf)" \
	    python3 device/xiaomi/plato/sign-qpr2.py
