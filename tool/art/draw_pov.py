"""물건 앞에 섰을 때 캐릭터 눈으로 보는 장면 11장 (360x720).
창유리와 모니터 화면은 비워 두고 게임에서 비·코드를 그린다.
python3 tool/art/draw_pov.py assets/art  [미리보기 폴더]
"""
import math, random, sys, os
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pix import Canvas

W, H = 360, 720
OUT_DIR = sys.argv[1]
PREV = sys.argv[2] if len(sys.argv) > 2 else None

WALL, WALL_D, WALL_L = '#76657f', '#6a5a73', '#82718a'
HOOD, HOOD_D, HOOD_L, HOOD_DD = '#7ea6d8', '#6189bd', '#a5c4ec', '#4b6e9c'
SKIN, SKIN_D, SKIN_L = '#f3cfb1', '#dfab8b', '#f8e0c8'
OUTL = '#2a2233'
BOOKS = ['#c45d5d', '#d99a4e', '#5d8fc4', '#6fae7d', '#9a7cc4', '#e0c66a', '#4f6d8f', '#c47a9a', '#e8e1d0']
DK, DK_L, DK_D, DK_DD = '#c48f61', '#dcab7a', '#a0704a', '#7a5136'


def wall(cv, y0, y1, stripe=22, x0=0, x1=W):
    cv.rect(x0, y0, x1, y1, WALL)
    for x in range(x0, x1, stripe):
        cv.rect(x, y0, x + 1, y1, WALL_D)
        cv.dither(x + 1, y0, x + 4, y1, WALL_L, density=2)


def wainscot(cv, y0, y1, step=46):
    cv.rect(0, y0, W, y1, '#7c5644')
    for x in range(0, W, step):
        cv.rect(x, y0, x + 2, y1, '#5e3f32')
        cv.rect(x + 2, y0, x + 3, y1, '#93674f')
    cv.rect(0, y0 - 4, W, y0, '#a37356')
    cv.rect(0, y0 - 4, W, y0 - 3, '#c08a62')


def floor_persp(cv, y0, y1=H, seed=3):
    """원근감 있는 마루: 아래로 갈수록 판자가 두꺼워진다."""
    R = random.Random(seed)
    FL = ['#8c6046', '#94674c', '#875c43']
    y, row, h = y0, 0, 8.0
    while y < y1:
        hh = int(h)
        base = FL[row % 3]
        cv.rect(0, y, W, y + hh, base)
        cv.rect(0, y, W, y + 1, '#5b3a2a')
        cv.rect(0, y + 1, W, y + 2, '#a57455')
        x = -R.randint(0, 80)
        while x < W:
            L = int(R.randint(90, 160) * (0.6 + hh / 30))
            cv.rect(x + L, y, x + L + 1, y + hh, '#5b3a2a')
            cv.rect(x + L + 1, y + 1, x + L + 2, y + hh, '#a07052')
            for _ in range(2):
                gy = y + R.randint(3, max(4, hh - 3)); gx = x + R.randint(4, max(5, L - 40))
                cv.hline(max(0, gx), min(W, gx + R.randint(14, 40)), gy, '#7e543d')
            x += L + 1
        y += hh
        h *= 1.22
        row += 1


def shade_bottom(cv, y0, y1, col='#2a1c18'):
    cv.dither(0, y0, W, y1, col, density=4)


def sleeve_hand(cv, x, y, w=46, flip=False, angle=0):
    """화면 아래쪽에서 들어온 팔과 손 (후드 소매)."""
    # 팔: 아래로 길게
    cv.rect(x, y + 26, x + w, H, HOOD)
    cv.rect(x, y + 26, x + 4, H, HOOD_L)
    cv.rect(x + w - 6, y + 26, x + w, H, HOOD_D)
    # 소매 끝 시보리
    cv.rect(x - 2, y + 20, x + w + 2, y + 32, HOOD_D)
    for k in range(x, x + w, 4):
        cv.vline(k, y + 21, y + 31, HOOD_DD)
    # 손
    cv.ellipse(x + 2, y - 6, x + w - 2, y + 26, SKIN)
    cv.rect(x + 4, y + 10, x + w - 4, y + 24, SKIN)
    cv.rect(x + w - 10, y, x + w - 2, y + 22, SKIN_D)
    # 손가락 마디
    for k in range(4):
        fx = x + 6 + k * ((w - 12) // 4)
        cv.rect(fx, y - 8, fx + (w - 14) // 4, y + 2, SKIN)
        cv.vline(fx + (w - 14) // 4, y - 6, y + 4, SKIN_D)
        cv.hline(fx + 1, fx + (w - 14) // 4 - 1, y - 8, SKIN_L)
    # 외곽
    cv.hline(x + 4, x + w - 4, y - 9, OUTL)


def books_row(cv, R, x0, x1, ybase, hmin, hmax, wmin=9, wmax=16):
    x = x0
    while x < x1 - wmin:
        w = R.randint(wmin, wmax)
        if x + w > x1:
            break
        h = R.randint(hmin, hmax)
        col = R.choice(BOOKS)
        if R.random() < 0.1 and x + 44 < x1:
            for k in range(4):
                c2 = R.choice(BOOKS)
                th = R.randint(8, 11)
                yb = ybase - sum([9] * k)
                cv.rect(x, yb - th, x + 42, yb, c2)
                cv.rect(x, yb - th, x + 42, yb - th + 1, '#ffffff50')
                cv.rect(x + 4, yb - th + 3, x + 30, yb - th + 4, '#f5e9c840')
            x += 46
            continue
        lean = R.random() < 0.08
        cv.rect(x, ybase - h, x + w, ybase, col)
        cv.rect(x, ybase - h, x + 2, ybase, '#ffffff38')
        cv.rect(x + w - 2, ybase - h, x + w, ybase, '#00000048')
        cv.rect(x + 2, ybase - h + 8, x + w - 2, ybase - h + 11, '#f5e9c8')
        cv.rect(x + 2, ybase - 14, x + w - 2, ybase - 12, '#f5e9c8')
        if w >= 12:
            cv.rect(x + 4, ybase - h + 20, x + w - 4, ybase - h + 22, '#00000030')
        x += w + (2 if lean else (1 if R.random() < 0.3 else 0))


def save(cv, name):
    cv.save(os.path.join(OUT_DIR, f'pov_{name}.png'),
            os.path.join(PREV, f'pov_{name}.png') if PREV else None, 2)


# ───────────────── 1. 책상 ─────────────────
def desk():
    cv = Canvas(W, H)
    R = random.Random(11)
    wall(cv, 0, 390)
    # 포스터 (왼쪽 위)
    cv.rect(16, 26, 84, 120, '#2f3b4d'); cv.rect(16, 26, 84, 28, '#465a73')
    for i, (yy, ww, col) in enumerate([(40, 38, '#8fd3c8'), (52, 26, '#f2c879'), (64, 44, '#e58a8a'), (76, 20, '#8fd3c8'), (88, 34, '#b9a4e3'), (100, 28, '#f2c879')]):
        cv.rect(26 + (i % 2) * 8, yy, 26 + (i % 2) * 8 + ww, yy + 4, col)
    cv.rect(46, 20, 54, 28, '#d24b4b')
    # 달력
    cv.rect(286, 30, 344, 104, '#f3ede1'); cv.rect(286, 30, 344, 44, '#e58a8a')
    for r in range(5):
        for c in range(6):
            cv.rect(292 + c * 9, 50 + r * 10, 298 + c * 9, 55 + r * 10, '#d8cdbd')
    cv.rect(292 + 3 * 9, 50 + 2 * 10, 298 + 3 * 9, 55 + 2 * 10, '#e58a8a')
    # 모니터 (화면은 비워 둔다: 56,150 ~ 304,300)
    cv.rect(40, 136, 320, 316, '#25252e')
    cv.rect(40, 136, 320, 140, '#3a3a47'); cv.rect(314, 136, 320, 316, '#1a1a21'); cv.rect(40, 310, 320, 316, '#1a1a21')
    cv.d.rectangle([56, 150, 303, 299], fill=(0, 0, 0, 0))
    cv.rect(52, 146, 308, 150, '#15151b'); cv.rect(52, 300, 308, 304, '#15151b')
    cv.rect(52, 146, 56, 304, '#15151b'); cv.rect(304, 146, 308, 304, '#15151b')
    cv.px(300, 308, '#7dd3a8'); cv.px(301, 308, '#7dd3a8')
    # 모니터 다리
    cv.rect(160, 316, 200, 352, '#2d2d36'); cv.rect(160, 316, 166, 352, '#3f3f4c')
    cv.rect(118, 348, 242, 360, '#2d2d36'); cv.rect(118, 348, 242, 351, '#45455a')
    # 포스트잇 (모니터 테두리)
    cv.rect(270, 128, 300, 156, '#fbe7a1'); cv.rect(270, 128, 300, 131, '#e8c96a')
    for k in range(3):
        cv.rect(274, 136 + k * 6, 274 + [20, 14, 18][k], 138 + k * 6, '#b58f45')
    cv.rect(26, 300, 54, 326, '#9ec3ea'); cv.rect(26, 300, 54, 303, '#7ea6d8')
    cv.rect(30, 308, 48, 310, '#4b6e9c'); cv.rect(30, 314, 42, 316, '#4b6e9c')
    # 책상 상판 (원근: 위가 좁고 아래가 넓다)
    top = 356
    cv.poly([(-40, H), (W + 40, H), (W, top), (0, top)], DK)
    R2 = random.Random(5)
    y = top + 6
    while y < H:
        x0 = R2.randint(-20, 300); cv.hline(max(0, x0), min(W, x0 + R2.randint(40, 120)), y, DK_L)
        y += R2.randint(10, 26)
    cv.rect(0, top, W, top + 3, DK_L)
    cv.dither(0, top + 3, W, top + 14, '#5a3c2b', density=4)
    # 모니터 그림자
    cv.dither(110, 360, 250, 372, '#7a5136', density=2)
    # 머그 (왼쪽)
    cv.ellipse(14, 372, 70, 384, '#cfc5b3')
    cv.rect(14, 378, 70, 440, '#f3ede1'); cv.ellipse(14, 432, 70, 446, '#f3ede1')
    cv.ellipse(18, 372, 66, 384, '#6b3f2a'); cv.ellipse(22, 374, 62, 382, '#8a5638')
    cv.rect(62, 380, 70, 440, '#d9cfbd'); cv.rect(14, 380, 18, 440, '#ffffff')
    cv.rect(70, 392, 84, 400, '#f3ede1'); cv.rect(78, 400, 86, 424, '#f3ede1'); cv.rect(70, 424, 84, 432, '#f3ede1')
    cv.rect(26, 398, 58, 418, '#e58a8a'); cv.rect(34, 404, 50, 406, '#fbe7a1')
    # 스탠드 (오른쪽)
    cv.ellipse(276, 384, 340, 402, '#2f2f38'); cv.ellipse(280, 384, 336, 396, '#4a4a58')
    cv.rect(304, 270, 310, 390, '#2f2f38'); cv.rect(304, 270, 306, 390, '#5a5a68')
    cv.line(307, 272, 286, 226, '#2f2f38'); cv.line(308, 272, 287, 226, '#4a4a58')
    cv.poly([(262, 206), (318, 226), (306, 252), (252, 232)], '#e8c46a')
    cv.poly([(262, 206), (318, 226), (316, 232), (260, 212)], '#f6dd94')
    cv.rect(270, 236, 300, 244, '#fff3c4')
    # 책 더미 (오른쪽 앞)
    for k, col in enumerate(['#5d8fc4', '#e0c66a', '#c45d5d', '#6fae7d']):
        yy = 470 - k * 16
        cv.rect(268 - k * 3, yy, 352 - k * 2, yy + 16, col)
        cv.rect(268 - k * 3, yy, 352 - k * 2, yy + 2, '#ffffff50')
        cv.rect(268 - k * 3, yy + 13, 352 - k * 2, yy + 16, '#00000040')
        cv.rect(340 - k * 2, yy + 3, 352 - k * 2, yy + 13, '#f5e9c8')
    # 키보드 (가운데)
    kb_top = 448
    cv.poly([(70, kb_top), (290, kb_top), (304, 536), (56, 536)], '#d9d3c8')
    cv.poly([(70, kb_top), (290, kb_top), (292, kb_top + 4), (68, kb_top + 4)], '#f0ece4')
    cv.rect(56, 536, 304, 546, '#b5ada0')
    rows = 5
    for r in range(rows):
        yy = kb_top + 8 + r * 16
        inset = 70 - (yy - kb_top) * 14 / 88
        x = int(inset) + 6
        x_end = int(W - inset) - 6
        kw = 16 + r // 2
        while x + kw <= x_end:
            w = kw * 5 if (r == 4 and abs(x - 150) < 30) else kw
            cv.rect(x, yy, x + w - 2, yy + 12, '#efebe3')
            cv.rect(x, yy + 10, x + w - 2, yy + 12, '#c9c1b3')
            cv.rect(x + 1, yy + 1, x + w - 3, yy + 2, '#ffffff')
            x += w
    # 마우스
    cv.ellipse(316, 486, 350, 538, '#e9e4da'); cv.ellipse(318, 486, 348, 530, '#f6f2ea')
    cv.vline(333, 488, 506, '#b5ada0')
    # 손 (키보드 위)
    shade_bottom(cv, 690, H)
    save(cv, 'desk')


# ───────────────── 2. 창문 ─────────────────
def window():
    cv = Canvas(W, H)
    wall(cv, 0, H)
    FR, FR_L, FR_D, FR_DD = '#e6dac2', '#f4ecdb', '#c4b497', '#9a8a70'
    gx0, gy0, gx1, gy1 = 44, 74, 316, 500   # 유리 (비워 둔다)
    cv.rect(gx0 - 16, gy0 - 16, gx1 + 16, gy1 + 16, FR)
    cv.rect(gx0 - 16, gy0 - 16, gx1 + 16, gy0 - 12, FR_L); cv.rect(gx0 - 16, gy0 - 16, gx0 - 12, gy1 + 16, FR_L)
    cv.rect(gx1 + 12, gy0 - 16, gx1 + 16, gy1 + 16, FR_D)
    cv.d.rectangle([gx0, gy0, gx1 - 1, gy1 - 1], fill=(0, 0, 0, 0))
    # 창살
    mx = (gx0 + gx1) // 2
    cv.rect(mx - 6, gy0, mx + 6, gy1, FR); cv.rect(mx + 4, gy0, mx + 6, gy1, FR_D); cv.rect(mx - 6, gy0, mx - 4, gy1, FR_L)
    my = 272
    cv.rect(gx0, my - 6, gx1, my + 6, FR); cv.rect(gx0, my + 4, gx1, my + 6, FR_D); cv.rect(gx0, my - 6, gx1, my - 4, FR_L)
    cv.rect(gx0, gy0, gx1, gy0 + 2, FR_DD); cv.rect(gx0, gy0, gx0 + 2, gy1, FR_DD)
    # 잠금 손잡이
    cv.rect(mx - 4, my + 14, mx + 4, my + 34, '#c9a24f'); cv.rect(mx - 4, my + 14, mx - 2, my + 34, '#e8c96a')
    # 창턱
    cv.rect(10, gy1 + 16, W - 10, gy1 + 40, '#d8cab0')
    cv.rect(10, gy1 + 16, W - 10, gy1 + 20, '#f1e8d6')
    cv.rect(10, gy1 + 36, W - 10, gy1 + 40, '#9c8b6f')
    cv.dither(16, gy1 + 40, W - 16, gy1 + 50, '#4b3e52')
    # 창턱 위 작은 화분과 컵
    sy = gy1 + 16
    cv.rect(52, sy - 30, 84, sy, '#c46e4b'); cv.rect(50, sy - 34, 86, sy - 28, '#d98863'); cv.rect(80, sy - 30, 84, sy, '#9c5236')
    for (ex, ey, ew, eh, col) in [(44, sy - 70, 22, 34, '#5f9e6e'), (60, sy - 78, 22, 44, '#6fb37d'), (72, sy - 66, 20, 32, '#47805a')]:
        cv.ellipse(ex, ey, ex + ew, ey + eh, col)
    cv.rect(260, sy - 30, 288, sy, '#f3ede1'); cv.rect(260, sy - 30, 288, sy - 26, '#ffffff'); cv.rect(284, sy - 30, 288, sy, '#cfc5b3')
    cv.rect(288, sy - 24, 296, sy - 10, '#f3ede1'); cv.rect(264, sy - 20, 284, sy - 12, '#7ea6d8')
    # 커튼 (양옆, 크게)
    def curtain(x0, x1, flip):
        for y in range(30, 640):
            sway = (1 if (y // 60) % 2 else 0) * 2
            for x in range(x0, x1):
                k = (x - x0) % 10
                col = '#e3cfc3' if k in (1, 2, 3) else ('#cdb1a6' if k in (6, 7) else '#d8c0b5')
                if k == 9: col = '#b8988f'
                cv.px(x + (sway if flip else -sway), y, col)
        for x in range(x0 - 2, x1 + 2):
            cv.px(x, 640, '#a88a80'); cv.px(x, 641, '#a88a80')
    curtain(0, 34, False)
    curtain(W - 34, W, True)
    cv.rect(0, 20, W, 26, '#4a3a33'); cv.rect(0, 20, W, 21, '#6a5448')
    cv.rect(0, 300, 40, 308, '#9e7550'); cv.rect(W - 40, 300, W, 308, '#9e7550')
    # 아래 벽 + 라디에이터
    cv.rect(60, 600, 300, 690, '#e6e0d4')
    for x in range(64, 300, 12):
        cv.rect(x, 604, x + 8, 686, '#f2ede3'); cv.rect(x + 7, 604, x + 8, 686, '#c9c1b3')
    cv.rect(60, 686, 300, 690, '#b5ada0')
    cv.rect(0, 690, W, H, '#5a3c2f'); cv.rect(0, 690, W, 692, '#8a5e47')
    save(cv, 'window')


# ───────────────── 3. 커피 머신 ─────────────────
def coffee():
    cv = Canvas(W, H)
    # 윗장
    cv.rect(0, 0, W, 110, '#7e8f87')
    for dx in (0, 120, 240):
        cv.rect(dx + 6, 6, dx + 114, 100, '#8ea097'); cv.rect(dx + 6, 6, dx + 114, 9, '#a6b6ad'); cv.rect(dx + 110, 6, dx + 114, 100, '#6c7c75')
        cv.rect(dx + 50, 84, dx + 70, 88, '#d9c48f')
    cv.dither(0, 110, W, 120, '#3e4a45')
    # 타일 벽
    cv.rect(0, 110, W, 440, '#e9e2d3')
    for y in range(110, 440, 20):
        cv.hline(0, W, y, '#cfc6b4')
        off = 0 if ((y - 110) // 20) % 2 == 0 else 20
        for x in range(-off, W, 40):
            cv.vline(x, y, y + 20, '#cfc6b4')
            cv.px(x + 2, y + 2, '#ffffff')
    # 선반 위 병들
    cv.rect(16, 230, 110, 236, '#a67452'); cv.rect(16, 230, 110, 231, '#c08a62')
    for i, (w, h, col, lid) in enumerate([(22, 44, '#efe6d2', '#b78a58'), (18, 34, '#8fbf9f', '#5f7f6a'), (24, 40, '#f2d8a7', '#7a5136')]):
        x = 20 + i * 30
        cv.rect(x, 230 - h, x + w, 230, col); cv.rect(x, 230 - h - 6, x + w, 230 - h, lid)
        cv.rect(x + 3, 230 - h + 6, x + 6, 226, '#ffffff60')
    # 커피 머신 (크게)
    mx0, mx1, my0, my1 = 110, 262, 150, 470
    cv.rect(mx0, my0, mx1, my1, '#3b3c45')
    cv.rect(mx0, my0, mx1, my0 + 8, '#565866'); cv.rect(mx1 - 8, my0, mx1, my1, '#2b2c33'); cv.rect(mx0, my0, mx0 + 4, my1, '#4a4b56')
    cv.rect(mx0 + 14, my0 + 20, mx1 - 22, my0 + 58, '#26272d')           # 표시창
    cv.rect(mx0 + 22, my0 + 30, mx0 + 64, my0 + 34, '#7dd3a8'); cv.rect(mx0 + 22, my0 + 40, mx0 + 50, my0 + 44, '#4f8c7a')
    for k, col in enumerate(['#ff6b6b', '#f2c879', '#7dd3a8']):
        cv.ellipse(mx0 + 20 + k * 34, my0 + 72, mx0 + 40 + k * 34, my0 + 92, '#26272d')
        cv.ellipse(mx0 + 24 + k * 34, my0 + 76, mx0 + 36 + k * 34, my0 + 88, col)
    # 추출구와 받침
    cv.rect(mx0 + 40, my0 + 112, mx1 - 48, my0 + 132, '#2b2c33'); cv.rect(mx0 + 56, my0 + 132, mx0 + 64, my0 + 142, '#1d1e24'); cv.rect(mx0 + 84, my0 + 132, mx0 + 92, my0 + 142, '#1d1e24')
    cv.rect(mx0 + 10, my1 - 40, mx1 - 18, my1 - 26, '#2b2c33')
    for x in range(mx0 + 14, mx1 - 22, 6):
        cv.rect(x, my1 - 38, x + 3, my1 - 28, '#4a4b56')
    # 잔 (김은 게임에서)
    cx0, cx1, cy0, cy1 = mx0 + 46, mx0 + 102, my1 - 118, my1 - 42
    cv.rect(cx0, cy0, cx1, cy1, '#f3ede1'); cv.rect(cx0, cy0, cx1, cy0 + 4, '#ffffff'); cv.rect(cx1 - 6, cy0, cx1, cy1, '#cfc5b3')
    cv.ellipse(cx0, cy0 - 6, cx1, cy0 + 8, '#cfc5b3'); cv.ellipse(cx0 + 4, cy0 - 4, cx1 - 4, cy0 + 6, '#6b3f2a'); cv.ellipse(cx0 + 10, cy0 - 2, cx1 - 16, cy0 + 4, '#a0684a')
    cv.rect(cx1, cy0 + 14, cx1 + 14, cy0 + 22, '#f3ede1'); cv.rect(cx1 + 8, cy0 + 22, cx1 + 16, cy0 + 46, '#f3ede1'); cv.rect(cx1, cy0 + 46, cx1 + 14, cy0 + 54, '#f3ede1')
    cv.rect(cx0 + 10, cy0 + 26, cx1 - 16, cy0 + 40, '#e58a8a')
    # 주전자 (오른쪽)
    cv.ellipse(272, 340, 350, 450, '#e1856b'); cv.ellipse(278, 346, 316, 378, '#f0a48c')
    cv.rect(296, 322, 326, 340, '#3b3c45'); cv.rect(300, 316, 322, 322, '#565866')
    cv.poly([(270, 380), (252, 372), (248, 378), (266, 392)], '#c9694f')
    # 조리대 상판
    cv.rect(0, 440, W, 470, '#d9cdb8'); cv.rect(0, 440, W, 444, '#ece3d3'); cv.rect(0, 466, W, 470, '#b3a68f')
    cv.dither(100, 470, 280, 478, '#5f6e67')
    # 아래 문짝
    cv.rect(0, 470, W, H, '#7e8f87')
    for dx in (0, 120, 240):
        cv.rect(dx + 6, 484, dx + 114, H - 10, '#8ea097'); cv.rect(dx + 6, 484, dx + 114, 487, '#a6b6ad'); cv.rect(dx + 110, 484, dx + 114, H - 10, '#6c7c75')
        cv.rect(dx + 46, 512, dx + 74, 518, '#d9c48f')
    # 손 (잔을 향해)
    save(cv, 'coffee')


# ───────────────── 4. 기타 (무릎 위, 내려다보기) ─────────────────
def guitar():
    cv = Canvas(W, H)
    floor_persp(cv, 0, H, seed=9)
    # 방석
    cv.ellipse(-60, 300, 420, 760, '#5d6b8f'); cv.ellipse(-50, 300, 410, 740, '#7686ab')
    cv.dither(-50, 300, 410, 330, '#5d6b8f', density=4)
    # 무릎 (바지)
    cv.ellipse(-40, 520, 170, 760, '#454866'); cv.ellipse(190, 520, 400, 760, '#454866')
    cv.ellipse(-30, 528, 150, 700, '#585c80'); cv.ellipse(200, 528, 380, 700, '#585c80')
    # 기타 몸통 (오른쪽 아래), 목은 왼쪽 위로
    bx, by = 222, 470
    # 위 몸통(작게, 목 쪽)과 아래 몸통(크게): 허리가 들어간 기타 모양
    ux, uy = bx - 46, by - 26
    lx, ly = bx + 24, by + 74
    for (dx, col) in ((0, '#7a3f1f'), (6, '#c9772f'), (20, '#e09a4a')):
        cv.ellipse(ux - 86 + dx, uy - 80 + dx, ux + 86 - dx, uy + 80 - dx, col)
        cv.ellipse(lx - 120 + dx, ly - 108 + dx, lx + 120 - dx, ly + 108 - dx, col)
    cv.ellipse(lx - 70, ly - 56, lx + 70, ly + 64, '#f2c27a')
    cv.ellipse(ux - 44, uy - 40, ux + 40, uy + 40, '#f2c27a')
    cv.ellipse(bx - 34, by + 12, bx + 34, by + 80, '#4a2a18')
    cv.ellipse(bx - 26, by + 18, bx + 26, by + 72, '#2a1a14')
    for k in range(0, 360, 20):
        a = math.radians(k)
        cv.px(int(bx + math.cos(a) * 38), int(by + 46 + math.sin(a) * 38), '#7a3f1f')
    # 브리지
    cv.rect(bx - 40, by + 104, bx + 40, by + 116, '#3e2a22'); cv.rect(bx - 34, by + 106, bx + 34, by + 108, '#f3ead6')
    # 목 (대각선)
    nx0, ny0 = bx - 14, by - 40     # 몸통과 만나는 점
    nx1, ny1 = 20, 30               # 헤드 쪽
    def lerp(a, b, t):
        return a + (b - a) * t
    for i in range(0, 1000):
        t = i / 1000
        x = lerp(nx0, nx1, t); y = lerp(ny0, ny1, t)
        half = 14 - 3 * t
        cv.line(int(x - half * 0.55), int(y + half * 0.85), int(x + half * 0.55), int(y - half * 0.85), '#5a3a2c')
    # 프렛
    for k in range(1, 12):
        t = k / 13
        x = lerp(nx0, nx1, t); y = lerp(ny0, ny1, t)
        half = 14 - 3 * t
        cv.line(int(x - half * 0.55), int(y + half * 0.85), int(x + half * 0.55), int(y - half * 0.85), '#d9c9a0')
        if k in (3, 5, 7, 9):
            cv.px(int(x - 2), int(y - 2), '#f3ead6'); cv.px(int(x - 1), int(y - 2), '#f3ead6')
    # 헤드
    cv.poly([(nx1 - 4, ny1 + 22), (nx1 + 20, ny1 - 8), (nx1 + 6, ny1 - 30), (nx1 - 24, ny1 + 4)], '#3e2a22')
    for k in range(3):
        cv.rect(nx1 - 20 + k * 9, ny1 - 22 + k * 9, nx1 - 14 + k * 9, ny1 - 16 + k * 9, '#d9c9a0')
    # 줄 6개 (게임에서 떨림을 겹쳐 그린다)
    for s in range(6):
        off = (s - 2.5) * 3.2
        cv.line(int(nx1 + off * 0.55 + 2), int(ny1 - off * 0.85 - 2), int(bx + off * 1.4), int(by + 108), '#efe6cc')
    # 왼손 (목 잡기)
    hx, hy = int(lerp(nx0, nx1, 0.45)), int(lerp(ny0, ny1, 0.45))
    cv.ellipse(hx - 30, hy - 8, hx + 8, hy + 36, SKIN)
    for k in range(4):
        cv.rect(hx - 4 + k * 7, hy - 22 + k * 4, hx + 4 + k * 7, hy - 6 + k * 4, SKIN)
        cv.px(hx - 3 + k * 7, hy - 22 + k * 4, SKIN_L)
    cv.rect(hx - 70, hy + 20, hx - 10, hy + 60, HOOD)
    cv.poly([(hx - 140, hy + 160), (hx - 60, hy + 20), (hx - 10, hy + 40), (hx - 80, hy + 200)], HOOD)
    cv.poly([(hx - 60, hy + 20), (hx - 10, hy + 40), (hx - 14, hy + 48), (hx - 64, hy + 28)], HOOD_D)
    # 오른손 (줄 튕기기)
    rx, ry = bx + 30, by + 60
    cv.poly([(rx + 140, ry + 260), (rx + 40, ry + 30), (rx + 90, ry + 10), (rx + 180, ry + 220)], HOOD)
    cv.poly([(rx + 40, ry + 30), (rx + 90, ry + 10), (rx + 92, ry + 20), (rx + 44, ry + 40)], HOOD_D)
    cv.ellipse(rx - 6, ry - 6, rx + 52, ry + 40, SKIN)
    cv.rect(rx - 10, ry + 4, rx + 6, ry + 14, SKIN)
    cv.px(rx - 8, ry + 5, SKIN_L)
    save(cv, 'guitar')


# ───────────────── 5. 책장 ─────────────────
def shelf():
    cv = Canvas(W, H)
    R = random.Random(21)
    wall(cv, 0, H)
    def board(y):
        cv.rect(0, y, W, y + 12, '#a67452'); cv.rect(0, y, W, y + 2, '#c08a62'); cv.rect(0, y + 10, W, y + 12, '#6e4a36')
        cv.dither(0, y + 12, W, y + 22, '#4b3e52')
        for bx in (40, W - 48):
            cv.rect(bx, y + 12, bx + 8, y + 30, '#5a5a66'); cv.rect(bx, y + 12, bx + 2, y + 30, '#7a7a88')
    for y in (190, 400, 610):
        board(y)
    # 1단: 책 + 화분
    books_row(cv, R, 6, 220, 190, 80, 120)
    cv.rect(250, 150, 300, 190, '#c46e4b'); cv.rect(246, 144, 304, 154, '#d98863'); cv.rect(296, 150, 300, 190, '#9c5236')
    for (ex, ey, ew, eh, col) in [(232, 86, 40, 34, '#5f9e6e'), (258, 70, 40, 44, '#6fb37d'), (282, 96, 40, 34, '#47805a'), (248, 110, 34, 30, '#47805a'), (270, 104, 28, 26, '#8ccc95')]:
        cv.ellipse(ex, ey, ex + ew, ey + eh, col)
    cv.rect(316, 120, 352, 190, '#e8e1d0'); cv.rect(316, 120, 352, 124, '#ffffff'); cv.rect(322, 132, 346, 170, '#9ec3ea'); cv.rect(322, 156, 346, 170, '#6fae7d')
    # 2단: 공책(노란색, 튀어나옴) + 책
    books_row(cv, R, 6, 150, 400, 90, 130)
    cv.rect(156, 278, 184, 400, '#f2c879'); cv.rect(156, 278, 160, 400, '#fbe7a1'); cv.rect(180, 278, 184, 400, '#d6a94a')
    cv.rect(160, 300, 180, 330, '#fff8e0'); cv.rect(163, 306, 177, 308, '#b58f45'); cv.rect(163, 312, 174, 314, '#b58f45'); cv.rect(163, 318, 176, 320, '#b58f45')
    cv.rect(156, 370, 184, 376, '#e58a8a')
    books_row(cv, R, 190, 290, 400, 90, 130)
    # 고양이 피규어, 지구본
    cv.ellipse(296, 350, 330, 400, '#3d3a46'); cv.rect(298, 344, 306, 356, '#3d3a46'); cv.rect(320, 344, 328, 356, '#3d3a46')
    cv.px(306, 366, '#f2c879'); cv.px(307, 366, '#f2c879'); cv.px(318, 366, '#f2c879'); cv.px(319, 366, '#f2c879')
    cv.ellipse(334, 340, 360, 366, '#5d8fc4'); cv.ellipse(338, 344, 350, 356, '#6fae7d'); cv.rect(344, 366, 350, 400, '#8a8a96')
    # 3단: 책, 상자
    books_row(cv, R, 6, 200, 610, 80, 120)
    cv.rect(210, 520, 352, 610, '#c9a46a')
    for yy in range(524, 610, 8):
        cv.hline(210, 352, yy, '#a8844f')
    cv.rect(206, 514, 356, 524, '#b08d58'); cv.rect(206, 514, 356, 516, '#dcbb85')
    cv.rect(260, 548, 302, 572, '#f3ede1'); cv.rect(266, 556, 296, 558, '#7a5136'); cv.rect(266, 562, 290, 564, '#7a5136')
    # 아래: 바닥
    cv.rect(0, 640, W, H, '#5a3c2f'); cv.rect(0, 640, W, 642, '#8a5e47')
    save(cv, 'shelf')


# ───────────────── 6. 고양이 (쪼그려 앉아 내려다보기) ─────────────────
def cat():
    cv = Canvas(W, H)
    # 러그가 화면을 채운다
    cv.rect(0, 0, W, H, '#c47676')
    cv.rect(0, 0, W, 30, '#8e4d55'); cv.rect(0, 30, W, 40, '#c07272'); cv.rect(0, 40, W, 46, '#b06464')
    for x in range(0, W, 4):
        cv.px(x, 0, '#e8d6c0'); cv.px(x + 1, 1, '#e8d6c0')
    for dx in range(20, W, 56):
        for (oy, s) in ((80, 12), (660, 12)):
            cv.poly([(dx, oy - s), (dx + s, oy), (dx, oy + s), (dx - s, oy)], '#e2a58e')
            cv.rect(dx - 1, oy - 1, dx + 2, oy + 2, '#8e4d55')
    cx, cy = 180, 380
    cv.poly([(cx, cy - 250), (cx + 330, cy), (cx, cy + 250), (cx - 330, cy)], '#d98c80')
    cv.poly([(cx, cy - 190), (cx + 250, cy), (cx, cy + 190), (cx - 250, cy)], '#f0c4a8')
    # 방석
    cv.dither(30, 500, 330, 520, '#5a2f33')
    cv.ellipse(20, 250, 340, 510, '#7a3f4b'); cv.ellipse(32, 258, 328, 496, '#9a5262')
    cv.ellipse(60, 280, 300, 470, '#e8d2c0'); cv.ellipse(70, 296, 290, 470, '#d9bfab')
    for a in range(0, 360, 15):
        r = math.radians(a)
        cv.rect(int(180 + math.cos(r) * 150) - 1, int(380 + math.sin(r) * 116) - 1, int(180 + math.cos(r) * 150) + 2, int(380 + math.sin(r) * 116) + 2, '#7a3f4b')
    # 고양이 (몸을 둥글게 말고 잠)
    C, C_L, C_D = '#3d3a46', '#55505f', '#2a2733'
    cv.ellipse(92, 318, 272, 446, C_D)
    cv.ellipse(96, 314, 268, 440, C)
    cv.ellipse(120, 322, 250, 400, C_L)
    cv.dither(120, 330, 250, 390, C, density=4)
    # 꼬리 (앞으로 감싸기)
    for i in range(60):
        t = i / 60
        x = 250 - t * 140; y = 430 + math.sin(t * 3.1) * 14
        cv.ellipse(int(x) - 11, int(y) - 11, int(x) + 11, int(y) + 11, C)
    cv.ellipse(98, 420, 122, 444, '#f3ede1')  # 꼬리 끝 흰색
    # 머리 (왼쪽)
    hx, hy = 132, 368
    cv.ellipse(hx - 46, hy - 40, hx + 46, hy + 40, C)
    cv.poly([(hx - 42, hy - 20), (hx - 40, hy - 64), (hx - 12, hy - 34)], C)
    cv.poly([(hx + 42, hy - 20), (hx + 34, hy - 64), (hx + 10, hy - 36)], C)
    cv.poly([(hx - 36, hy - 26), (hx - 35, hy - 52), (hx - 18, hy - 34)], '#d98c9a')
    cv.poly([(hx + 34, hy - 26), (hx + 30, hy - 52), (hx + 16, hy - 36)], '#d98c9a')
    # 감은 눈 (게임에서 깨면 뜬 눈을 겹친다)
    for ex in (hx - 20, hx + 20):
        cv.rect(ex - 8, hy - 2, ex + 8, hy, '#15131a'); cv.px(ex - 9, hy - 3, '#15131a'); cv.px(ex + 8, hy - 3, '#15131a')
    cv.rect(hx - 3, hy + 10, hx + 3, hy + 14, '#e58a9a')
    cv.ellipse(hx - 18, hy + 14, hx + 18, hy + 34, '#f3ede1')
    for k in (-1, 1):
        for j in range(3):
            cv.line(hx + k * 22, hy + 16 + j * 5, hx + k * 52, hy + 10 + j * 8, '#cfc5b3')
    # 앞발
    cv.ellipse(hx + 20, hy + 34, hx + 52, hy + 52, '#f3ede1'); cv.ellipse(hx + 54, hy + 36, hx + 84, hy + 54, '#f3ede1')
    # 손 (오른쪽 아래에서 쓰다듬으러)
    save(cv, 'cat')


# ───────────────── 7. 침대 ─────────────────
def bed():
    cv = Canvas(W, H)
    floor_persp(cv, 260, H, seed=12)
    wall(cv, 0, 260)
    wainscot(cv, 180, 260)
    # 액자 (침대 위 벽)
    cv.rect(110, 30, 250, 130, '#7a5136'); cv.rect(118, 38, 242, 122, '#e8e1d0')
    cv.rect(124, 44, 236, 116, '#9ec3ea'); cv.rect(124, 86, 236, 116, '#6fae7d'); cv.ellipse(196, 52, 220, 76, '#fbe7a1')
    for k in range(5):
        cv.poly([(124 + k * 24, 96), (136 + k * 24, 74), (148 + k * 24, 96)], '#47805a')
    # 헤드보드
    cv.rect(10, 196, 350, 290, '#7a5136'); cv.rect(10, 196, 350, 202, '#a0704a'); cv.rect(10, 284, 350, 290, '#5a3c2b')
    for bx in range(26, 340, 28):
        cv.rect(bx, 210, bx + 16, 280, '#8f6142'); cv.rect(bx, 210, bx + 2, 280, '#a0704a')
    # 매트리스 (원근: 아래로 넓어짐)
    cv.poly([(16, 290), (344, 290), (400, H), (-40, H)], '#efe8dc')
    # 베개 두 개
    for (x0, x1) in ((40, 172), (188, 320)):
        cv.rrect(x0, 300, x1, 380, '#f7f3ea', 6)
        cv.rect(x0 + 4, 368, x1 - 4, 380, '#d9d0c0')
        cv.rect((x0 + x1) // 2 - 1, 306, (x0 + x1) // 2 + 1, 372, '#e3dccd')
        cv.dither(x0 + 6, 304, x1 - 6, 312, '#ffffff', density=2)
    # 이불 (퀼트)
    BL, BL_L, BL_D = '#4f8a8b', '#6aa6a3', '#3e6f70'
    cv.poly([(4, 410), (356, 410), (420, H), (-60, H)], BL)
    cv.poly([(4, 396), (356, 396), (358, 420), (2, 420)], '#e8e1d0')
    cv.rect(2, 396, 358, 398, '#ffffff')
    y = 440; k = 0
    while y < H:
        cv.hline(0, W, y, BL_D)
        y += 34 + k * 8; k += 1
    for i in range(-4, 9):
        x_top = 4 + i * 50
        x_bot = -60 + i * 66
        cv.line(x_top, 420, x_bot, H, BL_D)
    for i in range(-3, 8):
        for (yy, sc) in ((470, 1.0), (540, 1.15), (630, 1.3)):
            xx = int(30 + i * 52 * sc - (yy - 420) * 0.2)
            cv.rect(xx, yy, xx + 4, yy + 4, BL_L)
    # 휴대폰과 책 (이불 위)
    cv.rect(230, 470, 262, 526, '#2b2c33'); cv.rect(233, 474, 259, 520, '#3d4a66'); cv.rect(236, 480, 256, 482, '#9ec3ea')
    cv.rect(70, 500, 146, 552, '#c45d5d'); cv.rect(70, 500, 146, 504, '#e58a8a'); cv.rect(108, 500, 110, 552, '#8e3d3d')
    # 작은 곰인형
    cv.ellipse(280, 330, 330, 380, '#c9a46a'); cv.ellipse(284, 312, 304, 332, '#c9a46a'); cv.ellipse(306, 312, 326, 332, '#c9a46a')
    cv.ellipse(290, 300, 322, 334, '#d9b87e'); cv.px(300, 316, OUTL); cv.px(312, 316, OUTL); cv.rect(304, 322, 308, 325, '#7a5136')
    save(cv, 'bed')


# ───────────────── 8. 라디오 ─────────────────
def radio():
    cv = Canvas(W, H)
    floor_persp(cv, 470, H, seed=4)
    wall(cv, 0, 470)
    wainscot(cv, 400, 470)
    # 벽에 걸린 작은 사진들
    for (x, y, col) in [(40, 60, '#e58a8a'), (120, 40, '#9ec3ea'), (210, 70, '#f2c879')]:
        cv.rect(x, y, x + 60, y + 74, '#f3ede1'); cv.rect(x + 6, y + 6, x + 54, y + 56, col)
        cv.rect(x + 28, y - 8, x + 32, y, '#d24b4b')
    # 협탁 상판 (타원, 크게)
    cv.ellipse(-30, 440, 390, 560, '#a0704a'); cv.ellipse(-30, 432, 390, 548, '#c48f61'); cv.ellipse(0, 440, 360, 536, '#d4a073')
    cv.rect(150, 560, 210, H, '#7a5136'); cv.rect(150, 560, 158, H, '#a0704a')
    cv.dither(40, 560, 320, 600, '#3a2a24', density=2)
    cv.rect(150, 560, 210, H, '#7a5136'); cv.rect(150, 560, 158, H, '#a0704a')
    # 라디오 (크게)
    rx0, rx1, ry0, ry1 = 60, 300, 270, 470
    cv.rrect(rx0, ry0, rx1, ry1, '#3b3c45', 6)
    cv.rect(rx0 + 4, ry0, rx1 - 4, ry0 + 6, '#565866')
    cv.rect(rx1 - 10, ry0 + 6, rx1 - 4, ry1 - 4, '#2b2c33')
    # 손잡이
    cv.rect(rx0 + 40, ry0 - 40, rx0 + 48, ry0, '#2b2c33'); cv.rect(rx1 - 48, ry0 - 40, rx1 - 40, ry0, '#2b2c33')
    cv.rect(rx0 + 40, ry0 - 44, rx1 - 40, ry0 - 36, '#2b2c33'); cv.rect(rx0 + 40, ry0 - 44, rx1 - 40, ry0 - 42, '#4a4b56')
    # 스피커 그릴
    cv.ellipse(rx0 + 16, ry0 + 30, rx0 + 136, ry0 + 150, '#26272d')
    for yy in range(ry0 + 40, ry0 + 144, 6):
        for xx in range(rx0 + 24, rx0 + 130, 6):
            if (xx - (rx0 + 76)) ** 2 + (yy - (ry0 + 90)) ** 2 < 56 ** 2:
                cv.rect(xx, yy, xx + 3, yy + 3, '#4a4b56')
    # 주파수 창 (불빛은 게임에서)
    cv.rect(rx0 + 150, ry0 + 30, rx1 - 22, ry0 + 74, '#1d1e24')
    cv.rect(rx0 + 154, ry0 + 34, rx1 - 26, ry0 + 70, '#5a4a2a')
    for k in range(10):
        cv.vline(rx0 + 160 + k * 6, ry0 + 50, ry0 + 62 if k % 2 else ry0 + 56, '#2a2216')
    # 다이얼 두 개
    for (dx, dy, r) in [(rx0 + 172, ry0 + 120, 22), (rx0 + 220, ry0 + 120, 16)]:
        cv.ellipse(dx - r, dy - r, dx + r, dy + r, '#1d1e24'); cv.ellipse(dx - r + 3, dy - r + 3, dx + r - 3, dy + r - 3, '#c9a24f')
        cv.ellipse(dx - r + 6, dy - r + 6, dx + r - 6, dy + r - 6, '#e8c96a')
        cv.rect(dx - 1, dy - r + 4, dx + 2, dy - 2, '#5a4a2a')
    cv.rect(rx0 + 150, ry0 + 160, rx1 - 22, ry0 + 166, '#565866')
    cv.px(rx1 - 30, ry0 + 20, '#ffb36b'); cv.px(rx1 - 29, ry0 + 20, '#ffb36b')
    # 책 한 권 (탁자 위 오른쪽)
    cv.poly([(250, 480), (340, 470), (352, 500), (262, 512)], '#9a7cc4'); cv.poly([(250, 480), (340, 470), (341, 474), (251, 484)], '#b9a4e3')
    save(cv, 'radio')


# ───────────────── 9. 스탠드 ─────────────────
def lamp():
    cv = Canvas(W, H)
    wall(cv, 0, 560)
    wainscot(cv, 480, 560)
    floor_persp(cv, 560, H, seed=6)
    # 갓 (크게, 위 가운데)
    cv.poly([(110, 90), (250, 90), (292, 260), (68, 260)], '#efe0bf')
    cv.poly([(110, 90), (250, 90), (254, 104), (106, 104)], '#fff4d6')
    for k in range(6):
        x0 = 118 + k * 24; x1 = 80 + k * 40
        cv.line(x0, 104, x1, 258, '#e0cfa8')
    cv.rect(66, 256, 294, 264, '#d6c39b')
    cv.ellipse(80, 250, 280, 276, '#fff3c4')   # 갓 안쪽 (빛은 게임에서)
    # 기둥
    cv.rect(174, 272, 186, 640, '#2f2f38'); cv.rect(174, 272, 178, 640, '#5a5a68')
    cv.rect(168, 420, 192, 432, '#3b3c45'); cv.rect(168, 420, 192, 422, '#565866')
    # 끈 스위치
    cv.vline(214, 268, 380, '#d6c39b'); cv.ellipse(208, 378, 220, 392, '#c9a24f')
    # 받침
    cv.ellipse(110, 620, 250, 664, '#1d1e24'); cv.ellipse(114, 618, 246, 654, '#2f2f38'); cv.ellipse(126, 620, 234, 646, '#4a4a58')
    # 옆 협탁과 책
    cv.rect(270, 470, 356, 480, '#c48f61'); cv.rect(270, 470, 356, 472, '#dcab7a'); cv.rect(280, 480, 290, 640, '#a0704a'); cv.rect(336, 480, 346, 640, '#a0704a')
    cv.rect(286, 440, 340, 470, '#5d8fc4'); cv.rect(286, 440, 340, 444, '#7ea6d8'); cv.rect(292, 452, 332, 456, '#e8e1d0')
    save(cv, 'lamp')


# ───────────────── 10. 현관 ─────────────────
def door():
    cv = Canvas(W, H)
    wall(cv, 0, 600)
    # 문
    dx0, dx1, dy0, dy1 = 80, 280, 40, 600
    cv.rect(dx0 - 14, dy0 - 14, dx1 + 14, dy1, '#e6dac2'); cv.rect(dx0 - 14, dy0 - 14, dx1 + 14, dy0 - 10, '#f4ecdb')
    cv.rect(dx0, dy0, dx1, dy1, '#8f6142')
    cv.rect(dx0, dy0, dx0 + 4, dy1, '#a0704a'); cv.rect(dx1 - 4, dy0, dx1, dy1, '#6b4a36')
    for (y0, y1) in ((70, 290), (320, 570)):
        cv.rect(dx0 + 22, y0, dx1 - 22, y1, '#7a5136'); cv.rect(dx0 + 26, y0 + 4, dx1 - 26, y1 - 4, '#8f6142')
        cv.rect(dx0 + 22, y0, dx1 - 22, y0 + 2, '#5a3c2b'); cv.rect(dx0 + 22, y1 - 2, dx1 - 22, y1, '#a0704a')
    # 문 구멍, 손잡이, 신문 투입구
    cv.ellipse(172, 150, 188, 166, '#c9a24f'); cv.ellipse(176, 154, 184, 162, '#1d1e24')
    cv.rect(234, 330, 264, 346, '#c9a24f'); cv.rect(234, 330, 264, 332, '#e8c96a')
    cv.rect(248, 300, 262, 330, '#c9a24f'); cv.rect(248, 300, 252, 330, '#e8c96a')
    cv.rect(140, 440, 220, 452, '#c9a24f'); cv.rect(144, 444, 216, 448, '#5a3c2b')
    # 옷걸이와 우산
    cv.rect(296, 120, 352, 128, '#7a5136')
    for (k, col) in ((0, '#c45d5d'), (1, '#e0c66a')):
        x = 304 + k * 26
        cv.rect(x, 128, x + 4, 140, '#c9a24f')
        cv.poly([(x - 8, 140), (x + 14, 140), (x + 20, 260), (x - 14, 260)], col)
    cv.rect(10, 460, 60, 600, '#5a5a66'); cv.rect(10, 460, 60, 466, '#7a7a88')
    cv.line(24, 300, 30, 470, '#3b3c45'); cv.poly([(4, 320), (30, 290), (56, 330), (30, 400)], '#5d8fc4')
    cv.ellipse(22, 286, 34, 300, '#3b3c45')
    # 바닥 (현관 타일)
    cv.rect(0, 600, W, H, '#8a8a96')
    for y in range(600, H, 24):
        cv.hline(0, W, y, '#6e6e7a')
        off = 0 if ((y - 600) // 24) % 2 == 0 else 30
        for x in range(-off, W, 60):
            cv.vline(x, y, y + 24, '#6e6e7a')
    cv.rect(0, 600, W, 604, '#5a5a66')
    # 매트, 신발
    cv.rect(60, 630, 300, 700, '#6e7d5c'); cv.rect(66, 636, 294, 694, '#82926d')
    for x in range(72, 290, 8):
        cv.vline(x, 640, 690, '#6e7d5c')
    for (x, y) in ((100, 650), (150, 656)):
        cv.ellipse(x, y, x + 40, y + 28, '#e8e2d6'); cv.ellipse(x + 4, y + 4, x + 36, y + 16, '#ffffff'); cv.rect(x + 14, y + 8, x + 26, y + 10, '#c45d5d')
    cv.ellipse(220, 648, 268, 680, '#3b2f45'); cv.ellipse(224, 652, 264, 666, '#5a4870')
    save(cv, 'door')


# ───────────────── 11. 화분 ─────────────────
def plant():
    cv = Canvas(W, H)
    wall(cv, 0, 520)
    wainscot(cv, 440, 520)
    floor_persp(cv, 520, H, seed=8)
    # 화분
    cv.dither(90, 664, 290, 690, '#3a2a24')
    cv.poly([(100, 500), (260, 500), (244, 676), (116, 676)], '#c46e4b')
    cv.rect(92, 486, 268, 512, '#d98863'); cv.rect(92, 486, 268, 490, '#eaa07a'); cv.rect(92, 508, 268, 512, '#9c5236')
    cv.poly([(244, 512), (260, 512), (244, 676), (236, 676)], '#9c5236')
    cv.rect(122, 530, 128, 650, '#d98863')
    cv.ellipse(104, 480, 256, 498, '#4a3127')
    # 큰 잎: 줄기 끝에서 바깥으로 뻗은 뾰족한 잎. 가장자리 진한 선, 가운데 잎맥.
    def leaf(sx, sy, tx, ty, length, width, col, seed):
        Rl = random.Random(seed)
        dx, dy = tx - sx, ty - sy
        n = math.hypot(dx, dy); ux, uy = dx / n, dy / n
        px_, py_ = -uy, ux
        cv.line(sx, sy, tx, ty, '#2f5e44'); cv.line(sx + 1, sy, tx + 1, ty, '#3c6e50')
        left, right = [], []
        steps = 24
        for i in range(steps + 1):
            t = i / steps
            w = math.sin(math.pi * min(1, t * 1.15)) * width * (1 - 0.25 * t)
            cx_, cy_ = tx + ux * length * t, ty + uy * length * t
            left.append((cx_ + px_ * w, cy_ + py_ * w))
            right.append((cx_ - px_ * w, cy_ - py_ * w))
        outline = left + right[::-1]
        cv.poly([(int(x), int(y)) for x, y in outline], '#2f5e44')
        inner = []
        for (x, y), (x2, y2) in zip(left, right):
            inner.append((x * 0.88 + x2 * 0.12, y * 0.88 + y2 * 0.12))
        inner2 = []
        for (x, y), (x2, y2) in zip(right, left):
            inner2.append((x * 0.88 + x2 * 0.12, y * 0.88 + y2 * 0.12))
        cv.poly([(int(x), int(y)) for x, y in inner + inner2[::-1]], col)
        # 잎맥
        cv.line(int(tx), int(ty), int(tx + ux * length * 0.95), int(ty + uy * length * 0.95), '#2f5e44')
        for k in range(1, 6):
            t = k / 6
            cx_, cy_ = tx + ux * length * t, ty + uy * length * t
            w = math.sin(math.pi * t) * width * 0.8
            for sgn in (1, -1):
                ex = cx_ + px_ * w * sgn + ux * w * 0.4; ey = cy_ + py_ * w * sgn + uy * w * 0.4
                cv.line(int(cx_), int(cy_), int(ex), int(ey), '#3c7a55')
        # 빛 받는 쪽
        for k in range(2, 10):
            t = k / 12
            cx_, cy_ = tx + ux * length * t, ty + uy * length * t
            w = math.sin(math.pi * t) * width * 0.45
            cv.px(int(cx_ + px_ * w), int(cy_ + py_ * w), '#a8dcaa')
    R = random.Random(5)
    stem = (180, 486)
    spec = [(-150, 330, 90, 34), (-120, 220, 100, 38), (-40, 150, 110, 40), (40, 120, 110, 40), (120, 200, 104, 38),
            (150, 320, 90, 34), (-80, 380, 70, 28), (90, 390, 70, 28), (0, 260, 96, 36)]
    for i, (ox, oy, ln, wd) in enumerate(spec):
        tx, ty = stem[0] + ox * 0.55, oy + 40
        col = R.choice(['#47805a', '#5f9e6e', '#6fb37d'])
        leaf(stem[0], stem[1], int(tx), int(ty), ln, wd, col, i)
    # 물뿌리개 (왼쪽 아래)
    cv.rect(20, 560, 80, 620, '#7cc4b8'); cv.rect(20, 560, 80, 564, '#a6dcd2'); cv.rect(76, 560, 80, 620, '#5a9a90')
    cv.poly([(80, 590), (130, 556), (134, 562), (80, 600)], '#7cc4b8'); cv.rect(126, 550, 140, 560, '#5a9a90')
    cv.rect(30, 540, 70, 546, '#5a9a90'); cv.rect(30, 540, 34, 562, '#5a9a90'); cv.rect(66, 540, 70, 562, '#5a9a90')
    save(cv, 'plant')


for f in (desk, window, coffee, guitar, shelf, cat, bed, radio, lamp, door, plant):
    f()
print('ok')
