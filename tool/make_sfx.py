"""히어로 대시 효과음을 수식으로 만든다 (외부 음원 없음)."""
import math, random, struct, sys, wave, os

RATE = 22050
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
random.seed(7)

def env(i, n, attack=0.01, release=0.6):
    t = i / RATE
    a = min(1.0, t / attack) if attack > 0 else 1.0
    rel_start = n * (1 - release)
    r = 1.0 if i < rel_start else max(0.0, 1 - (i - rel_start) / (n - rel_start))
    return a * r

def square(phase):
    return 1.0 if (phase % 1.0) < 0.5 else -1.0

def tone(f0, f1, dur, wave_fn='square', vol=0.35, release=0.6):
    n = int(RATE * dur)
    s, ph = [], 0.0
    for i in range(n):
        f = f0 + (f1 - f0) * (i / n)
        ph += f / RATE
        v = square(ph) if wave_fn == 'square' else math.sin(2 * math.pi * ph)
        s.append(v * vol * env(i, n, release=release))
    return s

def noise(dur, vol=0.35, lp=0.3):
    n = int(RATE * dur)
    s, last = [], 0.0
    for i in range(n):
        last = last + lp * (random.uniform(-1, 1) - last)
        s.append(last * vol * env(i, n, attack=0.002, release=0.9))
    return s

def seq(*parts):
    r = []
    for p in parts:
        r += p
    return r

def mix(a, b):
    n = max(len(a), len(b))
    return [(a[i] if i < len(a) else 0) + (b[i] if i < len(b) else 0) for i in range(n)]

def save(name, samples):
    with wave.open(os.path.join(out, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x)) * 30000)) for x in samples))

save('tap', tone(880, 990, 0.05, 'sine', 0.4))
save('jump', tone(300, 720, 0.14, 'square', 0.22))
save('dash', mix(noise(0.18, 0.4, 0.5), tone(900, 300, 0.16, 'square', 0.12)))
save('coin', seq(tone(988, 988, 0.05, 'square', 0.2, 0.1), tone(1319, 1319, 0.12, 'square', 0.2)))
save('kill', mix(noise(0.12, 0.45, 0.7), tone(600, 200, 0.12, 'square', 0.2)))
save('hurt', seq(tone(220, 140, 0.12, 'square', 0.3, 0.2), tone(160, 90, 0.16, 'square', 0.3)))
save('clear', seq(*[tone(f, f, d, 'square', 0.2, 0.3) for f, d in [(523, .1), (659, .1), (784, .1), (1047, .3)]]))
save('gameover', seq(*[tone(f, f * 0.97, d, 'square', 0.22, 0.3) for f, d in [(392, .15), (330, .15), (262, .35)]]))
