#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
import filecmp
import gzip
import os
from pathlib import Path
import shutil
import subprocess as sp
import sys
import tempfile

device = Path(__file__).resolve().parent
lists = device / 'kernel-lists'
src, android, clang = map(Path, sys.argv[1:4])
build = src / 'out/thinlto/bringup/plato-build'
dt = src / 'out/plato-dt'
target = Path(sys.argv[4])
def require(ok, msg):
    if not ok:
        raise SystemExit(msg)

release = (build/'include/config/kernel.release').read_text().strip()
require(release.startswith('6.12.') and release.endswith('-plato'), release)
paths = [Path(p) for p in (build/'module-paths-xmc.txt').read_text().splitlines()]
mods = {p.name:p for p in paths}
expected = set((lists/'modules.list').read_text().split())
early = set((lists/'early.list').read_text().split())
require(len(paths) == len(mods) and mods.keys() == expected,
        f'Module inventory mismatch: {mods.keys() ^ expected}')
require(early <= expected and all(Path(n).name == n and n.endswith('.ko') for n in expected),
        'Invalid module list')
target.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(dir=target.parent, prefix='.kernel-stage-') as tmp:
    k = Path(tmp)/'kernel'
    for d in ('early','modules','dtb'):
        (k/d).mkdir(parents=True)
    shutil.copyfile(build/'arch/arm64/boot/Image.gz', k/'Image.gz')
    with gzip.open(k/'Image.gz') as f:
        require(('Linux version '+release+' ').encode() in f.read(), 'Image version mismatch')
    shutil.copyfile(dt/'mt6895.dtb', k/'dtb/mt6895.dtb')
    sp.run([sys.executable, android/'system/libufdt/utils/src/mkdtboimg.py',
            'create', k/'dtbo.img', '--page_size=4096', dt/'plato.dtbo'], check=True)
    with (k/'dtbo.img').open('ab') as f:
        f.write(bytes(-f.tell() % 4096))
    for name, path in mods.items():
        sp.run([clang/'bin/llvm-strip','--strip-debug','-o',k/'modules'/name,path],check=True)
        if name in early:
            shutil.copyfile(k/'modules'/name,k/'early'/name)
    for name, allowed in [('modules.load',early), ('modules.load.recovery',early),
                          ('vendor.load',expected)]:
        require(set((lists/name).read_text().split()) <= allowed, 'Invalid load list '+name)
    for f in k.rglob('*'):
        if f.is_file():
            dest = target / f.relative_to(k)
            dest.parent.mkdir(parents=True, exist_ok=True)
            if not dest.exists() or not filecmp.cmp(f, dest, shallow=False):
                os.replace(f, dest)
print(release, len(mods), 'modules,',len(early),'early modules')
