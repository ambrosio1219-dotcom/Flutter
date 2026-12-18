"""원룸 배경 (360x720). 창문 유리와 모니터 화면은 비워 두고 게임에서 그린다."""
import random, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pix import Canvas, hexc

W, H = 360, 720
R = random.Random(7)
cv = Canvas(W, H)

# ---------- 벽 ----------
WALL, WALL_D, WALL_L = '#76657f', '#6a5a73', '#82718a'
cv.rect(0, 0, W, 252, WALL)
for x in range(0, W, 14):
    cv.rect(x, 16, x + 1, 236, WALL_D)
    cv.dither(x + 1, 16, x + 3, 236, WALL_L, density=2)
cv.rect(0, 0, W, 12, '#3f3346')       # 천장 그늘
cv.rect(0, 12, W, 16, '#54455d')
cv.dither(0, 16, W, 22, '#54455d')
# 아래 징두리 판자
cv.rect(0, 206, W, 244, '#7c5644')
for x in range(0, W, 30):
    cv.rect(x, 206, x + 1, 244, '#5e3f32')
    cv.rect(x + 1, 206, x + 2, 244, '#93674f')
cv.rect(0, 204, W, 207, '#a37356')
cv.rect(0, 244, W, 252, '#5a3c2f')     # 걸레받이
cv.rect(0, 244, W, 245, '#8a5e47')

# ---------- 바닥 ----------
FL = ['#8c6046', '#94674c', '#875c43']
y = 252
row = 0
while y < H:
    h = 16
    base = FL[row % 3]
    cv.rect(0, y, W, y + h, base)
    cv.rect(0, y, W, y + 1, '#5b3a2a')
    cv.rect(0, y + 1, W, y + 2, '#a57455')
    x = -R.randint(0, 60)
    while x < W:
        L = R.randint(70, 130)
        cv.rect(x + L, y, x + L + 1, y + h, '#5b3a2a')
        cv.rect(x + L + 1, y + 1, x + L + 2, y + h, '#a07052')
        for _ in range(2):
            gy = y + R.randint(4, h - 3); gx = x + R.randint(4, max(5, L - 30))
            cv.hline(max(0, gx), min(W, gx + R.randint(10, 26)), gy, '#7e543d')
        x += L + 1
    y += h
    row += 1
# 벽 아래 그늘
cv.dither(0, 252, W, 258, '#4a3127')
cv.dither(0, 258, W, 262, '#4a3127', density=4)
cv.dither(236, 284, 354, 292, '#3a2a24')

# ---------- 창문 ----------
FR, FR_L, FR_D, FR_DD = '#e6dac2', '#f4ecdb', '#c4b497', '#9a8a70'
cv.rect(36, 52, 178, 200, FR)
cv.rect(36, 52, 178, 54, FR_L); cv.rect(36, 52, 38, 200, FR_L)
cv.rect(176, 52, 178, 200, FR_D); cv.rect(36, 198, 178, 200, FR_D)
# 유리 (투명)
cv.d.rectangle([42, 58, 171, 193], fill=(0, 0, 0, 0))
# 창살
cv.rect(105, 58, 109, 194, FR); cv.rect(108, 58, 109, 194, FR_D); cv.rect(105, 58, 106, 194, FR_L)
cv.rect(42, 124, 172, 128, FR); cv.rect(42, 127, 172, 128, FR_D); cv.rect(42, 124, 172, 125, FR_L)
# 유리 안쪽 그림자
cv.rect(42, 58, 172, 59, FR_DD); cv.rect(42, 58, 43, 194, FR_DD)
# 창턱
cv.rect(30, 196, 184, 206, '#d8cab0')
cv.rect(30, 196, 184, 198, '#f1e8d6')
cv.rect(30, 204, 184, 206, '#9c8b6f')
cv.dither(34, 206, 180, 209, '#4b3e52')
# 커튼봉, 커튼
cv.rect(18, 42, 198, 45, '#4a3a33'); cv.rect(16, 41, 20, 46, '#c79a54'); cv.rect(196, 41, 200, 46, '#c79a54')
def curtain(x0, x1, flip):
    for y in range(45, 214):
        sway = 1 if (y // 40) % 2 else 0
        for x in range(x0, x1):
            k = (x - x0) % 6
            col = '#e3cfc3' if k in (1, 2) else ('#cdb1a6' if k in (4,) else '#d8c0b5')
            if k == 5: col = '#b8988f'
            cv.px(x + (sway if flip else -sway), y, col)
    for x in range(x0 - 1, x1 + 1):
        cv.px(x, 213, '#a88a80')
curtain(22, 40, False)
curtain(174, 194, True)
cv.rect(20, 130, 44, 134, '#9e7550'); cv.rect(170, 130, 196, 134, '#9e7550')  # 끈

# ---------- 포스터 ----------
cv.rect(200, 66, 232, 112, '#2f3b4d')
cv.rect(200, 66, 232, 67, '#465a73'); cv.rect(231, 66, 232, 112, '#1f2734'); cv.rect(200, 111, 232, 112, '#1f2734')
for i, (yy, ww, col) in enumerate([(74, 18, '#8fd3c8'), (80, 12, '#f2c879'), (86, 20, '#e58a8a'), (92, 10, '#8fd3c8'), (98, 16, '#b9a4e3')]):
    cv.rect(205 + (i % 2) * 4, yy, 205 + (i % 2) * 4 + ww, yy + 2, col)
cv.rect(214, 62, 218, 66, '#d24b4b')  # 압정

# ---------- 오른쪽 벽 선반 ----------
def shelf(y, x0=240, x1=346):
    cv.rect(x0, y, x1, y + 5, '#a67452'); cv.rect(x0, y, x1, y + 1, '#c08a62'); cv.rect(x0, y + 4, x1, y + 5, '#6e4a36')
    cv.dither(x0 + 2, y + 5, x1 - 2, y + 8, '#4b3e52')
    for bx in (x0 + 8, x1 - 12):
        cv.rect(bx, y + 5, bx + 3, y + 12, '#5a5a66')
shelf(80); shelf(132)
BOOKS = ['#c45d5d', '#d99a4e', '#5d8fc4', '#6fae7d', '#9a7cc4', '#e0c66a', '#4f6d8f', '#c47a9a', '#e8e1d0']
def books(x0, x1, ybase, maxh=22):
    x = x0
    while x < x1 - 4:
        w = R.choice([4, 5, 5, 6, 7])
        h = R.randint(maxh - 8, maxh)
        col = R.choice(BOOKS)
        if R.random() < 0.12 and x + 12 < x1:
            # 눕힌 책 더미
            for k in range(3):
                c2 = R.choice(BOOKS)
                cv.rect(x, ybase - 5 * (k + 1), x + 14, ybase - 5 * k, c2)
                cv.rect(x, ybase - 5 * (k + 1), x + 14, ybase - 5 * (k + 1) + 1, '#ffffff40')
            x += 16
            continue
        cv.rect(x, ybase - h, x + w, ybase, col)
        cv.rect(x, ybase - h, x + 1, ybase, '#ffffff30')
        cv.rect(x + w - 1, ybase - h, x + w, ybase, '#00000040')
        cv.rect(x + 1, ybase - h + 3, x + w - 1, ybase - h + 4, '#f5e9c8')
        x += w + (1 if R.random() < 0.3 else 0)
books(244, 300, 80)
# 작은 화분 (위 선반)
cv.rect(310, 70, 324, 80, '#c46e4b'); cv.rect(310, 70, 324, 72, '#d98863'); cv.rect(323, 70, 324, 80, '#9c5236')
for (ex, ey, ew, eh, col) in [(305, 58, 10, 8, '#5f9e6e'), (314, 54, 10, 10, '#6fb37d'), (320, 60, 10, 8, '#47805a'), (310, 62, 8, 8, '#47805a')]:
    cv.ellipse(ex, ey, ex + ew, ey + eh, col)
cv.rect(330, 66, 340, 80, '#e8e1d0'); cv.rect(330, 66, 340, 68, '#ffffff'); cv.rect(332, 70, 338, 72, '#6fae7d')  # 작은 액자
books(246, 290, 132, 18)
# 고양이 피규어, 작은 지구본
cv.ellipse(300, 118, 312, 132, '#3d3a46'); cv.rect(301, 116, 304, 120, '#3d3a46'); cv.rect(308, 116, 311, 120, '#3d3a46')
cv.px(304, 123, '#f2c879'); cv.px(308, 123, '#f2c879')
cv.ellipse(320, 112, 336, 128, '#5d8fc4'); cv.ellipse(323, 115, 330, 121, '#6fae7d'); cv.rect(326, 128, 330, 132, '#8a8a96')

# ---------- 부엌 조리대 ----------
CT, CT_L, CT_D = '#d9cdb8', '#ece3d3', '#b3a68f'
cv.rect(238, 218, 354, 238, CT); cv.rect(238, 218, 354, 220, CT_L); cv.rect(238, 236, 354, 238, CT_D)
cv.rect(240, 238, 352, 282, '#7e8f87')
cv.rect(240, 238, 352, 240, '#5f6e67')
for dx in (240, 278, 316):
    cv.rect(dx + 2, 242, dx + 36, 278, '#8ea097'); cv.rect(dx + 2, 242, dx + 36, 243, '#a6b6ad'); cv.rect(dx + 35, 242, dx + 36, 278, '#6c7c75')
    cv.rect(dx + 16, 256, dx + 22, 258, '#d9c48f')
cv.rect(240, 280, 352, 284, '#4d5853')
# 커피 머신
cv.rect(250, 172, 284, 220, '#3b3c45'); cv.rect(250, 172, 284, 175, '#565866'); cv.rect(282, 172, 284, 220, '#2b2c33')
cv.rect(254, 178, 280, 186, '#26272d'); cv.px(257, 181, '#ff6b6b'); cv.px(260, 181, '#7dd3a8')
cv.rect(256, 190, 278, 194, '#2b2c33')
cv.rect(258, 200, 276, 218, '#a7d4e0'); cv.rect(258, 200, 276, 202, '#d6eef4'); cv.rect(258, 210, 276, 218, '#6b3f2a'); cv.rect(275, 200, 276, 218, '#7fb0bd')
cv.rect(276, 204, 280, 212, '#3b3c45')
# 주전자, 병
cv.ellipse(294, 196, 318, 220, '#e1856b'); cv.ellipse(296, 198, 308, 206, '#f0a48c'); cv.rect(302, 192, 310, 196, '#3b3c45'); cv.rect(316, 202, 322, 206, '#c9694f')
cv.rect(326, 200, 340, 220, '#efe6d2'); cv.rect(326, 200, 340, 204, '#b78a58'); cv.rect(328, 208, 338, 218, '#e6c79a')
cv.rect(343, 206, 350, 220, '#8fbf9f'); cv.rect(344, 202, 349, 206, '#8fbf9f')

# ---------- 기타 ----------
def guitar(cx, top):
    cv.rect(cx - 2, top, cx + 3, top + 10, '#3e2a22')  # 헤드
    for k in range(3):
        cv.px(cx - 3, top + 2 + k * 3, '#d9c9a0'); cv.px(cx + 3, top + 2 + k * 3, '#d9c9a0')
    cv.rect(cx - 1, top + 10, cx + 2, top + 46, '#5a3a2c'); cv.rect(cx - 1, top + 10, cx, top + 46, '#7a5240')
    for k in range(6):
        cv.px(cx, top + 14 + k * 5, '#d9c9a0')
    cv.ellipse(cx - 9, top + 40, cx + 10, top + 60, '#c9772f')
    cv.ellipse(cx - 12, top + 54, cx + 13, top + 82, '#c9772f')
    cv.ellipse(cx - 7, top + 44, cx + 8, top + 58, '#e09a4a')
    cv.ellipse(cx - 9, top + 58, cx + 10, top + 78, '#e09a4a')
    cv.ellipse(cx - 4, top + 50, cx + 5, top + 70, '#f2c27a')
    cv.ellipse(cx - 4, top + 56, cx + 5, top + 64, '#2a1a14')
    cv.rect(cx - 6, top + 70, cx + 7, top + 73, '#3e2a22')
    cv.rect(cx, top + 10, cx + 1, top + 72, '#f3ead6')
import os
if not os.environ.get('NO_GUITAR'):  # 기타를 치는 동안 쓸 '기타 없는 벽' 조각을 만들 때는 빼고 그린다
    guitar(222, 196)
    cv.line(210, 288, 218, 268, '#2f2f38'); cv.line(234, 288, 226, 268, '#2f2f38')

# ---------- 책상 ----------
DK, DK_L, DK_D, DK_DD = '#c48f61', '#dcab7a', '#a0704a', '#7a5136'
cv.dither(12, 280, 214, 292, '#3a2a24')
cv.rect(14, 228, 212, 246, DK)
for k in range(5):
    y = R.randint(231, 243); x0 = R.randint(16, 150)
    cv.hline(x0, x0 + R.randint(20, 50), y, DK_L)
cv.rect(14, 228, 212, 229, DK_L)
cv.rect(14, 246, 212, 250, DK_D); cv.rect(14, 249, 212, 250, DK_DD)
# 서랍
cv.rect(14, 250, 64, 282, DK_D); cv.rect(14, 250, 15, 282, DK)
for yy in (252, 262, 272):
    cv.rect(17, yy, 61, yy + 8, DK); cv.rect(17, yy, 61, yy + 1, DK_L); cv.rect(17, yy + 7, 61, yy + 8, DK_DD)
    cv.rect(35, yy + 3, 43, yy + 5, '#e3cf9f')
cv.rect(64, 250, 200, 276, '#3d2c2c')   # 책상 밑 어둠
cv.dither(64, 250, 200, 254, '#2c1f22')
cv.rect(200, 250, 212, 282, DK_D); cv.rect(200, 250, 201, 282, DK); cv.rect(211, 250, 212, 282, DK_DD)
# 모니터
cv.rect(64, 174, 156, 224, '#25252e'); cv.rect(64, 174, 156, 176, '#3a3a47'); cv.rect(154, 174, 156, 224, '#1a1a21')
cv.rect(68, 178, 152, 220, '#0f1420')
cv.rect(104, 224, 116, 232, '#2d2d36'); cv.rect(104, 224, 106, 232, '#3f3f4c')
cv.rect(90, 231, 130, 235, '#2d2d36'); cv.rect(90, 231, 130, 232, '#45455a')
cv.px(150, 221, '#7dd3a8')
# 키보드, 마우스
cv.rect(76, 236, 144, 243, '#e9e4da'); cv.rect(76, 242, 144, 243, '#b5ada0')
for ky in (237, 239):
    for kx in range(78, 142, 4):
        cv.rect(kx, ky, kx + 3, ky + 1, '#cfc7b9')
cv.rect(88, 241, 132, 242, '#cfc7b9')
cv.ellipse(150, 236, 158, 243, '#e9e4da'); cv.px(154, 237, '#b5ada0')
# 머그
cv.rect(30, 222, 42, 236, '#f3ede1'); cv.rect(30, 222, 42, 224, '#ffffff'); cv.rect(41, 222, 42, 236, '#cfc5b3')
cv.rect(42, 226, 46, 232, '#f3ede1'); cv.rect(43, 227, 45, 231, DK)
cv.rect(32, 226, 40, 230, '#e58a8a')
# 책 더미
for k, col in enumerate(['#5d8fc4', '#e0c66a', '#c45d5d']):
    cv.rect(18, 220 - k * 4 + 12, 28, 224 - k * 4 + 12, col)
# 스탠드
cv.rect(170, 236, 188, 240, '#2f2f38'); cv.rect(170, 236, 188, 237, '#4a4a58')
cv.line(178, 236, 172, 212, '#2f2f38'); cv.line(179, 236, 173, 212, '#4a4a58')
cv.line(172, 212, 184, 200, '#2f2f38')
cv.poly([(180, 194), (196, 200), (192, 210), (176, 204)], '#e8c46a')
cv.poly([(180, 194), (196, 200), (195, 202), (180, 196)], '#f6dd94')
cv.rect(184, 206, 190, 208, '#fff3c4')
# 작은 다육이
cv.rect(194, 226, 206, 238, '#e3d7c3'); cv.rect(194, 226, 206, 228, '#f4ecdc')
cv.ellipse(193, 216, 201, 228, '#6fb37d'); cv.ellipse(199, 214, 207, 228, '#5f9e6e'); cv.ellipse(196, 220, 204, 228, '#8ccc95')

# ---------- 러그 ----------
def rug(x0, y0, x1, y1):
    cv.rrect(x0, y0, x1, y1, '#8e4d55', 3)
    cv.rrect(x0 + 3, y0 + 3, x1 - 3, y1 - 3, '#c07272', 2)
    cv.rrect(x0 + 7, y0 + 7, x1 - 7, y1 - 7, '#b06464', 2)
    cv.rect(x0 + 9, y0 + 9, x1 - 9, y1 - 9, '#c47676')
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    for dx in range(x0 + 20, x1 - 16, 24):
        for (oy, s) in ((y0 + 18, 5), (y1 - 18, 5)):
            cv.poly([(dx, oy - s), (dx + s, oy), (dx, oy + s), (dx - s, oy)], '#e2a58e')
            cv.px(dx, oy, '#8e4d55')
    cv.poly([(cx, cy - 22), (cx + 44, cy), (cx, cy + 22), (cx - 44, cy)], '#d98c80')
    cv.poly([(cx, cy - 14), (cx + 28, cy), (cx, cy + 14), (cx - 28, cy)], '#f0c4a8')
    cv.poly([(cx, cy - 6), (cx + 12, cy), (cx, cy + 6), (cx - 12, cy)], '#8e4d55')
    for x in range(x0 + 2, x1 - 2, 3):
        cv.px(x, y0 - 1, '#e8d6c0'); cv.px(x, y1, '#e8d6c0')
rug(80, 384, 280, 492)
# 고양이 방석
cv.dither(150, 452, 214, 458, '#5a2f33')
cv.ellipse(150, 424, 214, 456, '#7a3f4b'); cv.ellipse(154, 426, 210, 452, '#9a5262'); cv.ellipse(160, 430, 204, 448, '#e8d2c0'); cv.ellipse(162, 434, 202, 448, '#d9bfab')

# 기타 방석 (창가)
cv.ellipse(182, 296, 234, 314, '#5d6b8f'); cv.ellipse(184, 296, 232, 310, '#7686ab'); cv.px(208, 303, '#4a5674')

# ---------- 침대 ----------
cv.dither(8, 704, 140, 712, '#3a2a24')
cv.rect(8, 546, 136, 566, '#7a5136'); cv.rect(8, 546, 136, 548, '#a0704a'); cv.rect(8, 564, 136, 566, '#5a3c2b')
for bx in range(16, 132, 12):
    cv.rect(bx, 550, bx + 6, 562, '#8f6142')
cv.rect(10, 566, 134, 706, '#6b4a36')
cv.rect(14, 566, 130, 702, '#efe8dc')
cv.rrect(24, 572, 120, 596, '#f7f3ea', 3); cv.rect(28, 592, 116, 596, '#d9d0c0'); cv.rect(70, 574, 72, 594, '#e3dccd')
BL, BL_L, BL_D = '#4f8a8b', '#6aa6a3', '#3e6f70'
cv.rect(14, 604, 130, 702, BL)
cv.rect(14, 600, 130, 608, '#e8e1d0'); cv.rect(14, 600, 130, 601, '#ffffff'); cv.rect(14, 607, 130, 608, '#c9bfae')
for qy in range(616, 700, 18):
    cv.hline(14, 130, qy, BL_D)
for qx in range(32, 130, 24):
    cv.vline(qx, 608, 702, BL_D)
for qy in range(608, 700, 18):
    for qx in range(14, 130, 24):
        cv.px(qx + 9, qy + 8, BL_L); cv.px(qx + 10, qy + 9, BL_L)
cv.rect(128, 604, 130, 702, BL_D)
cv.rect(10, 702, 134, 708, '#5a3c2b')

# ---------- 화분 ----------
cv.dither(300, 664, 346, 670, '#3a2a24')
cv.rect(306, 632, 340, 666, '#c46e4b'); cv.rect(304, 630, 342, 636, '#d98863'); cv.rect(338, 632, 340, 666, '#9c5236')
cv.rect(310, 640, 312, 660, '#d98863')
for (ex, ey, ew, eh, col) in [(290, 586, 26, 18, '#47805a'), (318, 578, 28, 20, '#47805a'), (300, 568, 24, 22, '#5f9e6e'),
                              (316, 600, 30, 20, '#5f9e6e'), (294, 604, 24, 18, '#6fb37d'), (312, 556, 18, 20, '#6fb37d'),
                              (330, 596, 20, 16, '#2f5e44'), (306, 616, 22, 16, '#47805a')]:
    cv.ellipse(ex, ey, ex + ew, ey + eh, col)
    cv.line(ex + ew // 2, ey + eh // 2, 322, 632, '#2f5e44')
for (lx, ly) in [(300, 574), (322, 584), (306, 610), (334, 602)]:
    cv.px(lx, ly, '#a8dcaa'); cv.px(lx + 1, ly, '#a8dcaa')

# ---------- 현관 매트, 신발 ----------
cv.rect(232, 694, 304, 716, '#6e7d5c'); cv.rect(234, 696, 302, 714, '#82926d')
for x in range(236, 300, 4):
    cv.vline(x, 698, 712, '#6e7d5c')
cv.ellipse(242, 700, 254, 708, '#e8e2d6'); cv.ellipse(256, 702, 268, 710, '#e8e2d6'); cv.px(246, 703, '#c45d5d'); cv.px(260, 705, '#c45d5d')


# ---------- 바닥 소품 ----------
# 빨래 바구니
cv.dither(18, 344, 60, 350, '#3a2a24')
cv.rect(20, 320, 58, 346, '#c9a46a')
for yy in range(322, 346, 4):
    cv.hline(20, 58, yy, '#a8844f')
for xx in range(22, 58, 6):
    cv.vline(xx, 320, 346, '#dcbb85')
cv.rect(18, 316, 60, 322, '#b08d58'); cv.rect(18, 316, 60, 317, '#dcbb85')
cv.ellipse(24, 308, 44, 322, '#6aa6a3'); cv.ellipse(36, 310, 54, 322, '#e8e1d0'); cv.ellipse(30, 312, 40, 320, '#e58a8a')
# 플로어 스탠드
cv.dither(322, 424, 350, 430, '#3a2a24')
cv.ellipse(324, 418, 348, 428, '#2f2f38'); cv.ellipse(326, 418, 346, 425, '#4a4a58')
cv.rect(335, 316, 337, 422, '#2f2f38'); cv.rect(335, 316, 336, 422, '#5a5a68')
cv.poly([(326, 294), (346, 294), (352, 318), (320, 318)], '#efe0bf')
cv.poly([(326, 294), (346, 294), (347, 298), (325, 298)], '#fff4d6')
cv.rect(320, 316, 352, 318, '#d6c39b')
# 작은 협탁
cv.dither(286, 486, 340, 492, '#3a2a24')
cv.rect(311, 452, 315, 486, '#7a5136'); cv.rect(311, 452, 312, 486, '#a0704a')
cv.ellipse(290, 484, 336, 490, '#5a3c2b')
cv.ellipse(288, 440, 338, 458, '#a0704a'); cv.ellipse(288, 438, 338, 454, '#c48f61'); cv.ellipse(294, 440, 330, 450, '#d4a073')
cv.rect(300, 430, 318, 444, '#3b3c45'); cv.rect(300, 430, 318, 432, '#565866'); cv.ellipse(303, 434, 311, 442, '#2b2c33'); cv.px(314, 435, '#ffb36b')
cv.rect(320, 440, 332, 446, '#9a7cc4'); cv.rect(320, 440, 332, 441, '#b9a4e3')
# 슬리퍼
cv.ellipse(146, 684, 156, 700, '#e3b5c4'); cv.ellipse(158, 686, 168, 702, '#e3b5c4')
cv.ellipse(147, 686, 155, 692, '#f6d6df'); cv.ellipse(159, 688, 167, 694, '#f6d6df')

cv.save(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None, 2)
