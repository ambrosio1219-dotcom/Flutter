"""곡 하나를 잘라 ogg로 만들고, 드럼 채보(쉬움/보통/어려움)를 만든다.

쓰는 법: python3 make_charts.py <원본.mp3> <곡id> <시작초> <길이초> <출력폴더>
"""
import json, subprocess, sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from analyze import analyze, frame_time, HOP, WIN, SR

HH, SN, BD, HT, LT, CY = range(6)

def cut(src, dst, start, length):
    fade = 3.0
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(start), '-t', str(length), '-i', src,
                    '-af', f'afade=t=in:st=0:d=0.05,afade=t=out:st={max(0, length - fade)}:d={fade}',
                    '-ac', '2', '-ar', '44100', '-c:a', 'libvorbis', '-q:a', '4', dst], check=True)

def slot_strength(band, times, win=2):
    fi = np.round((times * SR - WIN / 2) / HOP).astype(int)
    out = np.zeros(len(times))
    for j, f in enumerate(fi):
        lo, hi = max(0, f - win), min(len(band), f + win + 1)
        out[j] = band[lo:hi].max() if hi > lo else 0
    return out

def make(path, out_dir, song_id):
    x, bands, bpm, off, sc, dur = analyze(path)
    # 분석 템포가 실제의 절반으로 잡힌 곡은 두 배로 본다 (격자 위상은 그대로 맞는다).
    while bpm < 90:
        bpm *= 2
    bpm_disp = bpm
    step = 60 / bpm / 4  # 16분음표 격자
    times = np.arange(off, dur - 0.1, step)
    s = {k: slot_strength(v, times) for k, v in bands.items()}
    tot = s['kick'] + s['snare'] + s['hat']
    # 박 위치(4칸 중 어느 칸이 박인가)
    beat_ph = int(np.argmax([tot[p::4].sum() for p in range(4)]))
    # 마디 첫 박: 킥이 1·3박, 스네어가 2·4박
    best_q, best_v = 0, -1e9
    for q in range(4):
        b = beat_ph + 4 * q
        v = s['kick'][b::16].sum() + s['kick'][b + 8::16].sum() + s['snare'][b + 4::16].sum() + s['snare'][b + 12::16].sum() \
            - s['snare'][b::16].sum() - s['kick'][b + 4::16].sum()
        if v > best_v:
            best_q, best_v = q, v
    bar0 = beat_ph + 4 * best_q
    while bar0 - 16 >= 0:
        bar0 -= 16

    # 분석 bpm이 실제의 절반이면 분석 격자의 한 칸이 실제 8분음표다.
    # 표시와 밀도 계산은 bpm_disp 기준으로 한다.
    def thr(v, base):
        nz = v[v > 0.05]
        med = np.median(nz) if len(nz) else 0.2
        return max(base, med * 1.6)

    hits = {
        BD: s['kick'] > thr(s['kick'], 0.28),
        SN: s['snare'] > thr(s['snare'], 0.30),
        HH: s['hat'] > thr(s['hat'], 0.25),
    }
    # 같은 칸에서 하나만 유난히 크면 나머지는 번짐으로 본다.
    for j in range(len(times)):
        if hits[BD][j] and hits[SN][j]:
            if s['kick'][j] < 0.7 * s['snare'][j]:
                hits[BD][j] = False
            elif s['snare'][j] < 0.7 * s['kick'][j]:
                hits[SN][j] = False
        # 하이햇 칸에 스네어가 크게 겹치면 하이햇은 번짐으로 본다.
        if hits[HH][j] and hits[SN][j] and s['hat'][j] < 0.8 * s['snare'][j]:
            hits[HH][j] = False
    # 드럼이 있는 마디만 쓴다.
    n_bars = (len(times) - bar0) // 16
    bar_on = []
    for b in range(n_bars):
        a = bar0 + b * 16
        cnt = sum(hits[k][a:a + 16].sum() for k in (BD, SN, HH))
        bar_on.append(cnt >= 3)
    # 앞뒤 외톨이 마디 정리
    bar_on = [bar_on[i] and (i == 0 or bar_on[i - 1] or (i + 1 < n_bars and bar_on[i + 1])) for i in range(n_bars)]

    # 하이햇이 잘 안 잡힌 마디는 8분 하이햇을 보탠다 (보통: 엇박, 어려움: 8분 전부).
    hat_sparse = [hits[HH][bar0 + b * 16: bar0 + b * 16 + 16].sum() < 3 for b in range(n_bars)]
    eighth = 2 if bpm_disp == bpm else 1

    def bar_of(j):
        return (j - bar0) // 16 if j >= bar0 else -1

    def strong_section_start(b):
        return bar_on[b] and (b == 0 or not bar_on[b - 1] or b % 8 == 0)

    charts = {}
    for diff in ('easy', 'normal', 'hard'):
        grid = {'easy': 4, 'normal': 2, 'hard': 1}[diff]
        if bpm_disp != bpm:  # 분석 칸이 8분이면 한 단계 촘촘한 칸을 쓴다
            grid = max(1, grid // 2) if diff != 'easy' else 2
        notes = []
        for j in range(bar0, len(times)):
            b = bar_of(j)
            if b < 0 or b >= n_bars or not bar_on[b]:
                continue
            pos = (j - bar0) % 16
            if pos % grid:
                continue
            t = times[j]
            here = []
            if pos == 0 and strong_section_start(b) and (hits[BD][j] or hits[SN][j] or s['kick'][j] > 0.2):
                here = [CY] + ([BD] if diff != 'easy' else [])
            else:
                fill_len = {'easy': 0, 'normal': 4, 'hard': 4}[diff]
                in_fill = fill_len and (b % (8 if diff == 'normal' else 4) == (7 if diff == 'normal' else 3)) and pos >= 16 - fill_len
                if in_fill and (hits[SN][j] or hits[HH][j] or hits[BD][j]):
                    here = [HT if pos < 16 - fill_len / 2 else LT]
                    if hits[BD][j] and diff == 'hard':
                        here.append(BD)
                else:
                    if hits[BD][j]:
                        here.append(BD)
                    if hits[SN][j]:
                        here.append(SN)
                    if diff != 'easy' and hits[HH][j] and SN not in here:
                        here.append(HH)
                    if diff != 'easy' and hat_sparse[b] and HH not in here and SN not in here and len(here) < 2:
                        if (diff == 'normal' and bpm_disp < 120 and pos % (2 * eighth) == eighth) or (diff == 'hard' and pos % eighth == 0):
                            here.append(HH)
                    if diff == 'easy':
                        if len(here) > 1:
                            here = [SN] if SN in here else here[:1]
                        if not here and pos % 8 == 0 and s['kick'][j] > 0.15:
                            here = [BD]
                    here = here[:2]
            for lane in here:
                notes.append([int(round(t * 1000)), lane])
        charts[diff] = notes
    return {
        'bpm': round(float(bpm_disp), 2),
        'gridScore': round(float(sc), 3),
        'firstBeatMs': int(round(times[bar0] * 1000)),
        'durationMs': int(dur * 1000),
        'charts': charts,
    }

if __name__ == '__main__':
    src, sid, start, length, out_dir = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), sys.argv[5]
    os.makedirs(out_dir, exist_ok=True)
    ogg = os.path.join(out_dir, f'{sid}.ogg')
    cut(src, ogg, start, length)
    info = make(ogg, out_dir, sid)
    json.dump(info, open(os.path.join(out_dir, f'{sid}.chart.json'), 'w'), separators=(',', ':'))
    d = info['durationMs'] / 1000
    print(sid, 'bpm', info['bpm'], 'grid', info['gridScore'], 'sec', round(d), ' '.join(f"{k}={len(v)}({len(v)/d:.1f}/s)" for k, v in info['charts'].items()))
