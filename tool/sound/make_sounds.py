"""게임 효과음과 빗소리를 직접 합성한다 (외부 녹음 없음)."""
import numpy as np, subprocess, sys, os, wave
SR = 22050
OUT = sys.argv[1]
rng = np.random.default_rng(3)

def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y

def save(name, x, ogg=True):
    x = x / max(1e-6, np.max(np.abs(x))) * 0.85
    pcm = (x * 32767).astype(np.int16)
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    if ogg:
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', path, '-c:a', 'libvorbis', '-q:a', '4', path[:-4] + '.ogg'], check=True)
        os.remove(path)

def env(n, a=0.005, d=0.2):
    t = np.arange(n) / SR
    return np.minimum(1, t / a) * np.exp(-t / d)

def tone(f, dur, d=0.3, harm=(1, 0.3, 0.1)):
    n = int(SR * dur); t = np.arange(n) / SR
    s = sum(h * np.sin(2 * np.pi * f * (k + 1) * t) for k, h in enumerate(harm))
    return s * env(n, 0.004, d)

# 빗소리 12초, 이음매 없이
n = SR * 14
noise = rng.standard_normal(n)
rain = lowpass(noise, 0.35) - lowpass(noise, 0.02)
rain *= 0.35
for _ in range(900):
    p = rng.integers(0, n - 800); L = rng.integers(200, 700)
    drop = rng.standard_normal(L) * np.exp(-np.arange(L) / (L / 6)) * rng.uniform(0.2, 1.0)
    rain[p:p + L] += lowpass(drop, rng.uniform(0.2, 0.6)) * 0.6
fade = SR * 2
loop = rain[:n - fade].copy()
w = np.linspace(0, 1, fade)
loop[:fade] = rain[:fade] * w + rain[n - fade:] * (1 - w)
save('rain', loop)

save('tap', tone(880, 0.12, 0.03, (1, 0.2)) + tone(1320, 0.12, 0.02, (0.4,)))
save('ok', np.concatenate([tone(784, 0.12, 0.12), tone(1046, 0.5, 0.3)]))
save('wrong', tone(220, 0.35, 0.15, (1, 0.5, 0.2)) * 0.8)
page = rng.standard_normal(int(SR * 0.3)); page = (lowpass(page, 0.5) - lowpass(page, 0.05)) * np.hanning(len(page))
save('page', page)
coin = np.concatenate([tone(1318, 0.08, 0.06), tone(1760, 0.4, 0.2)])
save('coin', coin)
# 커피 따르는 소리
pn = int(SR * 2.2); pour = lowpass(rng.standard_normal(pn), 0.12) * (0.6 + 0.4 * np.sin(np.arange(pn) / SR * 2 * np.pi * 7))
pour *= np.minimum(1, np.arange(pn) / (SR * 0.2)) * np.minimum(1, (pn - np.arange(pn)) / (SR * 0.5))
save('coffee', pour)
# 고양이 골골
qn = int(SR * 1.8); t = np.arange(qn) / SR
purr = lowpass(rng.standard_normal(qn), 0.05) * (0.5 + 0.5 * np.sin(2 * np.pi * 25 * t)) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.9 * t))
purr *= np.minimum(1, t / 0.2) * np.minimum(1, (1.8 - t) / 0.4)
save('purr', purr)
# 기타 (카플러스-스트롱)
def pluck(f, dur):
    N = int(SR / f); buf = rng.uniform(-1, 1, N); out = np.zeros(int(SR * dur))
    for i in range(len(out)):
        out[i] = buf[i % N]
        buf[i % N] = 0.497 * (buf[i % N] + buf[(i + 1) % N])
    return out
chords = [[130.8, 196.0, 246.9, 329.6, 392.0], [110.0, 164.8, 261.6, 329.6, 392.0], [87.3, 174.6, 220.0, 261.6, 329.6], [98.0, 146.8, 246.9, 293.7, 392.0]]
gt = np.zeros(int(SR * 9))
pos = 0
for ch in chords:
    for k, f in enumerate(ch + ch[-2:0:-1]):
        s = pluck(f, 2.0) * 0.5
        p = pos + int(k * SR * 0.26)
        gt[p:p + len(s)] += s[:len(gt) - p]
    pos += int(SR * 2.1)
save('guitar', gt)
# 문 열림
dn = int(SR * 0.6); door = lowpass(rng.standard_normal(dn), 0.08) * env(dn, 0.01, 0.15) + tone(180, 0.6, 0.12) * 0.4
save('door', door)
# 하품/잠
zn = int(SR * 1.2); t = np.arange(zn) / SR
zz = np.sin(2 * np.pi * (300 - 120 * t) * t) * np.hanning(zn) * 0.6
save('sleep', zz)
print('ok')
