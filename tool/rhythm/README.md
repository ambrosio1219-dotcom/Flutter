# 채보 만드는 도구

곡(mp3)에서 드럼 박자를 찾아 `assets/songs/<id>.json` 채보와 `songs.json` 목록을 만든다.
Python 3, numpy, scipy, ffmpeg가 필요하다. 앱이 돌 때는 쓰지 않는다.

- `analyze.py`: 주파수 대역별 소리 변화(킥·스네어·하이햇·탐·심벌)와 BPM·박자 격자 찾기
- `make_charts.py`: 박자 격자에 맞춰 쉬움·보통·어려움 채보를 만들고 곡을 140초로 잘라 OGG로 바꾸기
- `build_songs.py`: `songs_src.json`에 적힌 곡들을 한 번에 처리
- `add_fills.py`: 심벌 자리와 4마디(쉬움 8마디)마다 앞 1~2박을 하이탐·로우탐 필인으로 바꾸기. 여러 번 돌려도 결과가 같다. `build_songs.py` 다음에 돌린다
- `songs_src.json`: 곡 정보와 라이선스. `src`는 원본 mp3를 내려받아 둔 자리(작업한 컴퓨터 기준)

새 곡을 넣을 때는 CC0나 퍼블릭 도메인(또는 CC BY) 곡만 쓰고, `assets/songs/CREDITS.md`에도 적는다.
