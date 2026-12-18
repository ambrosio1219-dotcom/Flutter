"""고른 곡들을 잘라서 assets/songs 에 넣고 채보와 곡 목록(songs.json)을 만든다."""
import json, os, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(__file__))
from make_charts import cut, make

SONGS = json.load(open(os.path.join(os.path.dirname(__file__), 'songs_src.json')))
OUT = sys.argv[1]
LEN = 140.0
os.makedirs(OUT, exist_ok=True)
catalog = []
for s in SONGS:
    tmp = tempfile.mkdtemp()
    full = os.path.join(tmp, 'full.ogg')
    dur = float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', s['src']],
                               capture_output=True, text=True).stdout)
    cut(s['src'], full, 0, dur)
    first = min(t for t, _ in make(full, tmp, s['id'])['charts']['hard']) / 1000
    start = max(0.0, first - 3.0) if first > 8 else 0.0
    length = min(LEN, dur - start)
    ogg = os.path.join(OUT, s['id'] + '.ogg')
    cut(s['src'], ogg, start, length)
    info = make(ogg, OUT, s['id'])
    json.dump(info['charts'], open(os.path.join(OUT, s['id'] + '.json'), 'w'), separators=(',', ':'))
    d = info['durationMs'] / 1000
    print(s['id'], 'start', round(start, 1), 'bpm', info['bpm'], 'grid', info['gridScore'],
          ' '.join(f"{k}={len(v)}({len(v)/d:.1f}/s)" for k, v in info['charts'].items()), flush=True)
    catalog.append({k: s[k] for k in ('id', 'title', 'artist', 'album', 'license', 'licenseUrl', 'source', 'mood')} | {
        'bpm': info['bpm'], 'durationMs': info['durationMs'], 'trimStartSec': round(start, 2),
        'notes': {k: len(v) for k, v in info['charts'].items()}})
json.dump(catalog, open(os.path.join(OUT, 'songs.json'), 'w'), ensure_ascii=False, indent=1)
