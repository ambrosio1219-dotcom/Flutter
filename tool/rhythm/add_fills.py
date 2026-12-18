"""채보에 탐 필인 넣기.

분석만으로는 탐 소리가 잘 안 잡혀 탐 패드 2개가 거의 놀았다.
드럼 연주에서 흔히 하듯 심벌(새 구간 시작) 바로 앞 박자의 스네어·하이햇 노트를
하이탐 → 로우탐으로 바꿔 필인을 만든다. 시각은 그대로라 곡의 박자와 맞는다.

필인 자리: 심벌이 있는 곳 + 첫 심벌(없으면 첫 노트)부터 4마디(어려움·보통)나 8마디(쉬움)마다.
보통·어려움은 필인이 끝나는 자리에 킥이 있으면 심벌을 하나 더해 마무리한다.

  쉬움: 필인 앞 1박 안의 마지막 노트 하나만 로우탐으로
  보통: 필인 앞 1박 안 (앞 절반 하이탐, 뒤 절반 로우탐)
  어려움: 필인 앞 2박 안 (같은 방식)

사용: python3 tool/rhythm/add_fills.py assets/songs
songs.json의 노트 수도 고친다. 이미 넣은 채보에 다시 돌려도 결과는 같다.
"""
import json
import sys
from pathlib import Path

HH, SN, BD, HT, LT, CY = range(6)
WINDOW_BEATS = {"easy": 1, "normal": 1, "hard": 2}


PHRASE_BARS = {"easy": 8, "normal": 4, "hard": 4}


def fill_points(notes, beat_ms, diff):
    """필인이 끝나는(새 구간이 시작하는) 시각들."""
    crashes = sorted({t for t, l in notes if l == CY})
    if not notes:
        return []
    anchor = crashes[0] if crashes else notes[0][0]
    phrase = PHRASE_BARS[diff] * 4 * beat_ms
    last = notes[-1][0]
    pts = set(crashes[1:])
    k = 1
    while anchor + k * phrase <= last:
        t = anchor + k * phrase
        # 격자에 맞는 실제 노트 시각에 붙인다 (반올림 오차).
        near = min((n[0] for n in notes), key=lambda x: abs(x - t))
        if abs(near - t) < beat_ms / 4:
            pts.add(near)
        k += 1
    return sorted(pts)


def add_fills(notes, beat_ms, diff):
    notes = sorted(notes)
    win = WINDOW_BEATS[diff] * beat_ms
    out = list(notes)
    for c in fill_points(notes, beat_ms, diff):
        at_c = [l for t, l in out if t == c]
        if diff != "easy" and CY not in at_c and BD in at_c and len(at_c) < 2:
            out.append([c, CY])
        lo = c - win - 1
        times = sorted({t for t, l in out if lo < t < c and l in (HH, SN, HT, LT)})
        if not times:
            continue
        if diff == "easy":
            times = times[-1:]
        keep = [n for n in out if not (n[0] in times and n[1] in (HH, SN, HT, LT))]
        mid = c - win / 2
        for t in times:
            keep.append([t, HT if (t < mid and diff != "easy") else LT])
        out = sorted(keep)
    return out


def main(folder):
    folder = Path(folder)
    catalog = json.loads((folder / "songs.json").read_text())
    for s in catalog:
        p = folder / f"{s['id']}.json"
        chart = json.loads(p.read_text())
        beat = 60000.0 / s["bpm"]
        for d in ("easy", "normal", "hard"):
            chart[d] = add_fills(chart[d], beat, d)
            s["notes"][d] = len(chart[d])
        p.write_text(json.dumps(chart, separators=(",", ":")))
        print(s["id"], {d: len(chart[d]) for d in ("easy", "normal", "hard")},
              "toms", {d: sum(1 for _, l in chart[d] if l in (HT, LT)) for d in ("easy", "normal", "hard")})
    (folder / "songs.json").write_text(json.dumps(catalog, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/songs")
