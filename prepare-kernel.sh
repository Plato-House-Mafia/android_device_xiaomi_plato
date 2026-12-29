#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
export ANDROID_ROOT=$PWD
src=$(realpath "$1")
export CLANG=$(realpath "$2")
export PLATO_CSF_FIRMWARE=$(realpath "$3")
mkdir -p "$4"
dist=$(realpath "$4")
work=${dist%/*}/workspace
mkdir -p "$work/kernel"
# Keep Kbuild outputs in OUT_DIR even on read-only Android source mounts.
for item in kernel-6.12 vendor kernel/kernel_device_modules-6.12 kernel/xaga; do
    ln -sfnT "$src/$item" "$work/$item"
done

export PATH="$CLANG/bin:$ANDROID_ROOT/prebuilts/build-tools/linux-x86/bin:/usr/bin:/bin:$PATH"
rsync -a "$src/build-plato.sh" "$work/"
rsync -a --delete "$src/kernel/plato/" "$work/kernel/plato/"
export JOBS=4
unset OUT MAKEFLAGS MFLAGS MAKELEVEL
"$work/build-plato.sh" check
"$work/build-plato.sh" build
python3 "$(dirname "$0")/stage-kernel.py" "$work" "$ANDROID_ROOT" "$CLANG" "$dist"
