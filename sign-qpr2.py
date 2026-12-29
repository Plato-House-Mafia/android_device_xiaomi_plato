#!/usr/bin/env python3
"""Sign a Plato QPR2 target-files archive locally and stage fastboot images."""
import hashlib
import io
import os
from pathlib import Path
import re
import shutil
import subprocess as sp
import tempfile
from zipfile import ZipFile

root = Path(__file__).resolve().parents[3]
os.chdir(root)
os.umask(0o077)
os.sched_setaffinity(0, sorted(os.sched_getaffinity(0))[:4])
out = Path(os.environ.get('OUT_DIR','out')).resolve()
host = Path(os.environ.get('PLATO_HOST',out/'host/linux-x86')).resolve()
os.environ['PATH'] = f'{host}/bin:{root}/prebuilts/jdk/jdk25/linux-x86/bin:' + os.environ['PATH']
keys = Path(os.environ.get('PLATO_KEYS','keys/plato-local'))
source = Path(os.environ['PLATO_TARGET_FILES'])
reference = Path(os.environ.get('PLATO_REFERENCE', keys/'reference.zip'))
def run(*args):
    sp.run(args, check=True)

def output(*args):
    return sp.check_output(args)

def require(cond, msg):
    if not cond:
        raise SystemExit(msg)

def cert(name):
    return output('openssl','x509','-in', keys/(name+'.x509.pem'),'-outform','DER')

def digest(data):
    return hashlib.sha256(data).hexdigest()

def signer(apk):
    text = output('java','--enable-native-access=ALL-UNNAMED','-jar',
                  'prebuilts/sdk/tools/linux/lib/apksigner.jar','verify','--print-certs',apk)
    return re.search(rb'certificate SHA-256 digest: ([0-9a-f]{64})', text)[1].decode()

def extras(z):
    args = []
    apexes = {Path(p).name for p in z.namelist() if '/apex/' in p and p.endswith('.apex')}
    require('com.android.art.apex' in apexes, 'No ART APEX')
    for a in sorted(apexes):
        args += ['--extra_apks',f'{a}={keys}/releasekey',
                 '--extra_apex_payload_key',f'{a}={keys}/avb.pem']
    policy = Path('script/generate-release.sh').read_text()
    for name,key in re.findall(r'--extra_apks ([\w.]+\.apk)="\$KEY_DIR/(\w+)"',policy):
        args += ['--extra_apks', f'{name}={keys}/{key}']
    return args

for name in 'platform releasekey media shared nfc networkstack bluetooth sdk_sandbox gmscompat_lib'.split():
    pub = output('openssl','pkey','-inform','DER','-in',keys/(name+'.pk8'),'-pubout','-passin','pass:')
    require(pub == output('openssl','x509','-in',keys/(name+'.x509.pem'),'-pubkey','-noout'), name)
require(digest(cert('platform')) == '7198245360a0f04f38255b96e40ea3d8a5b244a113d09db70f8d5339c4879562','Different platform key')
dest = out/'plato-releases'
dest.mkdir(exist_ok=True)
work = Path(tempfile.mkdtemp(dir=dest,prefix='qpr2-')).resolve()
print(work, flush=True)
os.environ['TMPDIR'] = str(work)
pub = work/'avbpub'
run('avbtool','extract_public_key','--key',keys/'avb.pem','--output',pub)
require(digest(pub.read_bytes()) == '32b2f4e6967276f615f74ddf6991b14852392da017306c9fb1f1f3998db30502','Different AVB key')
signed = work/'plato-signed-target_files.zip'
args = ['sign_target_files_apks','-o','-d',keys]
for part in ['vbmeta','vbmeta_system','vbmeta_vendor','recovery']:
    args += [f'--avb_{part}_key',keys/'avb.pem',f'--avb_{part}_algorithm','SHA256_RSA4096']
with ZipFile(source) as z:
    require(b'ro.product.system.device=plato' in z.read('SYSTEM/build.prop'), 'Wrong target')
    args += extras(z)
run(*args,source,signed)
images = work/'verified-images'
with ZipFile(signed) as z, ZipFile(reference) as old, tempfile.TemporaryDirectory(dir=work) as tmp:
    test = Path(tmp)/'test.apk'
    require(b'ro.build.tags=release-keys' in z.read('SYSTEM/build.prop'),'Unexpected build tags')
    prior = {Path(p).name:p for p in old.namelist() if p.endswith(('.apk','.apex'))}
    mismatches = []
    checked = 0
    for p in z.namelist():
        if not p.endswith(('.apk','.apex')) or p.partition('/')[0] not in ('SYSTEM','SYSTEM_EXT','PRODUCT','VENDOR','ODM'):
            continue
        test.write_bytes(z.read(p))
        new = signer(test)
        if p.endswith('.apex'):
            with ZipFile(test) as apex:
                require(apex.read('apex_pubkey') == pub.read_bytes(), p)
            require(new == digest(cert('releasekey')),p)
        prev = prior.get(Path(p).name)
        if prev:
            test.write_bytes(old.read(prev))
            if signer(test) != new:
                mismatches.append(p)
            checked += 1
    print('Compared',checked,'packages. Changed signers:',mismatches,flush=True)
    require(not mismatches,'Review package signatures before publishing images')
    for p in z.namelist():
        if p.startswith('IMAGES/') and p.endswith('.img'):
            z.extract(p,tmp)
    raw = Path(tmp)/'IMAGES'
    run('avbtool','verify_image','--image',raw/'vbmeta.img','--key',keys/'avb.pem','--follow_chain_partitions')
    stage = work/'staging'
    stage.mkdir()
    for part in ('boot','dtbo','vendor_boot','vbmeta','vbmeta_system','vbmeta_vendor'):
        shutil.copyfile(raw/(part+'.img'),stage/(part+'.img'))
    run('build_super_image',signed,stage/'super.img')
    with (stage/'SHA256SUMS').open('w') as f:
        for img in sorted(stage.glob('*.img')):
            with img.open('rb') as src:
                print(hashlib.file_digest(src,'sha256').hexdigest(),img.name,sep='  ',file=f)
    stage.rename(images)
print(images, flush=True)
