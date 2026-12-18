"""기타 거치대가 빈 벽 조각을 만든다. 기타를 들고 앉았을 때 벽의 기타를 가리는 데 쓴다.
python3 tool/art/make_guitar_patch.py  (저장소 맨 위에서)"""
import os
import subprocess
import sys

from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))
tmp = '/tmp/room_noguitar.png'
subprocess.run([sys.executable, os.path.join(here, 'draw_room.py'), tmp], check=True, env={**os.environ, 'NO_GUITAR': '1'})
box = (206, 192, 240, 292)  # 게임 코드의 guitarGone 자리와 같아야 한다
Image.open(tmp).crop(box).save(os.path.join(here, '..', '..', 'assets', 'art', 'guitar_gone.png'))
print('saved', box)
