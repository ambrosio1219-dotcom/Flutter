"""주인공·고양이 스프라이트 시트."""
import sys, json
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pix import Canvas
from PIL import Image

OUT = '#2a2233'
HAIR, HAIR_L, HAIR_D = '#3b2f45', '#5a4870', '#2a2133'
SKIN, SKIN_D, BLUSH = '#f3cfb1', '#dfab8b', '#f2a3a0'
HOOD, HOOD_D, HOOD_L, HOOD_DD = '#7ea6d8', '#6189bd', '#a5c4ec', '#4b6e9c'
PANTS, PANTS_D, PANTS_L = '#454866', '#34364f', '#585c80'
SHOE, SHOE_D = '#f0ebe2', '#bfb6a8'
FW, FH = 28, 60

def head_front(cv, ox, oy, blink=False):
    # 머리 모양
    cv.ellipse(ox + 4, oy + 1, ox + 24, oy + 21, HAIR)
    cv.rect(ox + 6, oy + 8, ox + 22, oy + 20, SKIN)
    cv.ellipse(ox + 6, oy + 6, ox + 22, oy + 22, SKIN)
    cv.rect(ox + 7, oy + 19, ox + 21, oy + 21, SKIN)
    # 앞머리
    cv.rect(ox + 5, oy + 4, ox + 23, oy + 9, HAIR)
    for (x, y) in [(7, 9), (8, 9), (8, 10), (12, 9), (13, 9), (17, 9), (18, 9), (18, 10), (21, 9), (21, 10), (21, 11), (6, 9), (6, 10), (6, 11), (6, 12)]:
        cv.px(ox + x, oy + y, HAIR)
    cv.rect(ox + 5, oy + 9, ox + 7, oy + 17, HAIR); cv.rect(ox + 21, oy + 9, ox + 23, oy + 17, HAIR)
    cv.hline(ox + 8, ox + 15, oy + 3, HAIR_L); cv.hline(ox + 9, ox + 13, oy + 4, HAIR_L); cv.px(ox + 16, oy + 4, HAIR_L)
    cv.rect(ox + 20, oy + 5, ox + 23, oy + 9, HAIR_D)
    # 눈
    if blink:
        cv.hline(ox + 9, ox + 12, oy + 14, OUT); cv.hline(ox + 16, ox + 19, oy + 14, OUT)
    else:
        cv.rect(ox + 10, oy + 12, ox + 12, oy + 15, OUT); cv.rect(ox + 16, oy + 12, ox + 18, oy + 15, OUT)
        cv.px(ox + 10, oy + 12, '#ffffff'); cv.px(ox + 16, oy + 12, '#ffffff')
    cv.px(ox + 8, oy + 16, BLUSH); cv.px(ox + 9, oy + 16, BLUSH); cv.px(ox + 19, oy + 16, BLUSH); cv.px(ox + 20, oy + 16, BLUSH)
    cv.hline(ox + 13, ox + 15, oy + 17, '#c77d72')
    cv.rect(ox + 19, oy + 17, ox + 21, oy + 21, SKIN_D)

def head_side(cv, ox, oy, blink=False):
    cv.ellipse(ox + 5, oy + 1, ox + 24, oy + 21, HAIR)
    cv.ellipse(ox + 10, oy + 6, ox + 25, oy + 22, SKIN)
    cv.rect(ox + 12, oy + 18, ox + 22, oy + 21, SKIN)
    cv.px(ox + 25, oy + 14, SKIN); cv.px(ox + 25, oy + 15, SKIN)
    cv.rect(ox + 9, oy + 3, ox + 25, oy + 9, HAIR)
    cv.px(ox + 23, oy + 9, HAIR); cv.px(ox + 24, oy + 9, HAIR); cv.px(ox + 24, oy + 10, HAIR); cv.px(ox + 18, oy + 9, HAIR)
    cv.rect(ox + 5, oy + 6, ox + 13, oy + 19, HAIR)
    cv.hline(ox + 10, ox + 17, oy + 3, HAIR_L); cv.hline(ox + 9, ox + 12, oy + 4, HAIR_L)
    cv.rect(ox + 12, oy + 11, ox + 15, oy + 15, SKIN_D); cv.px(ox + 13, oy + 12, SKIN)  # 귀
    if blink:
        cv.hline(ox + 19, ox + 22, oy + 14, OUT)
    else:
        cv.rect(ox + 20, oy + 12, ox + 22, oy + 15, OUT); cv.px(ox + 21, oy + 12, '#ffffff')
    cv.px(ox + 21, oy + 17, BLUSH); cv.px(ox + 22, oy + 17, BLUSH)
    cv.px(ox + 23, oy + 18, '#c77d72')

def head_back(cv, ox, oy):
    cv.ellipse(ox + 4, oy + 1, ox + 24, oy + 21, HAIR)
    cv.rect(ox + 6, oy + 12, ox + 22, oy + 21, HAIR)
    cv.hline(ox + 8, ox + 16, oy + 3, HAIR_L); cv.hline(ox + 7, ox + 12, oy + 4, HAIR_L)
    cv.rect(ox + 20, oy + 6, ox + 23, oy + 20, HAIR_D)
    for x in (9, 13, 17):
        cv.vline(ox + x, oy + 14, oy + 21, HAIR_D)
    cv.rect(ox + 11, oy + 20, ox + 17, oy + 22, SKIN_D)

def torso_front(cv, ox, oy, breathe=0):
    y = oy + breathe
    cv.rrect(ox + 6, y + 21, ox + 22, y + 44, HOOD, 2)
    cv.rect(ox + 8, y + 20, ox + 20, y + 24, HOOD_L)       # 후드 깃
    cv.rect(ox + 11, y + 21, ox + 17, y + 23, SKIN_D)
    cv.vline(ox + 12, y + 24, y + 30, '#f4f0e6'); cv.vline(ox + 16, y + 24, y + 29, '#f4f0e6')
    cv.rect(ox + 9, y + 33, ox + 19, y + 40, HOOD_D); cv.hline(ox + 9, ox + 19, y + 33, HOOD_DD)   # 주머니
    cv.rect(ox + 19, y + 22, ox + 22, y + 44, HOOD_D)
    cv.vline(ox + 7, y + 23, y + 42, HOOD_L)
    # 팔
    cv.rrect(ox + 2, y + 23, ox + 7, y + 41, HOOD, 1); cv.vline(ox + 2, y + 25, y + 40, HOOD_L)
    cv.rrect(ox + 21, y + 23, ox + 26, y + 41, HOOD_D, 1)
    cv.rect(ox + 2, y + 39, ox + 7, y + 41, HOOD_DD); cv.rect(ox + 21, y + 39, ox + 26, y + 41, HOOD_DD)
    cv.rect(ox + 3, y + 41, ox + 7, y + 44, SKIN); cv.rect(ox + 21, y + 41, ox + 25, y + 44, SKIN_D)
    cv.rect(ox + 6, y + 42, ox + 22, y + 44, HOOD_DD)

def legs_front(cv, ox, oy):
    cv.rect(ox + 8, oy + 44, ox + 13, oy + 55, PANTS); cv.rect(ox + 15, oy + 44, ox + 20, oy + 55, PANTS_D)
    cv.rect(ox + 8, oy + 44, ox + 20, oy + 47, PANTS)
    cv.vline(ox + 8, oy + 45, oy + 55, PANTS_L)
    cv.rect(ox + 7, oy + 55, ox + 13, oy + 59, SHOE); cv.rect(ox + 15, oy + 55, ox + 21, oy + 59, SHOE)
    cv.hline(ox + 7, ox + 13, oy + 58, SHOE_D); cv.hline(ox + 15, ox + 21, oy + 58, SHOE_D)

def walk_side(cv, ox, oy, phase):
    """phase 0..3: 0/2 다리 벌림, 1/3 모음. 몸통 위아래 1px."""
    bob = 0 if phase in (0, 2) else -1
    y = oy + bob
    # 뒤쪽 다리/팔 먼저
    leg = [(-4, 4), (0, 0), (4, -4), (0, 0)][phase]
    arm = [(3, -3), (0, 0), (-3, 3), (0, 0)][phase]
    def leg_draw(dx, col, colshoe):
        x0 = ox + 11 + dx
        cv.rect(x0, y + 44, x0 + 6, y + 55, col)
        cv.rect(x0 - (1 if dx < 0 else 0), y + 55, x0 + 7, y + 59 - bob, colshoe)
        cv.hline(x0 - (1 if dx < 0 else 0), x0 + 7, y + 58 - bob, SHOE_D)
    leg_draw(leg[1], PANTS_D, SHOE_D)
    cv.rrect(ox + 12 + arm[1], y + 24, ox + 17 + arm[1], y + 40, HOOD_DD, 1)
    # 몸통
    cv.rrect(ox + 8, y + 21, ox + 21, y + 45, HOOD, 2)
    cv.rect(ox + 8, y + 20, ox + 17, y + 24, HOOD_L)
    cv.rect(ox + 18, y + 22, ox + 21, y + 44, HOOD_D)
    cv.rect(ox + 15, y + 33, ox + 21, y + 40, HOOD_D)
    cv.vline(ox + 19, y + 24, y + 30, '#f4f0e6')
    cv.rect(ox + 8, y + 42, ox + 21, y + 45, HOOD_DD)
    leg_draw(leg[0], PANTS, SHOE)
    cv.rect(ox + 11, y + 44, ox + 18, y + 47, PANTS)
    # 앞팔
    ax = ox + 11 + arm[0]
    cv.rrect(ax, y + 23, ax + 6, y + 40, HOOD, 1); cv.vline(ax, y + 25, y + 39, HOOD_L)
    cv.rect(ax, y + 38, ax + 6, y + 40, HOOD_DD)
    cv.rect(ax + 1, y + 40, ax + 5, y + 43, SKIN)
    head_side(cv, ox, y)

def body_back(cv, ox, oy, breathe=0):
    y = oy + breathe
    cv.rrect(ox + 6, y + 21, ox + 22, y + 44, HOOD, 2)
    cv.rrect(ox + 8, y + 19, ox + 20, y + 30, HOOD_D, 2)   # 후드
    cv.rrect(ox + 9, y + 20, ox + 19, y + 28, HOOD_DD, 2)
    cv.vline(ox + 7, y + 23, y + 42, HOOD_L)
    cv.rect(ox + 19, y + 22, ox + 22, y + 44, HOOD_D)
    cv.rrect(ox + 2, y + 23, ox + 7, y + 41, HOOD, 1); cv.vline(ox + 2, y + 25, y + 40, HOOD_L)
    cv.rrect(ox + 21, y + 23, ox + 26, y + 41, HOOD_D, 1)
    cv.rect(ox + 3, y + 41, ox + 7, y + 44, SKIN_D); cv.rect(ox + 21, y + 41, ox + 25, y + 44, SKIN_D)
    cv.rect(ox + 6, y + 42, ox + 22, y + 44, HOOD_DD)

def finish(cv):
    cv.outline(OUT)
    return cv

frames = {}
def add(name, fn):
    cv = Canvas(FW + 2, FH + 2)
    fn(cv, 1, 1)
    frames[name] = finish(cv)

add('idle0', lambda cv, x, y: (legs_front(cv, x, y), torso_front(cv, x, y), head_front(cv, x, y)))
add('idle1', lambda cv, x, y: (legs_front(cv, x, y), torso_front(cv, x, y, 1), head_front(cv, x, y + 1)))
add('blink', lambda cv, x, y: (legs_front(cv, x, y), torso_front(cv, x, y), head_front(cv, x, y, True)))
for p in range(4):
    add(f'walk{p}', lambda cv, x, y, p=p: walk_side(cv, x, y, p))
add('back0', lambda cv, x, y: (legs_front(cv, x, y), body_back(cv, x, y), head_back(cv, x, y)))
add('back1', lambda cv, x, y: (legs_front(cv, x, y), body_back(cv, x, y, 1), head_back(cv, x, y + 1)))

# 책상 앞에 앉아 타자 (등 + 의자) 2프레임
def sit_type(cv, ox, oy, k):
    y = oy + 8
    body_back(cv, ox, y)
    head_back(cv, ox, y + (1 if k else 0))
    # 팔이 앞으로 (어깨만 보임)
frames_sit = []
for k in range(2):
    cv = Canvas(FW + 2, FH + 2)
    sit_type(cv, 1, 1, k)
    # 아래쪽 자르기 (의자 등받이에 가려짐)
    for yy in range(48, FH + 2):
        for xx in range(FW + 2):
            cv.px(xx, yy, (0, 0, 0, 0))
    frames[f'type{k}'] = finish(cv)

# 앉아서 기타 (앞모습, 다리 접음)
def guitar_sit(cv, ox, oy, k):
    y = oy + 10
    # 접은 다리
    cv.rrect(ox + 2, y + 40, ox + 26, y + 50, PANTS, 3)
    cv.rect(ox + 14, y + 41, ox + 26, y + 50, PANTS_D)
    cv.rect(ox + 1, y + 45, ox + 7, y + 50, SHOE); cv.rect(ox + 21, y + 45, ox + 27, y + 50, SHOE)
    torso_front(cv, ox, y - 0)
    head_front(cv, ox, y, blink=(k == 1))
    # 기타 (몸 앞을 가로질러)
    cv.ellipse(ox + 0, y + 33, ox + 13, y + 47, '#c9772f'); cv.ellipse(ox + 8, y + 31, ox + 18, y + 42, '#c9772f')
    cv.ellipse(ox + 2, y + 35, ox + 11, y + 45, '#e09a4a'); cv.ellipse(ox + 9, y + 33, ox + 16, y + 40, '#e09a4a')
    cv.ellipse(ox + 8, y + 36, ox + 12, y + 40, '#2a1a14')
    cv.line(ox + 2, y + 44, ox + 6, y + 46, '#3e2a22')
    cv.line(ox + 15, y + 36, ox + 27, y + 28, '#5a3a2c'); cv.line(ox + 15, y + 37, ox + 27, y + 29, '#7a5240')
    cv.rect(ox + 25, y + 26, ox + 29, y + 30, '#3e2a22')
    # 줄 튕기는 손
    hx = ox + 9 + (1 if k else 0)
    cv.rect(hx, y + 36 + (1 if k else 0), hx + 4, y + 39 + (1 if k else 0), SKIN)
    cv.rect(ox + 20, y + 30, ox + 24, y + 33, SKIN)
for k in range(2):
    cv = Canvas(FW + 4, FH + 2)
    guitar_sit(cv, 1, 1, k)
    frames[f'guitar{k}'] = finish(cv)

# 자는 얼굴 (베개 위)
cv = Canvas(30, 22)
cv.ellipse(3, 2, 25, 20, HAIR); cv.ellipse(6, 7, 22, 21, SKIN); cv.rect(5, 4, 23, 9, HAIR)
cv.rect(5, 9, 7, 15, HAIR); cv.rect(21, 9, 23, 15, HAIR)
cv.hline(9, 12, 14, OUT); cv.hline(16, 19, 14, OUT)
cv.px(8, 16, BLUSH); cv.px(20, 16, BLUSH)
frames['sleep'] = finish(cv)

# 의자 (등받이 보임)
cv = Canvas(34, 50)
cv.rect(15, 30, 19, 42, '#2f2f38')
cv.ellipse(3, 40, 31, 48, '#2f2f38'); cv.px(5, 45, '#4a4a58'); cv.px(29, 45, '#4a4a58'); cv.px(17, 47, '#4a4a58')
cv.rrect(5, 26, 29, 33, '#3d3f52', 2)
cv.rrect(6, 2, 28, 28, '#4c4f69', 3); cv.rrect(8, 4, 26, 25, '#5d617f', 2)
cv.vline(8, 6, 23, '#7378a0')
frames['chair'] = finish(cv)

# ---------- 고양이 ----------
C, C_L, C_D, C_W = '#4a4552', '#625c6d', '#36323d', '#f1ece4'
def cat_loaf(cv, k):
    cv.ellipse(2, 8 - k, 28, 22, C)
    cv.ellipse(4, 9 - k, 24, 18, C_L)
    cv.ellipse(18, 4, 32, 18, C)
    cv.poly([(19, 7), (21, 1), (24, 6)], C); cv.poly([(26, 6), (29, 1), (31, 7)], C)
    cv.px(21, 4, '#e8a0a8'); cv.px(29, 4, '#e8a0a8')
    cv.ellipse(21, 12, 31, 18, C_W)
    cv.hline(22, 24, 11, OUT); cv.hline(27, 29, 11, OUT)
    cv.px(25, 13, '#e8a0a8')
    # 꼬리
    cv.ellipse(0, 16, 14, 22, C_D)
def cat_sit(cv, k):
    cv.ellipse(6, 10, 24, 30, C)
    cv.ellipse(8, 12, 18, 26, C_L)
    cv.ellipse(9, 0, 25, 14, C)
    cv.poly([(10, 3), (11, -3), (15, 2)], C); cv.poly([(19, 2), (23, -3), (24, 3)], C)
    cv.px(12, 0, '#e8a0a8'); cv.px(22, 0, '#e8a0a8')
    cv.ellipse(12, 7, 22, 13, C_W)
    cv.rect(13, 5, 15, 8, '#e8c06a'); cv.rect(19, 5, 21, 8, '#e8c06a'); cv.px(14, 6, OUT); cv.px(20, 6, OUT)
    cv.px(17, 9, '#e8a0a8')
    cv.rect(10, 26, 14, 30, C_W); cv.rect(16, 26, 20, 30, C_W)
    tail = [(24, 26), (28, 24), (30, 19)] if k == 0 else [(24, 26), (29, 26), (32, 23)]
    for (tx, ty) in tail:
        cv.ellipse(tx - 2, ty - 2, tx + 3, ty + 3, C_D)
for k in range(2):
    cv = Canvas(36, 26); cat_loaf(cv, k); frames[f'cat_loaf{k}'] = finish(cv)
for k in range(2):
    cv = Canvas(36, 34)
    tmp = Canvas(36, 34)
    cat_sit(tmp, k)
    cv.paste(tmp, 0, 3)
    frames[f'cat_sit{k}'] = finish(cv)

# ---------- 시트로 묶기 ----------
pad = 2
x = 0
sheet_h = max(f.h for f in frames.values())
sheet_w = sum(f.w + pad for f in frames.values())
sheet = Image.new('RGBA', (sheet_w, sheet_h), (0, 0, 0, 0))
meta = {}
for name, f in frames.items():
    sheet.alpha_composite(f.img, (x, 0))
    meta[name] = [x, 0, f.w, f.h]
    x += f.w + pad
sheet.save(sys.argv[1])
json.dump(meta, open(sys.argv[2], 'w'), indent=1)
if len(sys.argv) > 3:
    sheet.resize((sheet_w * 4, sheet_h * 4), Image.NEAREST).save(sys.argv[3])
