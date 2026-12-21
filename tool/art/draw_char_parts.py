"""주인공을 부위별 층으로 나눠 그린다 (각진 픽셀 스타일).
게임이 고른 색으로 열쇠 색을 바꿔 칠하고 층을 겹친 뒤 외곽선을 두른다.
python3 tool/art/draw_char_parts.py assets/art/char_parts.png assets/art/char_parts.json [미리보기.png]
"""
import json, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pix import Canvas
from PIL import Image

# 열쇠 색 (게임에서 바꿔 칠한다)
S0, S1, S2 = '#ff00a0', '#ff00b0', '#ff00c0'          # 피부 밝음/기본/그늘
H0, H1, H2 = '#00ffa0', '#00ffb0', '#00ffc0'          # 머리
T0, T1, T2, T3 = '#a0ff00', '#b0ff00', '#c0ff00', '#d0ff00'  # 상의
B0, B1, B2 = '#00a0ff', '#00b0ff', '#00c0ff'          # 하의
F0, F1 = '#ffa000', '#ffb000'                         # 신발
INK = '#2a2233'
WHITE = '#f4f0e6'
BLUSH = '#f2a3a0'
MOUTH = '#b8665c'

CW, CH = 34, 64   # 칸 크기
FRAMES = [  # 이름, 보기, 칸 안 그림 크기
    ('idle0', 'front', 30, 62), ('idle1', 'front', 30, 62), ('blink', 'front', 30, 62),
    ('walk0', 'side', 30, 62), ('walk1', 'side', 30, 62), ('walk2', 'side', 30, 62), ('walk3', 'side', 30, 62),
    ('back0', 'back', 30, 62), ('back1', 'back', 30, 62),
    ('type0', 'type', 30, 62), ('type1', 'type', 30, 62),
    ('guitar0', 'guitar', 32, 62), ('guitar1', 'guitar', 32, 62),
    ('sleep', 'sleep', 30, 22),
]

HAIRS = ['short', 'spiky', 'bowl', 'bob', 'long', 'pony', 'buzz']
FACES = ['round', 'lash', 'sharp', 'smile', 'glasses']
TOPS = ['hoodie', 'tshirt', 'shirt', 'cardigan']
BOTTOMS = ['pants', 'shorts', 'skirt']
SHOES = ['sneakers', 'boots', 'sandals']


class F:
    """한 프레임의 자세 정보."""
    def __init__(self, name, view):
        self.name, self.view = name, view
        self.b = 1 if name in ('idle1', 'back1') else 0          # 숨쉬기 (윗몸 1px 아래로)
        self.k = int(name[-1]) if name[-1].isdigit() else 0
        self.phase = self.k if view == 'side' else 0
        self.blink = name == 'blink' or (view == 'guitar' and self.k == 1)
        # 그릴 때 더하는 위치 (칸 안 1px 여백 + 자세별 내림)
        self.ox = 1
        self.oy = 1 + (8 if view == 'type' else (10 if view == 'guitar' else 0))
        self.hb = 1 if (view == 'type' and self.k == 1) else 0   # 타자 칠 때 머리 끄덕임


class P:
    """프레임 좌표로 그리는 붓."""
    def __init__(self, cv, f, dy=0):
        self.cv, self.f, self.dy = cv, f, dy

    def r(self, x0, y0, x1, y1, col):
        o = self.f
        self.cv.rect(o.ox + x0, o.oy + y0 + self.dy, o.ox + x1, o.oy + y1 + self.dy, col)

    def p(self, x, y, col):
        self.r(x, y, x + 1, y + 1, col)

    def at(self, dy):
        return P(self.cv, self.f, self.dy + dy)


def upper(cv, f):
    """윗몸 (숨쉬기 반영)."""
    return P(cv, f, f.b)


def head(cv, f):
    return P(cv, f, f.b + f.hb)


def legs(cv, f):
    return P(cv, f, 0)


SIDE_LEG = [(-4, 4), (0, 0), (4, -4), (0, 0)]   # (앞다리, 뒷다리) x 옮김
SIDE_ARM = [(3, -3), (0, 0), (-3, 3), (0, 0)]


def box(pp, x0, y0, x1, y1, col, cut=1):
    """모서리를 1px 깎은 각진 상자."""
    pp.r(x0 + cut, y0, x1 - cut, y1, col)
    pp.r(x0, y0 + cut, x1, y1 - cut, col)


# ───────────────── 피부 ─────────────────

def skin(cv, f):
    v = f.view
    if v == 'sleep':
        q = P(cv, f, -1)
        box(q, 6, 7, 23, 21, S1); q.r(20, 8, 23, 20, S2)
        return
    h = head(cv, f); u = upper(cv, f); l = legs(cv, f)
    if v in ('front', 'guitar'):
        box(h, 6, 3, 22, 20, S1); h.r(20, 5, 22, 19, S2); h.r(7, 4, 9, 6, S0)
        h.r(5, 11, 6, 14, S1); h.r(22, 11, 23, 14, S2)          # 귀
        h.r(11, 20, 17, 22, S2)                                 # 목
        u.r(7, 22, 21, 44, S2)
        u.r(3, 23, 7, 42, S1); u.r(21, 23, 25, 42, S2)          # 팔
        if v == 'front':
            u.r(3, 42, 7, 45, S1); u.r(21, 42, 25, 45, S2)      # 손
            l.r(8, 44, 13, 56, S1); l.r(15, 44, 20, 56, S2)     # 다리
    elif v == 'side':
        box(h, 9, 3, 25, 20, S1); h.r(9, 4, 12, 19, S2); h.r(25, 13, 26, 15, S1)   # 코
        h.r(13, 11, 16, 15, S2)                                  # 귀
        h.r(14, 20, 19, 22, S2)
        u.r(10, 22, 20, 44, S2)
        fl, bl = SIDE_LEG[f.phase]; fa, ba = SIDE_ARM[f.phase]
        l.r(12 + bl, 44, 17 + bl, 56, S2)
        u.r(12 + ba, 23, 17 + ba, 42, S2); u.r(13 + ba, 42, 16 + ba, 45, S2)
        l.r(12 + fl, 44, 17 + fl, 56, S1)
    elif v in ('back', 'type'):
        box(h, 6, 3, 22, 20, S2); h.r(5, 11, 6, 14, S2); h.r(22, 11, 23, 14, S2)
        h.r(11, 20, 17, 22, S2)
        u.r(7, 22, 21, 44, S2)
        u.r(2, 23, 7, 42, S1); u.r(21, 23, 26, 42, S2)
        u.r(3, 41, 7, 44, S2); u.r(21, 41, 25, 44, S2)
        if v == 'back':
            l.r(8, 44, 13, 56, S2); l.r(15, 44, 20, 56, S2)


def skin2(cv, f):
    """윗옷보다 앞에 오는 피부 (옆모습 앞팔, 기타 잡은 손)."""
    v = f.view
    u = upper(cv, f)
    if v == 'side':
        fa, _ = SIDE_ARM[f.phase]
        u.r(12 + fa, 23, 17 + fa, 42, S1); u.r(12 + fa, 24, 13 + fa, 41, S0)
        u.r(13 + fa, 42, 17 + fa, 45, S1)
    elif v == 'guitar':
        hx = 9 + f.k
        u.r(hx, 36 + f.k, hx + 4, 39 + f.k, S1)
        u.r(20, 30, 24, 33, S1)


def prop(cv, f):
    """기타 (각지게)."""
    if f.view != 'guitar':
        return
    u = upper(cv, f)
    for (x0, y0, x1, y1, c) in [(1, 34, 13, 47, '#c9772f'), (8, 31, 18, 42, '#c9772f')]:
        box(u, x0, y0, x1, y1, c, 2)
    box(u, 3, 36, 11, 45, '#e09a4a', 1); box(u, 9, 33, 16, 40, '#e09a4a', 1)
    u.r(8, 36, 12, 40, '#2a1a14')
    for k in range(13):
        u.r(15 + k, 36 - (k * 8) // 12, 16 + k, 38 - (k * 8) // 12, '#5a3a2c')
    u.r(25, 26, 29, 30, '#3e2a22')


# ───────────────── 얼굴 ─────────────────

def face(cv, f, style):
    v = f.view
    if v in ('back', 'type'):
        return
    if v == 'sleep':
        q = P(cv, f, -1)
        q.r(9, 14, 12, 15, INK); q.r(16, 14, 19, 15, INK)
        q.r(8, 16, 10, 17, BLUSH); q.r(18, 16, 20, 17, BLUSH)
        if style == 'glasses':
            q.r(8, 12, 13, 13, INK); q.r(15, 12, 20, 13, INK)
        return
    h = head(cv, f)
    if v == 'side':
        if f.blink:
            h.r(20, 13, 23, 14, INK)
        elif style == 'smile':
            h.p(20, 12, INK); h.p(21, 11, INK); h.p(22, 12, INK)
        elif style == 'sharp':
            h.r(20, 12, 23, 14, INK); h.p(21, 12, WHITE); h.r(19, 10, 23, 11, '#3b2f45')
        else:
            h.r(21, 11, 23, 14, INK); h.p(21, 11, WHITE)
            if style == 'lash':
                h.p(23, 10, INK); h.p(23, 11, INK)
        if style == 'glasses':
            h.r(19, 10, 25, 11, INK); h.r(19, 14, 25, 15, INK); h.r(19, 10, 20, 15, INK); h.r(24, 10, 25, 15, INK)
            h.r(14, 11, 19, 12, INK)
        h.r(21, 16, 23, 17, BLUSH)
        h.r(23, 17, 25, 18, MOUTH)
        return
    # 앞모습 (정면, 기타)
    if f.blink:
        h.r(9, 13, 12, 14, INK); h.r(16, 13, 19, 14, INK)
    elif style == 'smile':
        for (x, y) in ((9, 13), (10, 12), (11, 13), (16, 13), (17, 12), (18, 13)):
            h.p(x, y, INK)
    elif style == 'sharp':
        h.r(9, 12, 12, 14, INK); h.r(16, 12, 19, 14, INK); h.p(10, 12, WHITE); h.p(17, 12, WHITE)
        h.r(8, 10, 12, 11, '#3b2f45'); h.r(16, 10, 20, 11, '#3b2f45')
    else:
        h.r(9, 11, 11, 14, INK); h.r(17, 11, 19, 14, INK); h.p(9, 11, WHITE); h.p(17, 11, WHITE)
        if style == 'lash':
            h.p(8, 10, INK); h.p(8, 11, INK); h.p(19, 10, INK); h.p(19, 11, INK)
    if style == 'glasses':
        for x0 in (7, 15):
            h.r(x0, 10, x0 + 6, 11, INK); h.r(x0, 15, x0 + 6, 16, INK)
            h.r(x0, 10, x0 + 1, 16, INK); h.r(x0 + 5, 10, x0 + 6, 16, INK)
        h.r(13, 12, 15, 13, INK)
    h.r(7, 16, 9, 17, BLUSH); h.r(19, 16, 21, 17, BLUSH)
    h.r(13, 17, 16, 18, MOUTH)


# ───────────────── 머리카락 ─────────────────

def hair(cv, f, style):
    v = f.view
    if v == 'sleep':
        q = P(cv, f, -1)
        box(q, 4, 3, 25, 10, H1); q.r(6, 4, 14, 5, H0)
        side = {'long': 21, 'bob': 19, 'pony': 15, 'bowl': 15, 'buzz': 10}.get(style, 13)
        q.r(4, 8, 7, side, H1); q.r(22, 8, 25, side, H2)
        if style in ('bowl', 'bob'):
            q.r(7, 10, 22, 12, H1)
        if style == 'spiky':
            for x in (6, 10, 14, 18, 22):
                q.r(x, 1, x + 2, 3, H1)
        return
    h = head(cv, f)
    if v in ('front', 'guitar'):
        if style == 'buzz':
            box(h, 6, 1, 22, 7, H1); h.r(6, 5, 8, 10, H1); h.r(20, 5, 22, 10, H2)
            for x in range(7, 21, 2):
                h.p(x, 3 + (x // 2) % 2, H2)
            return
        box(h, 6, 1, 22, 8, H1)                       # 정수리
        h.r(9, 2, 15, 3, H0); h.r(8, 3, 11, 4, H0)    # 윤기
        h.r(18, 2, 22, 8, H2)
        if style in ('short', 'spiky', 'pony'):
            h.r(5, 4, 7, 12, H1); h.r(21, 4, 23, 12, H2)
            h.r(7, 8, 11, 10, H1); h.r(11, 8, 14, 9, H1); h.r(15, 8, 21, 10, H1); h.r(17, 10, 21, 11, H1)
            if style == 'spiky':
                for x in (6, 10, 14, 18):
                    h.r(x, 0, x + 2, 1, H1)
                h.r(4, 3, 6, 5, H1); h.r(22, 3, 24, 5, H2)
                h.p(9, 10, H1); h.p(13, 9, H1)
            if style == 'pony':
                h.r(22, 5, 25, 16, H2); h.r(22, 5, 24, 7, '#e07a6a')   # 묶은 끈
        elif style == 'bowl':
            h.r(5, 4, 7, 16, H1); h.r(21, 4, 23, 16, H2)
            h.r(6, 8, 22, 11, H1); h.r(8, 11, 12, 12, H1); h.r(16, 11, 20, 12, H1)
            h.r(7, 9, 12, 10, H0)
        elif style in ('bob', 'long'):
            low = 22 if style == 'bob' else 26
            h.r(4, 4, 7, low, H1); h.r(21, 4, 24, low, H2); h.r(4, low - 2, 6, low, H2)
            h.r(7, 8, 21, 10, H1); h.p(14, 9, H2)
            h.r(5, 6, 6, low - 3, H0)
        return
    if v == 'side':
        if style == 'buzz':
            box(h, 8, 1, 25, 7, H1); h.r(9, 4, 13, 11, H1)
            for x in range(10, 24, 2):
                h.p(x, 3 + (x // 2) % 2, H2)
            return
        box(h, 7, 1, 25, 8, H1); h.r(10, 2, 18, 3, H0)
        back = {'short': 17, 'spiky': 17, 'pony': 14, 'bowl': 18, 'bob': 22, 'long': 34}[style]
        h.r(6, 4, 13, back, H1); h.r(6, 6, 8, back, H2)
        h.r(20, 8, 26, 10, H1)                        # 앞머리
        if style == 'bowl':
            h.r(18, 8, 26, 11, H1)
        if style == 'spiky':
            for x in (8, 12, 16, 20):
                h.r(x, 0, x + 2, 1, H1)
            h.r(4, 6, 6, 8, H1)
        if style == 'pony':
            h.r(2, 8, 6, 24, H1); h.r(2, 12, 4, 24, H2); h.r(5, 7, 7, 10, '#e07a6a')
        if style == 'long':
            h.r(13, 18, 15, 30, H1)
        return
    if v in ('back', 'type'):
        if style == 'buzz':
            box(h, 6, 1, 22, 17, H1)
            for y in range(3, 16, 2):
                for x in range(7 + (y // 2) % 2, 21, 2):
                    h.p(x, y, H2)
            return
        low = {'short': 19, 'spiky': 19, 'pony': 17, 'bowl': 19, 'bob': 23, 'long': 36}[style]
        box(h, 5, 1, 23, low, H1); h.r(8, 2, 14, 3, H0); h.r(19, 3, 23, low - 1, H2)
        for x in (9, 13, 17):
            h.r(x, 12, x + 1, low, H2)
        if style == 'spiky':
            for x in (6, 10, 14, 18):
                h.r(x, 0, x + 2, 1, H1)
            h.r(4, 4, 6, 6, H1); h.r(22, 4, 24, 6, H1)
        if style == 'pony':
            h.r(12, 8, 17, 10, '#e07a6a'); h.r(12, 10, 17, 30, H1); h.r(15, 10, 17, 30, H2); h.r(13, 30, 16, 32, H1)


def hairback(cv, f, style):
    """앞모습에서 몸 뒤로 넘어가는 긴 머리."""
    if style != 'long' or f.view not in ('front', 'guitar'):
        return
    h = head(cv, f)
    h.r(4, 10, 24, 36, H2); h.r(5, 34, 23, 37, H2)


# ───────────────── 윗옷 ─────────────────

def top(cv, f, style, front_part=False):
    v = f.view
    if v == 'sleep':
        return
    u = upper(cv, f)
    long_sleeve = style in ('hoodie', 'shirt', 'cardigan')
    cuff = 40 if long_sleeve else 30
    if v == 'side':
        fa, ba = SIDE_ARM[f.phase]
        if front_part:
            u.r(12 + fa, 22, 17 + fa, cuff, T1); u.r(12 + fa, 23, 13 + fa, cuff - 1, T0)
            if long_sleeve:
                u.r(12 + fa, cuff - 2, 17 + fa, cuff, T3)
            return
        u.r(12 + ba, 22, 17 + ba, cuff, T3)
        box(u, 9, 21, 21, 45, T1, 2); u.r(18, 22, 21, 44, T2); u.r(9, 42, 21, 45, T3)
        if style == 'hoodie':
            u.r(8, 20, 16, 25, T0); u.r(15, 33, 21, 40, T2); u.r(19, 24, 20, 30, WHITE)
        elif style == 'shirt':
            u.r(15, 20, 20, 24, WHITE); u.r(19, 26, 20, 27, T3); u.r(19, 31, 20, 32, T3); u.r(19, 36, 20, 37, T3)
        elif style == 'cardigan':
            u.r(18, 21, 21, 44, WHITE); u.r(17, 22, 18, 44, T3)
        else:
            u.r(14, 20, 20, 23, T2)
        return
    if front_part:
        return
    if v in ('front', 'guitar'):
        box(u, 6, 21, 22, 45, T1, 2)
        u.r(19, 22, 22, 44, T2); u.r(7, 23, 8, 42, T0); u.r(6, 42, 22, 45, T3)
        # 소매
        u.r(2, 23, 7, cuff, T1); u.r(2, 25, 3, cuff - 1, T0)
        u.r(21, 23, 26, cuff, T2)
        if long_sleeve:
            u.r(2, cuff - 2, 7, cuff, T3); u.r(21, cuff - 2, 26, cuff, T3)
        if style == 'hoodie':
            u.r(8, 20, 20, 24, T0); u.r(11, 21, 17, 23, T3)
            u.r(12, 24, 13, 30, WHITE); u.r(15, 24, 16, 29, WHITE)
            u.r(9, 33, 19, 40, T2); u.r(9, 33, 19, 34, T3)
        elif style == 'tshirt':
            u.r(10, 21, 18, 23, T3); u.r(11, 21, 17, 22, S2)
            u.r(9, 28, 13, 32, T0)                     # 가슴 무늬
        elif style == 'shirt':
            u.r(9, 20, 13, 24, WHITE); u.r(15, 20, 19, 24, WHITE); u.r(13, 21, 15, 23, S2)
            u.r(14, 24, 15, 44, T2)
            for y in (27, 32, 37):
                u.r(14, y, 15, y + 1, WHITE)
            u.r(17, 27, 20, 30, T2)                    # 주머니
        elif style == 'cardigan':
            u.r(11, 21, 17, 44, WHITE); u.r(11, 21, 17, 23, S2)
            u.r(10, 21, 11, 44, T3); u.r(17, 21, 18, 44, T3)
            for y in (28, 33, 38):
                u.r(9, y, 10, y + 1, T3)
        return
    if v in ('back', 'type'):
        box(u, 6, 21, 22, 45, T1, 2)
        u.r(19, 22, 22, 44, T2); u.r(7, 23, 8, 42, T0); u.r(6, 42, 22, 45, T3)
        u.r(2, 23, 7, cuff, T1); u.r(21, 23, 26, cuff, T2)
        if long_sleeve:
            u.r(2, cuff - 2, 7, cuff, T3); u.r(21, cuff - 2, 26, cuff, T3)
        if style == 'hoodie':
            box(u, 8, 19, 20, 30, T2, 2); box(u, 9, 20, 19, 28, T3, 2)
        elif style == 'shirt':
            u.r(9, 20, 19, 23, WHITE); u.r(8, 30, 20, 31, T2)
        elif style == 'cardigan':
            u.r(8, 21, 20, 23, T2)
        else:
            u.r(10, 21, 18, 22, T2)


# ───────────────── 아랫옷과 신발 ─────────────────

def bottom(cv, f, style):
    v = f.view
    l = legs(cv, f)
    if v == 'guitar':
        u = upper(cv, f)
        box(u, 2, 40, 26, 50, B1, 2); u.r(14, 41, 26, 50, B2); u.r(3, 41, 13, 42, B0)
        if style == 'skirt':
            u.r(4, 38, 24, 42, B1)
        return
    if v in ('sleep', 'type'):
        return
    if v == 'side':
        fl, bl = SIDE_LEG[f.phase]
        low = {'pants': 56, 'shorts': 50, 'skirt': 44}[style]
        if style != 'skirt':
            l.r(12 + bl, 44, 17 + bl, low, B2)
        if style == 'skirt':
            l.r(9, 42, 21, 52, B1); l.r(8, 48, 22, 52, B1); l.r(17, 42, 22, 52, B2); l.r(8, 51, 22, 52, B2)
            return
        l.r(11, 43, 18, 47, B1)
        l.r(12 + fl, 44, 17 + fl, low, B1); l.r(12 + fl, 45, 13 + fl, low, B0)
        return
    low = {'pants': 56, 'shorts': 50, 'skirt': 44}[style]
    if style == 'skirt':
        l.r(7, 42, 21, 46, B1); l.r(6, 46, 22, 52, B1); l.r(17, 42, 22, 52, B2); l.r(6, 51, 22, 52, B2)
        for x in (10, 14, 18):
            l.r(x, 46, x + 1, 51, B2)
        return
    l.r(8, 43, 20, 47, B1)
    l.r(8, 44, 13, low, B1); l.r(15, 44, 20, low, B2); l.r(8, 45, 9, low, B0)
    l.r(13, 47, 15, 48, B2)
    if v == 'back':
        l.r(8, 43, 20, 44, B2)


def shoes(cv, f, style):
    v = f.view
    if v in ('sleep', 'type'):
        return
    if v == 'guitar':
        u = upper(cv, f)
        for x in (1, 21):
            u.r(x, 45, x + 6, 50, F0); u.r(x, 49, x + 6, 50, F1)
        return
    l = legs(cv, f)
    top_y = {'sneakers': 55, 'boots': 50, 'sandals': 56}[style]
    if v == 'side':
        fl, bl = SIDE_LEG[f.phase]
        for (dx, front) in ((bl, False), (fl, True)):
            x0 = 12 + dx
            col = F0 if front else F1
            if style == 'sandals':
                l.r(x0, 58, x0 + 7, 60, F1); l.r(x0 + 1, 56, x0 + 5, 57, col)
            else:
                l.r(x0, top_y, x0 + 6, 60, col); l.r(x0 + 6, 57, x0 + 8, 60, col); l.r(x0, 59, x0 + 8, 60, F1)
        return
    for (x0, x1) in ((7, 13), (15, 21)):
        if style == 'sandals':
            l.r(x0, 58, x1, 60, F1); l.r(x0 + 1, 56, x1 - 1, 57, F0)
        else:
            l.r(x0, top_y, x1, 60, F0); l.r(x0, 59, x1, 60, F1)
            if style == 'boots':
                l.r(x0, top_y, x1, top_y + 1, F1)


# ───────────────── 시트 만들기 ─────────────────

LAYERS = [('skin', lambda cv, f: skin(cv, f)), ('skin2', lambda cv, f: skin2(cv, f)), ('prop', lambda cv, f: prop(cv, f))]
LAYERS += [(f'face_{s}', lambda cv, f, s=s: face(cv, f, s)) for s in FACES]
LAYERS += [(f'hair_{s}', lambda cv, f, s=s: hair(cv, f, s)) for s in HAIRS]
LAYERS += [('hairback_long', lambda cv, f: hairback(cv, f, 'long'))]
LAYERS += [(f'top_{s}', lambda cv, f, s=s: top(cv, f, s)) for s in TOPS]
LAYERS += [(f'topf_{s}', lambda cv, f, s=s: top(cv, f, s, front_part=True)) for s in TOPS]
LAYERS += [(f'bottom_{s}', lambda cv, f, s=s: bottom(cv, f, s)) for s in BOTTOMS]
LAYERS += [(f'shoes_{s}', lambda cv, f, s=s: shoes(cv, f, s)) for s in SHOES]

sheet = Image.new('RGBA', (CW * len(FRAMES), CH * len(LAYERS)), (0, 0, 0, 0))
for li, (lname, fn) in enumerate(LAYERS):
    for fi, (name, view, w, h) in enumerate(FRAMES):
        cv = Canvas(w, h)
        f = F(name, view)
        fn(cv, f)
        if view == 'type':   # 의자 등받이에 가려지는 아래쪽
            for yy in range(48, h):
                for xx in range(w):
                    cv.px(xx, yy, (0, 0, 0, 0))
        sheet.alpha_composite(cv.img, (fi * CW, li * CH))

meta = {
    'cell': [CW, CH],
    'frames': {name: [i, w, h] for i, (name, _, w, h) in enumerate(FRAMES)},
    'rows': {name: i for i, (name, _) in enumerate(LAYERS)},
}
sheet.save(sys.argv[1])
json.dump(meta, open(sys.argv[2], 'w'), indent=1)

# 미리보기: 기본 모습으로 칠해서 외곽선까지
if len(sys.argv) > 3:
    def ramp(base, n):
        r, g, b = int(base[1:3], 16), int(base[3:5], 16), int(base[5:7], 16)
        def mix(t, to):
            return (int(r + (to[0] - r) * t), int(g + (to[1] - g) * t), int(b + (to[2] - b) * t), 255)
        if n == 3:
            return [mix(.22, (255, 255, 255)), (r, g, b, 255), mix(.28, (0, 0, 0))]
        if n == 4:
            return [mix(.25, (255, 255, 255)), (r, g, b, 255), mix(.2, (0, 0, 0)), mix(.4, (0, 0, 0))]
        return [(r, g, b, 255), mix(.25, (0, 0, 0))]

    def key(c):
        return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))

    looks = [
        dict(skin=['#f8e0c8', '#f3cfb1', '#dfab8b'], hair=('short', '#3b2f45'), face='round', top=('hoodie', '#7ea6d8'), bottom=('pants', '#454866'), shoes=('sneakers', '#f0ebe2')),
        dict(skin=['#f8e0c8', '#f3cfb1', '#dfab8b'], hair=('bob', '#6b4a36'), face='lash', top=('cardigan', '#e8a0b4'), bottom=('skirt', '#454866'), shoes=('boots', '#7a5136')),
        dict(skin=['#d8a070', '#c08458', '#9c6640'], hair=('spiky', '#d9b25e'), face='sharp', top=('tshirt', '#d9725f'), bottom=('shorts', '#6d8fb8'), shoes=('sneakers', '#2f3038')),
        dict(skin=['#fff0e4', '#fae0cc', '#e8c4a8'], hair=('long', '#1f1d22'), face='glasses', top=('shirt', '#f0ebe2'), bottom=('pants', '#2f3038'), shoes=('sandals', '#d9725f')),
        dict(skin=['#a87050', '#8a5a3c', '#6a4028'], hair=('pony', '#b5533c'), face='smile', top=('hoodie', '#6fae7d'), bottom=('skirt', '#2f3038'), shoes=('sneakers', '#f0ebe2')),
        dict(skin=['#f0c8a0', '#e0b088', '#c48e68'], hair=('bowl', '#4f6d9f'), face='round', top=('shirt', '#8f939e'), bottom=('pants', '#b8a382'), shoes=('boots', '#2f3038')),
    ]
    out = Image.new('RGBA', (CW * len(FRAMES), CH * len(looks)), (60, 52, 70, 255))
    rows = meta['rows']
    for li, lk in enumerate(looks):
        pal = {}
        for k, c in zip((S0, S1, S2), lk['skin']):
            pal[key(k)] = key(c) + (255,)
        for k, c in zip((H0, H1, H2), ramp(lk['hair'][1], 3)):
            pal[key(k)] = c
        for k, c in zip((T0, T1, T2, T3), ramp(lk['top'][1], 4)):
            pal[key(k)] = c
        for k, c in zip((B0, B1, B2), ramp(lk['bottom'][1], 3)):
            pal[key(k)] = c
        for k, c in zip((F0, F1), ramp(lk['shoes'][1], 2)):
            pal[key(k)] = c
        order = []
        if lk['hair'][0] == 'long':
            order.append('hairback_long')
        order += ['skin', f"bottom_{lk['bottom'][0]}", f"shoes_{lk['shoes'][0]}", f"top_{lk['top'][0]}", 'prop', 'skin2',
                  f"topf_{lk['top'][0]}", f"face_{lk['face']}", f"hair_{lk['hair'][0]}"]
        for fi in range(len(FRAMES)):
            cell = Image.new('RGBA', (CW, CH), (0, 0, 0, 0))
            for ln in order:
                part = sheet.crop((fi * CW, rows[ln] * CH, fi * CW + CW, rows[ln] * CH + CH))
                px = part.load()
                for y in range(CH):
                    for x in range(CW):
                        c = px[x, y]
                        if c[3] and c[:3] in pal:
                            px[x, y] = pal[c[:3]]
                cell.alpha_composite(part)
            cv = Canvas(CW, CH); cv.img = cell; cv.d = None
            base = cell.copy()
            for y in range(CH):
                for x in range(CW):
                    if base.getpixel((x, y))[3] == 0:
                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < CW and 0 <= ny < CH and base.getpixel((nx, ny))[3] > 0:
                                cell.putpixel((x, y), (42, 34, 51, 255)); break
            out.alpha_composite(cell, (fi * CW, li * CH))
    out.resize((out.width * 3, out.height * 3), Image.NEAREST).save(sys.argv[3])
print('ok', len(LAYERS), 'layers')
