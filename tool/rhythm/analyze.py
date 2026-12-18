"""곡 분석: 템포·박자 위치·악기별(킥/스네어/하이햇) 타격 강도를 구한다."""
import json, subprocess, sys
import numpy as np

SR = 22050
HOP = 256
WIN = 1024

def load(path, sr=SR):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(sr), '-f', 'f32le', '-'],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).copy()

def stft_mag(x):
    w = np.hanning(WIN).astype(np.float32)
    n = 1 + (len(x) - WIN) // HOP
    idx = np.arange(WIN)[None, :] + HOP * np.arange(n)[:, None]
    frames = x[idx] * w
    return np.abs(np.fft.rfft(frames, axis=1))

def band_flux(S, lo, hi):
    f = np.fft.rfftfreq(WIN, 1 / SR)
    m = (f >= lo) & (f < hi)
    L = np.log1p(100 * S[:, m])
    d = np.diff(L, axis=0, prepend=L[:1])
    d[d < 0] = 0
    v = d.sum(axis=1)
    # 이동 평균을 빼서 지속음 성분 제거
    k = 31
    bg = np.convolve(v, np.ones(k) / k, mode='same')
    v = np.maximum(v - bg, 0)
    return v / (np.percentile(v, 99) + 1e-9)

def frame_time(i):
    return (i * HOP + WIN / 2) / SR

def analyze(path):
    x = load(path)
    S = stft_mag(x)
    bands = {
        'kick': band_flux(S, 35, 120),
        'snare': band_flux(S, 1800, 6000),
        'hat': band_flux(S, 8000, 11000),
    }
    total = bands['kick'] + bands['snare'] + bands['hat']
    fps = SR / HOP
    # 템포 후보: 자기상관
    ac = np.correlate(total - total.mean(), total - total.mean(), mode='full')[len(total) - 1:]
    best = None
    for bpm in np.arange(70, 181, 0.5):
        lag = 60 / bpm * fps
        s = 0
        for mult in (1, 2, 4):
            l = lag * mult
            i = int(round(l))
            if i < len(ac):
                s += ac[i] * (1.0 if mult == 1 else 0.5)
        if best is None or s > best[0]:
            best = (s, bpm)
    bpm0 = best[1]
    # 세밀 템포·위상 탐색: 16분음표 격자에서 타격 강도 합이 최대가 되는 값
    dur = len(x) / SR
    def grid_score(bpm, off):
        step = 60 / bpm / 4
        t = np.arange(off, dur - 0.05, step)
        fi = np.clip(np.round((t * SR - WIN / 2) / HOP).astype(int), 0, len(total) - 1)
        on = total[fi]
        offg = total[np.clip(fi + int(round(step * fps / 2)), 0, len(total) - 1)]
        return on.mean() - offg.mean()
    cand = []
    for b in np.unique(np.concatenate([np.arange(bpm0 - 2, bpm0 + 2.01, 0.05), np.arange(bpm0 / 2 - 1, bpm0 / 2 + 1.01, 0.05), np.arange(bpm0 * 2 - 2, bpm0 * 2 + 2.01, 0.05)])):
        if b < 60 or b > 200:
            continue
        step = 60 / b / 4
        for off in np.arange(0, step, 0.004):
            cand.append((grid_score(b, off), b, off))
    cand.sort(reverse=True)
    sc, bpm, off = cand[0]
    return x, bands, bpm, off, sc, dur

if __name__ == '__main__':
    for p in sys.argv[1:]:
        x, bands, bpm, off, sc, dur = analyze(p)
        print(f'{p}\tbpm={bpm:.2f}\toff={off:.3f}\tgrid={sc:.3f}\tdur={dur:.0f}', flush=True)
