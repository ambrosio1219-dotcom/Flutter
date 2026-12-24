"""글꼴을 게임에 쓰는 글자만 남겨 가볍게 만든다.

원본(tool/fonts/src/)에서 다음 글자만 남겨 assets/fonts/ 에 쓴다.
- 게임 코드(lib/)와 그림 정보(assets/*.json)에 나오는 모든 글자
- 자주 쓰는 한글 2,350자(KS X 1001)와 한글 자모: 이름이나 선배에게 보내는 말을 칠 때
- 영어, 숫자, 기호

드문 한글을 치면 기기 기본 글꼴로 보인다. 문구를 고친 뒤에는 이 스크립트를 다시 돌린다.
(test/font_coverage_test.dart 가 빠진 글자를 찾아 준다.)

    python3 tool/fonts/subset_fonts.py
"""
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / 'tool/fonts/src'
OUT = ROOT / 'assets/fonts'
FONTS = ['Galmuri11', 'Galmuri11-Bold', 'GalmuriMono11']


def chars():
    used = set()
    for p in (ROOT / 'lib').rglob('*.dart'):
        used |= set(p.read_text(encoding='utf-8'))
    for p in (ROOT / 'assets').rglob('*.json'):
        used |= set(p.read_text(encoding='utf-8'))
    ks = set()
    for a in range(0xB0, 0xC9):
        for b in range(0xA1, 0xFF):
            try:
                c = bytes([a, b]).decode('euc_kr')
            except UnicodeDecodeError:
                continue
            if '\uac00' <= c <= '\ud7a3':
                ks.add(c)
    base = {chr(c) for c in range(0x20, 0x7F)} | {chr(c) for c in range(0x3131, 0x3164)}
    base |= set('·…“”‘’—–→←↑↓★☆♥♡●○■□▶◀▲▼♪♫※✓✔×÷°')
    return ''.join(sorted((used | ks | base) - {'\n', '\r', '\t'}))


def main():
    text = ROOT / 'build/subset_chars.txt'
    text.parent.mkdir(exist_ok=True)
    text.write_text(chars(), encoding='utf-8')
    for f in FONTS:
        out = OUT / f'{f}.ttf'
        subprocess.run(
            ['pyftsubset', str(SRC / f'{f}.ttf'), f'--text-file={text}', f'--output-file={out}',
             '--layout-features=*', '--no-hinting'],
            check=True,
        )
        print(f, (SRC / f'{f}.ttf').stat().st_size, '->', out.stat().st_size)


if __name__ == '__main__':
    main()
