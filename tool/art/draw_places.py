"""집 밖 장소 세 곳 (카페, 학교, 회사). 캐릭터 눈높이에서 본 장면 360x720.
python3 tool/art/draw_places.py assets/art [미리보기 폴더]
"""
import math, random, sys, os
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pix import Canvas

W, H = 360, 720
OUT_DIR = sys.argv[1]
PREV = sys.argv[2] if len(sys.argv) > 2 else None
HOOD, HOOD_D, HOOD_L, HOOD_DD = '#7ea6d8', '#6189bd', '#a5c4ec', '#4b6e9c'
SKIN, SKIN_D, SKIN_L = '#f3cfb1', '#dfab8b', '#f8e0c8'
OUTL = '#2a2233'
BOOKS = ['#c45d5d', '#d99a4e', '#5d8fc4', '#6fae7d', '#9a7cc4', '#e0c66a', '#4f6d8f', '#c47a9a', '#e8e1d0']


def save(cv, name):
    cv.save(os.path.join(OUT_DIR, f'place_{name}.png'), os.path.join(PREV, f'place_{name}.png') if PREV else None, 2)


def rainy_glass(cv, x0, y0, x1, y1, seed, city=True, trees=False, dusk=True):
    """비 오는 저녁 창밖. 하늘, 건물 불빛, 빗줄기까지 그림으로 그린다."""
    R = random.Random(seed)
    top, bot = ('#3c4a6b', '#7a8aa6') if dusk else ('#7d95b5', '#b9c6d6')
    for y in range(y0, y1):
        t = (y - y0) / max(1, (y1 - y0))
        c = tuple(int(int(top[i:i + 2], 16) * (1 - t) + int(bot[i:i + 2], 16) * t) for i in (1, 3, 5))
        cv.rect(x0, y, x1, y + 1, '#%02x%02x%02x' % c)
    if city:
        x = x0 - 6
        while x < x1:
            w = R.randint(18, 40); h = R.randint(int((y1 - y0) * .25), int((y1 - y0) * .7))
            col = R.choice(['#2f3954', '#36405c', '#29324a'])
            cv.rect(max(x0, x), y1 - h, min(x1, x + w), y1, col)
            for wy in range(y1 - h + 6, y1 - 4, 9):
                for wx in range(x + 4, x + w - 4, 7):
                    if x0 <= wx < x1 - 3 and R.random() < .45:
                        cv.rect(wx, wy, wx + 3, wy + 4, R.choice(['#f6d88a', '#f1c06b', '#fbe7a1', '#9fb4d6']))
            x += w + R.randint(0, 6)
    if trees:
        for k in range(6):
            cx = x0 + R.randint(0, x1 - x0); cy = y1 - R.randint(10, 40); r = R.randint(18, 34)
            cv.ellipse(cx - r, cy - r, cx + r, cy + r, R.choice(['#3f6b52', '#4d7c5f', '#365c47']))
        cv.rect(x0, y1 - 12, x1, y1, '#3a5244')
    # 빗줄기
    for _ in range((x1 - x0) * (y1 - y0) // 260):
        rx = R.randint(x0, x1 - 1); ry = R.randint(y0, y1 - 8); L = R.randint(5, 11)
        for k in range(L):
            if ry + k < y1:
                cv.px(rx, ry + k, '#c9d6ea' if k < L - 2 else '#e6eef9')
    # 유리에 맺힌 물방울
    for _ in range((x1 - x0) // 6):
        dx = R.randint(x0 + 2, x1 - 4); dy = R.randint(y0 + 2, y1 - 6)
        cv.rect(dx, dy, dx + 2, dy + 3, '#dfe8f5'); cv.px(dx, dy, '#ffffff')


def pendant(cv, x, y, col='#3b3240', glow='#fbe7a1'):
    cv.vline(x, 0, y, '#2a2233')
    cv.poly([(x - 16, y + 18), (x + 16, y + 18), (x + 8, y), (x - 8, y)], col)
    cv.rect(x - 16, y + 16, x + 16, y + 18, '#5a4870')
    cv.ellipse(x - 6, y + 14, x + 6, y + 24, glow)
    cv.dither(x - 26, y + 22, x + 26, y + 50, '#fbe7a1', density=4)


def plant_pot(cv, x, y, s=1.0, seed=1):
    R = random.Random(seed)
    w = int(34 * s); h = int(30 * s)
    for _ in range(9):
        lx = x + R.randint(-int(26 * s), int(26 * s)); ly = y - R.randint(int(10 * s), int(60 * s))
        r = R.randint(int(8 * s), int(15 * s))
        cv.ellipse(lx - r, ly - r // 2, lx + r, ly + r // 2 + 4, R.choice(['#47805a', '#5f9e6e', '#6fb37d']))
    cv.rect(x - w // 2, y, x + w // 2, y + h, '#c46e4b'); cv.rect(x - w // 2 - 2, y - 4, x + w // 2 + 2, y + 2, '#d98863')
    cv.rect(x + w // 2 - 4, y, x + w // 2, y + h, '#9c5236')


def hands_on_table(cv, ytop):
    """화면 아래에서 책상 위로 올린 두 팔 (후드)."""
    for (x, flip) in ((46, False), (W - 96, True)):
        cv.rect(x - 4, ytop + 40, x + 54, H, HOOD)
        cv.rect(x - 4, ytop + 40, x, H, HOOD_L); cv.rect(x + 48, ytop + 40, x + 54, H, HOOD_D)
        cv.rect(x - 6, ytop + 30, x + 56, ytop + 44, HOOD_D)
        for k in range(x - 4, x + 54, 4):
            cv.vline(k, ytop + 31, ytop + 43, HOOD_DD)
        cv.ellipse(x + 2, ytop + 4, x + 48, ytop + 36, SKIN)
        cv.rect(x + 4, ytop + 18, x + 46, ytop + 32, SKIN)
        cv.rect((x + 36) if not flip else (x + 4), ytop + 10, (x + 46) if not flip else (x + 14), ytop + 30, SKIN_D)
        cv.hline(x + 8, x + 42, ytop + 4, SKIN_L)


# ───────────────── 카페 ─────────────────
def cafe():
    cv = Canvas(W, H)
    # 벽돌 벽
    cv.rect(0, 0, W, 470, '#9b6a55')
    for y in range(0, 470, 12):
        off = 0 if (y // 12) % 2 == 0 else 14
        cv.hline(0, W, y, '#7e5444')
        for x in range(-off, W, 28):
            cv.vline(x, y, y + 12, '#7e5444')
            if (x * 7 + y) % 5 == 0:
                cv.rect(x + 2, y + 2, x + 12, y + 6, '#a97663')
    # 큰 창 (가운데)
    gx0, gy0, gx1, gy1 = 30, 56, 330, 300
    cv.rect(gx0 - 10, gy0 - 10, gx1 + 10, gy1 + 10, '#3b2f2a')
    rainy_glass(cv, gx0, gy0, gx1, gy1, 11)
    for mx in (130, 230):
        cv.rect(mx - 4, gy0, mx + 4, gy1, '#3b2f2a'); cv.rect(mx - 4, gy0, mx - 2, gy1, '#54443c')
    # 창에 붙은 글씨 (거꾸로 보이는 카페 이름 대신 작은 장식)
    cv.rect(150, 270, 210, 274, '#f1e3c2'); cv.rect(160, 278, 200, 281, '#f1e3c2')
    # 창턱의 화분과 책
    cv.rect(18, gy1 + 10, W - 18, gy1 + 22, '#5e4136'); cv.rect(18, gy1 + 10, W - 18, gy1 + 13, '#7e5a4a')
    plant_pot(cv, 60, gy1 - 18, .8, 3); plant_pot(cv, 300, gy1 - 18, .7, 4)
    R = random.Random(2)
    x = 200
    for k in range(5):
        w = R.randint(8, 12); h = R.randint(26, 36)
        cv.rect(x, gy1 + 10 - h, x + w, gy1 + 10, R.choice(BOOKS)); x += w + 1
    # 매달린 조명
    for px_ in (70, 180, 290):
        pendant(cv, px_, 6)
    # 칠판 메뉴 (왼쪽 아래 벽)
    cv.rect(20, 340, 150, 440, '#6b4a36'); cv.rect(24, 344, 146, 436, '#2f3a34')
    for (yy, ww) in ((356, 70), (372, 92), (388, 60), (404, 84), (420, 50)):
        cv.rect(34, yy, 34 + ww, yy + 3, '#e8e1d0'); cv.rect(120, yy, 136, yy + 3, '#f6d88a')
    cv.rect(34, 348, 70, 351, '#f6d88a')
    # 카운터와 커피 머신 (오른쪽)
    cv.rect(190, 380, W, 470, '#6b4a36'); cv.rect(190, 376, W, 384, '#8f6142'); cv.rect(190, 376, W, 378, '#a0704a')
    cv.rect(220, 320, 300, 378, '#c9ccd4'); cv.rect(220, 320, 300, 326, '#e6e8ee'); cv.rect(294, 320, 300, 378, '#8f939e')
    cv.rect(236, 340, 252, 352, '#3b3c45'); cv.rect(266, 340, 282, 352, '#3b3c45')
    cv.rect(240, 352, 248, 366, '#6b6e78'); cv.rect(270, 352, 278, 366, '#6b6e78')
    cv.rect(236, 366, 252, 376, '#f3ede1'); cv.rect(266, 366, 282, 376, '#f3ede1')
    cv.rect(310, 344, 340, 376, '#e8e1d0'); cv.rect(316, 336, 334, 344, '#c46e4b')
    for k in range(4):
        cv.rect(200 + k * 6, 360, 204 + k * 6, 376, '#f3ede1')
    # 바닥 (바둑판 타일)
    for y in range(470, H, 30):
        for x in range(0, W, 30):
            dark = ((x // 30) + (y // 30)) % 2
            cv.rect(x, y, x + 30, y + 30, '#5b4a44' if dark else '#7a6660')
    # 앞쪽 원목 테이블과 라테, 노트
    ty = 540
    cv.rect(0, ty, W, H, '#b07a52'); cv.rect(0, ty, W, ty + 6, '#cf9a6c'); cv.rect(0, ty + 6, W, ty + 8, '#8f6142')
    for y in range(ty + 20, H, 26):
        cv.hline(0, W, y, '#9c6a46')
    # 라테 잔
    cx, cy = 248, 560
    cv.ellipse(cx - 46, cy + 22, cx + 46, cy + 46, '#e8e1d0')
    cv.rect(cx - 30, cy - 10, cx + 30, cy + 30, '#f3ede1'); cv.ellipse(cx - 30, cy + 18, cx + 30, cy + 40, '#f3ede1')
    cv.rect(cx + 24, cy - 10, cx + 30, cy + 30, '#cfc5b3')
    cv.ellipse(cx - 30, cy - 18, cx + 30, cy - 2, '#e8e1d0'); cv.ellipse(cx - 26, cy - 16, cx + 26, cy - 4, '#b58a5e')
    cv.ellipse(cx - 10, cy - 13, cx + 10, cy - 7, '#f3e6cf'); cv.ellipse(cx - 6, cy - 14, cx + 6, cy - 10, '#f3e6cf')
    cv.rect(cx + 30, cy, cx + 42, cy + 18, '#f3ede1'); cv.rect(cx + 34, cy + 4, cx + 38, cy + 14, '#b07a52')
    # 김
    for k in range(3):
        for t in range(14):
            cv.px(cx - 12 + k * 12 + int(3 * math.sin(t / 2 + k)), cy - 22 - t * 2, '#f6eedd')
    # 공책
    cv.poly([(40, 600), (150, 586), (164, 660), (52, 676)], '#f3ede1')
    cv.poly([(40, 600), (150, 586), (152, 594), (42, 608)], '#e8c96a')
    for k in range(5):
        cv.line(54, 620 + k * 10, 150, 606 + k * 10, '#9fb4d6')
    cv.line(70, 625, 120, 618, '#4b6e9c')
    save(cv, 'cafe')


# ───────────────── 학교 (실습실) ─────────────────
def school():
    cv = Canvas(W, H)
    cv.rect(0, 0, W, 460, '#d8d2c2')
    cv.rect(0, 0, W, 30, '#c4bca8'); cv.rect(0, 30, W, 32, '#a89f8a')
    # 칠판
    bx0, by0, bx1, by1 = 24, 60, 236, 220
    cv.rect(bx0 - 8, by0 - 8, bx1 + 8, by1 + 14, '#8f6142'); cv.rect(bx0, by0, bx1, by1, '#2f4a3e')
    cv.dither(bx0, by0, bx1, by1, '#36554a', density=4)
    lines = [(36, 76, 120, '#e8e1d0'), (44, 92, 150, '#f6d88a'), (44, 108, 110, '#e8e1d0'), (52, 124, 130, '#9fd6b4'),
             (52, 140, 90, '#e8e1d0'), (44, 156, 60, '#f6d88a'), (36, 172, 40, '#e8e1d0')]
    for (x, y, w, c) in lines:
        cv.rect(x, y, x + w, y + 3, c)
    cv.rect(170, 150, 220, 200, '#2f4a3e')
    for (a, b) in ((180, 160), (200, 160), (190, 180), (210, 180)):
        cv.rect(a, b, a + 10, b + 8, '#e8e1d0')
    cv.line(185, 168, 195, 180, '#e8e1d0'); cv.line(205, 168, 195, 180, '#e8e1d0'); cv.line(205, 168, 215, 180, '#e8e1d0')
    cv.rect(bx0, by1 + 4, bx1, by1 + 10, '#a0704a')
    cv.rect(60, by1 + 1, 74, by1 + 5, '#f3ede1'); cv.rect(90, by1 + 1, 98, by1 + 5, '#f6d88a')
    # 창 (오른쪽)
    for (wx0, wx1) in ((262, 348),):
        cv.rect(wx0 - 8, 52, wx1 + 6, 300, '#e6e2d6')
        rainy_glass(cv, wx0, 60, wx1, 292, 21, city=False, trees=True)
        cv.rect(wx0 + (wx1 - wx0) // 2 - 3, 60, wx0 + (wx1 - wx0) // 2 + 3, 292, '#e6e2d6')
        cv.rect(wx0, 172, wx1, 178, '#e6e2d6')
    # 시계
    cv.ellipse(120, 4, 146, 30, '#f3ede1'); cv.ellipse(122, 6, 144, 28, '#ffffff')
    cv.vline(133, 10, 18, OUTL); cv.hline(133, 140, 17, OUTL)
    # 게시판
    cv.rect(24, 250, 236, 330, '#c49a6c'); cv.rect(28, 254, 232, 326, '#d8b383')
    for (x, y, c) in ((36, 262, '#f6eedd'), (90, 266, '#f6d88a'), (150, 260, '#9fd6b4'), (196, 270, '#f2a3a0'), (60, 296, '#9fb4d6'), (130, 296, '#f6eedd')):
        cv.rect(x, y, x + 34, y + 24, c); cv.rect(x + 14, y - 2, x + 18, y + 2, '#c45d5d')
        cv.rect(x + 4, y + 8, x + 28, y + 10, '#8a8170')
    # 사물함
    cv.rect(254, 320, W, 460, '#7d93a8')
    for x in range(254, W, 26):
        cv.rect(x, 320, x + 1, 460, '#5f7489'); cv.rect(x + 18, 360, x + 22, 372, '#c9ccd4')
        for k in range(3):
            cv.rect(x + 6, 330 + k * 4, x + 18, 331 + k * 4, '#5f7489')
    # 바닥
    cv.rect(0, 460, W, H, '#b9ad94')
    for y in range(460, H, 22):
        cv.hline(0, W, y, '#a39780')
    # 앞줄 책상들 (뒤통수와 모니터)
    for (x, y, hair) in ((10, 400, '#3b2f45'), (130, 410, '#6b4a36'), (250, 396, '#2a2133')):
        cv.rect(x, y + 26, x + 100, y + 34, '#8c949e'); cv.rect(x + 30, y - 20, x + 70, y + 14, '#3b3c45')
        cv.rect(x + 33, y - 17, x + 67, y + 10, '#5d8fc4'); cv.rect(x + 46, y + 14, x + 54, y + 26, '#6b6e78')
        cv.ellipse(x + 30, y + 30, x + 70, y + 70, hair); cv.rect(x + 22, y + 56, x + 78, y + 90, '#9fb4d6')
    # 내 책상: 노트북과 교재
    ty = 560
    cv.rect(0, ty, W, H, '#c8bfae'); cv.rect(0, ty, W, ty + 5, '#ddd5c4'); cv.rect(0, ty + 5, W, ty + 7, '#a39780')
    lx0, lx1 = 110, 270
    cv.poly([(lx0, ty - 10), (lx1, ty - 10), (lx1 + 20, ty + 40), (lx0 - 20, ty + 40)], '#c9ccd4')
    cv.poly([(lx0, ty - 10), (lx1, ty - 10), (lx1 + 2, ty - 4), (lx0 - 2, ty - 4)], '#e6e8ee')
    cv.rect(lx0 + 4, ty - 120, lx1 - 4, ty - 10, '#3b3c45'); cv.rect(lx0 + 10, ty - 114, lx1 - 10, ty - 16, '#1d2230')
    for k, (w, c) in enumerate(((60, '#9fd6b4'), (90, '#e8e1d0'), (70, '#f6d88a'), (110, '#9fb4d6'), (50, '#e8e1d0'), (80, '#f2a3a0'))):
        cv.rect(lx0 + 18 + (k % 3) * 6, ty - 104 + k * 14, lx0 + 18 + (k % 3) * 6 + w, ty - 100 + k * 14, c)
    cv.rect(10, ty + 30, 100, ty + 90, '#5d8fc4'); cv.rect(14, ty + 30, 100, ty + 86, '#f3ede1'); cv.rect(10, ty + 30, 16, ty + 90, '#4f6d8f')
    cv.rect(300, ty + 40, 306, ty + 100, '#e0c66a'); cv.rect(300, ty + 36, 306, ty + 40, '#f2a3a0')
    save(cv, 'school')


# ───────────────── 회사 ─────────────────
def office():
    cv = Canvas(W, H)
    cv.rect(0, 0, W, 470, '#c9cfd6')
    # 통유리 창 (도시)
    gx0, gy0, gx1, gy1 = 0, 30, W, 270
    rainy_glass(cv, gx0, gy0, gx1, gy1, 31)
    for mx in range(0, W + 1, 72):
        cv.rect(mx - 3, gy0, mx + 3, gy1, '#5a6270')
    cv.rect(0, gy0 - 6, W, gy0, '#5a6270'); cv.rect(0, gy1, W, gy1 + 6, '#5a6270')
    cv.rect(0, 0, W, gy0 - 6, '#e6e8ee')
    for x in range(20, W, 80):
        cv.rect(x, 8, x + 50, 14, '#ffffff'); cv.dither(x - 6, 14, x + 56, 30, '#ffffff', density=4)
    # 칸반 화이트보드
    cv.rect(24, 290, 200, 400, '#f3f4f6'); cv.rect(24, 290, 200, 294, '#ffffff'); cv.rect(196, 290, 200, 400, '#c9ccd4')
    for k, col in enumerate(('#f6d88a', '#9fd6b4', '#9fb4d6')):
        x = 34 + k * 56
        cv.rect(x, 300, x + 46, 304, '#5a6270')
        for j in range(3 - k + (1 if k == 2 else 0)):
            cv.rect(x + 2, 310 + j * 24, x + 40, 330 + j * 24, col); cv.rect(x + 6, 316 + j * 24, x + 32, 318 + j * 24, '#8a8170')
    # 화분
    plant_pot(cv, 236, 420, 1.2, 9)
    # 뒷줄 자리 (동료 모니터 두 대씩)
    cv.rect(0, 430, W, 470, '#e6e8ee'); cv.rect(0, 430, W, 433, '#ffffff')
    for x in (20, 140, 260):
        for k in range(2):
            mx = x + k * 42
            cv.rect(mx, 380, mx + 38, 410, '#3b3c45'); cv.rect(mx + 3, 383, mx + 35, 407, '#2e3b55' if k else '#5d8fc4')
            cv.rect(mx + 16, 410, mx + 22, 430, '#6b6e78')
    cv.ellipse(150, 400, 186, 436, '#6b4a36'); cv.rect(144, 426, 192, 470, '#f3ede1')
    # 바닥 카펫
    cv.rect(0, 470, W, H, '#6e7787')
    cv.dither(0, 470, W, H, '#646d7c', density=2)
    # 내 책상, 모니터 두 대, 커피, 사원증
    ty = 556
    cv.rect(0, ty, W, H, '#e6e2d6'); cv.rect(0, ty, W, ty + 5, '#f4f1ea'); cv.rect(0, ty + 5, W, ty + 7, '#b9b4a6')
    for (x0, x1, scr) in ((24, 172, '#1d2230'), (188, 336, '#1d2230')):
        cv.rect(x0, ty - 150, x1, ty - 40, '#2a2b33'); cv.rect(x0 + 5, ty - 145, x1 - 5, ty - 45, scr)
        cv.rect((x0 + x1) // 2 - 6, ty - 40, (x0 + x1) // 2 + 6, ty - 8, '#6b6e78'); cv.rect((x0 + x1) // 2 - 26, ty - 8, (x0 + x1) // 2 + 26, ty - 2, '#6b6e78')
    R = random.Random(4)
    for k in range(7):
        w = R.randint(30, 100)
        cv.rect(34 + (k % 3) * 6, ty - 136 + k * 12, 34 + (k % 3) * 6 + w, ty - 132 + k * 12, R.choice(['#9fd6b4', '#e8e1d0', '#f6d88a', '#9fb4d6', '#f2a3a0']))
    cv.rect(198, ty - 136, 326, ty - 120, '#2f3a54')
    for k in range(4):
        cv.rect(206, ty - 110 + k * 16, 206 + 30 + k * 18, ty - 100 + k * 16, '#5d8fc4' if k % 2 else '#6fae7d')
    # 키보드
    cv.rect(100, ty + 30, 260, ty + 64, '#3b3c45'); cv.rect(100, ty + 30, 260, ty + 33, '#55566a')
    for r in range(3):
        for c in range(14):
            cv.rect(106 + c * 11, ty + 37 + r * 9, 114 + c * 11, ty + 43 + r * 9, '#55566a')
    # 머그와 사원증
    cv.rect(286, ty + 20, 320, ty + 62, '#f3ede1'); cv.rect(316, ty + 30, 328, ty + 50, '#f3ede1'); cv.rect(286, ty + 20, 320, ty + 26, '#7ea6d8')
    cv.rect(22, ty + 40, 70, ty + 104, '#f3f4f6'); cv.rect(22, ty + 40, 70, ty + 52, '#5d8fc4'); cv.rect(34, ty + 58, 58, ty + 82, SKIN)
    cv.rect(34, ty + 56, 58, ty + 64, '#3b2f45'); cv.rect(30, ty + 88, 62, ty + 92, '#8a8170')
    cv.line(46, ty + 40, 60, ty - 4, '#c45d5d')
    save(cv, 'office')


for f in (cafe, school, office):
    f()
print('ok')
