"""Download landmark photo candidates from Wikimedia Commons.

Keeps only licences that allow commercial use and editing (CC0, public domain, CC BY, CC BY-SA).
Wikimedia asks automated clients for a contact: set WIKIMEDIA_CONTACT to one you choose.
Requests run one at a time and wait whenever the server says to. Safe to run again: it resumes.
usage: WIKIMEDIA_CONTACT=... python3 scripts/commons.py [outdir]
"""
import json, os, re, sys, time, urllib.error, urllib.parse, urllib.request
contact = os.environ.get('WIKIMEDIA_CONTACT', '').strip()
if not contact: sys.exit('Set WIKIMEDIA_CONTACT first.')
out = sys.argv[1] if len(sys.argv) > 1 else 'photos'
UA = {'User-Agent': f'DocumentaryPhotoSelection/1.0 ({contact}) python-urllib'}
os.makedirs(out, exist_ok=True)
SETS = {  # key: (searches, how many to keep)
 'petronas': (['"Petronas Towers"', '"Petronas Towers" night', '"Petronas Twin Towers" hastemplate:"Quality image"'], 20),
 'merdeka': (['"Merdeka 118"', '"Merdeka 118" hastemplate:"Quality image"'], 18),
 'langkawi': (['"Langkawi Sky Bridge"', 'Langkawi SkyBridge Machinchang'], 14),
 'mosque': (['"Sultan Salahuddin Abdul Aziz" mosque', 'Shah Alam "Blue Mosque"'], 14),
 'kltower': (['"Kuala Lumpur Tower"', '"KL Tower" Bukit Nanas', 'Menara Kuala Lumpur jelutong'], 14),
 'palace': (['Istana Seri Menanti', '"Istana Lama" Seri Menanti', 'Sri Menanti palace'], 14),
 'penang1': (['"Penang Bridge" -second', 'Jambatan "Pulau Pinang"'], 14),
 'penang2': (['"Sultan Abdul Halim Muadzam Shah Bridge"', '"Second Penang Bridge"', '"Penang Second Bridge"'], 12),
 'smart': (['"SMART Tunnel"', '"Stormwater Management and Road Tunnel"', 'Terowong SMART Kuala Lumpur'], 14),
 'bakun': (['"Bakun Dam"', 'Bakun hydroelectric Sarawak', 'Bakun lake Sarawak'], 12),
 'skyline': (['"Kuala Lumpur" skyline', '"Kuala Lumpur" skyline hastemplate:"Quality image"'], 14),
 'stadium': (['"Stadium Merdeka"', '"Merdeka Stadium" Kuala Lumpur'], 6),
}
def get(u, tries=12):
    for _ in range(tries):
        time.sleep(1)
        try: return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=60).read()
        except urllib.error.HTTPError as e:
            if e.code not in (429, 503): raise
            w = int(e.headers.get('retry-after') or 15) + 2
            print('  server asked to wait', w, 's:', re.sub(r'<[^>]+>|\s+', ' ', e.read().decode(errors='ignore'))[-160:].strip(), flush=True); time.sleep(w)
        except (urllib.error.URLError, TimeoutError) as e: print('  retry', e, flush=True); time.sleep(5)
    raise RuntimeError('gave up')
strip = lambda s: re.sub(r'\s+', ' ', re.sub('<[^>]+>', '', s)).strip()
catf = out + '/catalogue.json'; cat = json.load(open(catf)) if os.path.exists(catf) else {}
for k, (qs, keep) in SETS.items():
    if k in cat: continue
    found = {}
    for q in qs:
        p = dict(action='query', format='json', generator='search', gsrnamespace=6, gsrlimit=50, gsrsearch=q + ' filetype:bitmap filew:>2400',
                 prop='imageinfo', iiprop='url|size|extmetadata', iiextmetadatafilter='LicenseShortName|LicenseUrl|Artist|Assessments|Restrictions')
        c = {}
        for _ in range(8):
            try: d = json.loads(get('https://commons.wikimedia.org/w/api.php?' + urllib.parse.urlencode({**p, **c})))
            except Exception as e: print(k, q, e, flush=True); break
            for i, v in d.get('query', {}).get('pages', {}).items(): found.setdefault(i, {}).update(v)
            if 'error' in d: print(k, d['error'].get('info'), flush=True)
            if 'continue' not in d or 'gsroffset' in d['continue']: break
            c = d['continue']
    r = []
    for pg in found.values():
        if 'imageinfo' not in pg: continue
        ii = pg['imageinfo'][0]; m = {a: strip(str(b.get('value', ''))) for a, b in ii.get('extmetadata', {}).items()}
        lic = m.get('LicenseShortName', ''); ar = ii['width'] / ii['height']
        if not re.match(r'(CC BY|CC0|Public domain)', lic, re.I) or re.search(r'\bN[CD]\b', lic) or not .65 < ar < 3.5: continue
        r.append(dict(title=pg['title'], w=ii['width'], h=ii['height'], lic=lic, licurl=m.get('LicenseUrl', ''), by=m.get('Artist', '')[:90], q=m.get('Assessments', ''), url=ii['url'], page=ii['descriptionurl'], idx=pg.get('index', 99)))
    r.sort(key=lambda x: (-bool(x['q']), x['w'] / x['h'] < 1.2, x['idx'])); cat[k] = r[:60]
    json.dump(cat, open(catf, 'w'), indent=1); print(k, len(found), 'found,', len(r), 'usable', flush=True)
for k, (_, keep) in SETS.items():
    for i, x in enumerate(cat.get(k, [])[:keep]):
        f = f'{out}/{k}_{i:02d}.jpg'
        if os.path.exists(f): continue
        size = 3840 if x['w'] > 3840 else 1920          # Wikimedia's standard sizes
        u = x['url'].split('?')[0].replace('/commons/', '/commons/thumb/') + f"/{size}px-" + x['url'].split('?')[0].rsplit('/', 1)[1]
        try: b = get(u); open(f, 'wb').write(b); print(f, len(b) // 1024, 'KB', flush=True)
        except Exception as e: print(f, 'FAILED', e, flush=True)
print('DONE', flush=True)
