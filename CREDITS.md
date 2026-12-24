# 개발자 키우기: 그림·소리·글꼴 출처와 라이선스

모든 자원은 상업적으로 쓸 수 있는 라이선스입니다. NC(비영리)·ND(변경 금지) 조건이 붙은 자원은 넣지 않았습니다.

## 배경 음악 (`assets/music/`)

| 곡 | 연주 | 라이선스 | 받은 곳 |
|---|---|---|---|
| Waves | HoliznaCC0 | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) (작가가 CC0으로 공개) | Free Music Archive → github.com/SoundSafari/CC0-1.0-Music |
| Summer Wind | HoliznaCC0 | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) (작가가 CC0으로 공개) | Free Music Archive → github.com/SoundSafari/CC0-1.0-Music |
| Once more with you | Loyalty Freak Music | 퍼블릭 도메인 (작가 공지: 마음대로 써도 됨) | Free Music Archive → chosic.com → github.com/SoundSafari/CC0-1.0-Music |

- 원곡 앞부분을 잘라 OGG(Vorbis)로 바꾸고 끝을 부드럽게 줄였습니다.
- 게임 안에서는 방의 라디오를 누르면 곡이 바뀌고, 세 곡 다음에는 음악이 꺼집니다.

## 효과음과 빗소리 (`assets/sfx/`)

- 전부 직접 합성했습니다. 외부 녹음은 쓰지 않았습니다.
- 만든 도구: `tool/sound/make_sounds.py`

## 그림 (`assets/art/`)

- 방, 캐릭터, 고양이, 소품은 전부 이 저장소에서 코드로 그렸습니다. 외부 그림은 쓰지 않았습니다.
- 만든 도구: `tool/art/draw_room.py`, `tool/art/draw_chars.py`, `tool/art/make_guitar_patch.py` (공용 도구 `tool/art/pix.py`)
- 하늘, 비, 도시 불빛, 모니터 코드, 조명은 게임 안에서 실시간으로 그립니다 (`lib/game/scene_painter.dart`).

## 글꼴 (`assets/fonts/`)

- **Galmuri11, Galmuri11 Bold, GalmuriMono11** (Lee Minseo): [SIL Open Font License 1.1](assets/fonts/OFL.md). 게임에 넣어 배포·판매할 수 있고, 글꼴 파일만 따로 팔 수는 없습니다. 게임에는 쓰는 글자와 자주 쓰는 한글 2,350자만 남긴 가벼운 판을 넣었습니다(`tool/fonts/subset_fonts.py`, 원본은 `tool/fonts/src/`). 예약된 글꼴 이름이 없는 라이선스라 이름은 그대로 둡니다.

## 보완 3 (모니터·게임 속 AI·상점)
- 모니터 바탕화면·앱 아이콘·상점 물건·책상 장비 그림, 방 단계별 색, 문제 출제 틀, 민지 선배 대답, 코드 리뷰 요청, 면접 질문, 일기 문장은 모두 이 프로젝트에서 직접 만들었어요. 외부 AI나 API는 쓰지 않아요.

## 3단계 (사람과 바깥)
- 카페·학교 실습실·회사 장면은 이 저장소에서 코드로 그렸어요: `tool/art/draw_places.py`. 외부 그림은 쓰지 않았어요.
- 동기·선배 얼굴은 게임 안에서 픽셀로 그려요 (`lib/ui/faces.dart`). 대화, 이야기, 팀 프로젝트 규칙도 모두 직접 썼어요.

## 시작 화면과 캐릭터 만들기
- 주인공은 부위별(피부, 머리, 얼굴, 상의, 하의, 신발)로 나눠 이 저장소에서 코드로 그렸어요: `tool/art/draw_char_parts.py`. 게임이 고른 색으로 바꿔 칠하고 겹쳐요.
