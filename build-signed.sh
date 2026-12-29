#!/usr/bin/env bash
# Run from a terminal. Keep the compiler outside the terminal's own cgroup.
set -e
script=$(realpath "$0")
cd "${PLATO_ROM_ROOT:-$(dirname "$script")/../../..}"
if [[ ${1:-} != --in-scope ]]; then
    exec systemd-run --user --scope --slice=app.slice --unit="plato-build-$$" \
        taskset -c 0-3 /usr/bin/bash "$script" --in-scope
fi
umask 077
source build/envsetup.sh
variant=${PLATO_VARIANT:-userdebug}
case "$variant" in
    user|userdebug) ;;
    *) echo "PLATO_VARIANT must be user or userdebug" >&2; exit 2 ;;
esac
lunch plato cp4a "$variant"
export SOONG_INCREMENTAL_ANALYSIS=false GOMEMLIMIT=11GiB
m -j4
