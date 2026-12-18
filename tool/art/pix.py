"""작은 픽셀 그림 도구. 앤티에일리어싱 없이 그린다."""
from PIL import Image, ImageDraw

def hexc(h, a=255):
    h = h.lstrip('#')
    if len(h) == 8:
        a = int(h[6:8], 16)
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def c(self, col):
        return hexc(col) if isinstance(col, str) else col

    def rect(self, x0, y0, x1, y1, col):
        """x1, y1 포함하지 않음."""
        if x1 <= x0 or y1 <= y0:
            return
        c = self.c(col)
        if 0 < c[3] < 255:
            # 반투명은 아래 색과 섞는다
            for y in range(max(0, y0), min(self.h, y1)):
                for x in range(max(0, x0), min(self.w, x1)):
                    b = self.img.getpixel((x, y))
                    if b[3] == 0:
                        continue
                    t = c[3] / 255
                    self.img.putpixel((x, y), tuple(int(b[i] * (1 - t) + c[i] * t) for i in range(3)) + (b[3],))
            return
        self.d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=self.c(col))

    def px(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), self.c(col))

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.img.getpixel((x, y))
        return (0, 0, 0, 0)

    def hline(self, x0, x1, y, col):
        self.rect(x0, y, x1, y + 1, col)

    def vline(self, x, y0, y1, col):
        self.rect(x, y0, x + 1, y1, col)

    def poly(self, pts, col):
        self.d.polygon(pts, fill=self.c(col))

    def ellipse(self, x0, y0, x1, y1, col):
        self.d.ellipse([x0, y0, x1 - 1, y1 - 1], fill=self.c(col))

    def line(self, x0, y0, x1, y1, col):
        self.d.line([x0, y0, x1, y1], fill=self.c(col), width=1)

    def dither(self, x0, y0, x1, y1, col, phase=0, density=2):
        """체커 패턴 디더. density=2는 반, 4는 1/4."""
        c = self.c(col)
        for y in range(y0, y1):
            for x in range(x0, x1):
                if density == 2 and (x + y + phase) % 2 == 0:
                    self.px(x, y, c)
                elif density == 4 and (x % 2 == 0) and ((y + phase) % 2 == 0) and ((x // 2 + y // 2) % 2 == 0):
                    self.px(x, y, c)
                elif density == 3 and (x + 2 * y + phase) % 4 == 0:
                    self.px(x, y, c)

    def rrect(self, x0, y0, x1, y1, col, r=1):
        self.rect(x0 + r, y0, x1 - r, y1, col)
        self.rect(x0, y0 + r, x1, y1 - r, col)
        if r >= 2:
            self.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, col)

    def outline(self, col, src_alpha_only=True):
        """불투명 픽셀 바깥 테두리에 외곽선."""
        c = self.c(col)
        base = self.img.copy()
        for y in range(self.h):
            for x in range(self.w):
                if base.getpixel((x, y))[3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h and base.getpixel((nx, ny))[3] > 0:
                            self.img.putpixel((x, y), c)
                            break

    def paste(self, other, x, y):
        self.img.alpha_composite(other.img if isinstance(other, Canvas) else other, (x, y))

    def save(self, path, preview=None, scale=3):
        self.img.save(path)
        if preview:
            self.img.resize((self.w * scale, self.h * scale), Image.NEAREST).save(preview)

def from_ascii(rows, palette):
    h = len(rows)
    w = max(len(r) for r in rows)
    cv = Canvas(w, h)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in palette and palette[ch] is not None:
                cv.px(x, y, palette[ch])
    return cv
