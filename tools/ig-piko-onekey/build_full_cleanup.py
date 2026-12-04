"""Generate a self-contained cleanup script with exact digests for renamed artifacts."""
from pathlib import Path
import hashlib,io,json,re,zipfile

ROOT=Path(__file__).resolve().parent
known=set()
frozen=ROOT/'IG_Threads_Update_Cleanup_v0.2_known.tsv'
if frozen.is_file():
    for line in frozen.read_text().splitlines():
        n,h=line.split();assert int(n)>0 and re.fullmatch('[0-9a-f]{64}',h)
        known.add((int(n),h))
def add(b):known.add((len(b),hashlib.sha256(b).hexdigest()))
for pattern in ('IG_Piko_*.sh','IG_Piko_*.zip','IG_Piko_*_RUN.txt','Threads_Hush_455_Install_v0.1.sh'):
    for p in ROOT.glob(pattern):add(p.read_bytes())
for name in ('vendor/morphe-manager-2.10.2.apk','vendor/patches-3.12.0-dev.7.mpp','vendor/ks.keystore',
             'threads-upgrade/patches-0.0.18.mpp','threads-upgrade/Threads_455.0.0.55.72_APKPure.xapk',
             'helper.jar','bootstrap.dex.jar'):
    p=ROOT/name
    if p.is_file():add(p.read_bytes())
for p in ROOT.glob('IG_Piko_ThreadsFix_v0.1.[23].zip'):
    with zipfile.ZipFile(p) as z:
        add(z.read('run.sh'));add(z.read('payload.zip'))
        with zipfile.ZipFile(io.BytesIO(z.read('payload.zip'))) as inner:
            for n in inner.namelist():
                if n.endswith(('.jar','.keystore')):add(inner.read(n))
r=json.loads((ROOT/'Threads_Hush_455_Build_Receipt_20261204.json').read_text())
known.add((r['output']['bytes'],r['output']['sha256']))
manifest='\n'.join(f'{n} {h}' for n,h in sorted(known))
(ROOT/'IG_Threads_Update_Cleanup_v0.2_known.tsv').write_text(manifest+'\n')
script=(ROOT/'src/IG_Threads_Update_Cleanup.sh.in').read_text().replace('@KNOWN_ARTIFACTS@',manifest)
assert '@KNOWN_ARTIFACTS@' not in script
out=ROOT/'IG_Threads_Update_Cleanup_v0.2.sh';out.write_text(script,newline='\n')
print('OUTPUT',out,'BYTES',out.stat().st_size,'KNOWN_DIGESTS',len(known),'SHA256',hashlib.sha256(out.read_bytes()).hexdigest())
