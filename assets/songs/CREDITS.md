# 곡·소리 출처와 라이선스

Drum Wave에 들어간 곡과 드럼 소리는 모두 상업적 이용이 가능한 라이선스(CC0 또는 퍼블릭 도메인)입니다. NC(비영리)·ND(변경 금지) 조건이 붙은 곡은 넣지 않았습니다.

게임 안에서는 설정 → 크레딧 화면에 같은 내용이 나옵니다.

## 곡

| 곡 | 연주 | 앨범 | 라이선스 | BPM | 노트 수 (쉬움/보통/어려움) |
|---|---|---|---|---|---|
| Saint Wave | Soft and Furious | The Merfolk I Should Turn To Be | [Public Domain (CC 퍼블릭 도메인 표시, 파일 태그)](http://creativecommons.org/licenses/publicdomain/) | 130 | 237/336/752 |
| Dream Pop | HoliznaCC0 |  | [CC0 1.0 (작가가 CC0으로 공개)](https://creativecommons.org/publicdomain/zero/1.0/) | 140 | 227/318/806 |
| Lucid Dreaming | HoliznaCC0 |  | [CC0 1.0 (작가가 CC0으로 공개)](https://creativecommons.org/publicdomain/zero/1.0/) | 138 | 265/493/896 |
| Waves | HoliznaCC0 |  | [CC0 1.0 (작가가 CC0으로 공개)](https://creativecommons.org/publicdomain/zero/1.0/) | 100 | 117/263/399 |
| Summer Wind | HoliznaCC0 |  | [CC0 1.0 (작가가 CC0으로 공개)](https://creativecommons.org/publicdomain/zero/1.0/) | 100 | 168/470/552 |
| Softly | Loyalty Freak Music | MELODIES WITH A BEAT | [Public Domain (작가 공지: 마음대로 써도 됨)](https://freemusicarchive.org/music/Loyalty_Freak_Music/) | 140 | 295/465/905 |
| Sweet Sun | Loyalty Freak Music | POSITIVE ATTITUDE ! | [Public Domain (CC 퍼블릭 도메인 표시, 파일 태그)](http://creativecommons.org/licenses/publicdomain/) | 165 | 237/381/790 |
| Once more with you | Loyalty Freak Music | MINIMAL AMBIENT BOUNCE | [Public Domain (작가 공지: 마음대로 써도 됨)](https://freemusicarchive.org/music/Loyalty_Freak_Music/) | 100 | 191/461/649 |

### 곡마다 받은 곳

- **Saint Wave** (Soft and Furious): Free Music Archive → github.com/SoundSafari/CC0-1.0-Music (freemusicarchive.org/Soft and Furious - Saint Wave)
- **Dream Pop** (HoliznaCC0): Free Music Archive → github.com/SoundSafari/CC0-1.0-Music (freemusicarchive.org/HoliznaCC0 - Dream Pop)
- **Lucid Dreaming** (HoliznaCC0): Free Music Archive → github.com/SoundSafari/CC0-1.0-Music (freemusicarchive.org/HoliznaCC0 - Lucid Dreaming)
- **Waves** (HoliznaCC0): Free Music Archive → github.com/SoundSafari/CC0-1.0-Music (freemusicarchive.org/HoliznaCC0 - Waves)
- **Summer Wind** (HoliznaCC0): Free Music Archive → github.com/SoundSafari/CC0-1.0-Music (freemusicarchive.org/HoliznaCC0 - Summer Wind)
- **Softly** (Loyalty Freak Music): Free Music Archive → chosic.com → github.com/SoundSafari/CC0-1.0-Music
- **Sweet Sun** (Loyalty Freak Music): Free Music Archive → chosic.com → github.com/SoundSafari/CC0-1.0-Music
- **Once more with you** (Loyalty Freak Music): Free Music Archive → chosic.com → github.com/SoundSafari/CC0-1.0-Music

### 손본 내용

- 원곡 앞부분 140초만 잘라 OGG(Vorbis)로 바꿨습니다. 끝은 3초 동안 소리를 줄였습니다.
- 채보(노트)는 원곡 녹음을 주파수 대역별로 분석해(킥·스네어·하이햇·탐·심벌) 박자 격자에 맞춘 뒤 난이도별로 걸러 만들었습니다. 만든 도구는 `tool/rhythm/`에 있습니다.
- 탐(하이탐·로우탐)은 원곡에서 따로 잡히지 않아서, 심벌이 나오는 자리와 4마디(쉬움은 8마디)마다 그 앞 1~2박을 탐 필인으로 바꿨습니다. 박자는 원곡을 따르지만 탐 소리 자체는 게임용으로 넣은 것입니다.
- 분위기는 The Poles, wave to earth처럼 몽환적이고 잔잔한 밴드·로파이 곡을 골랐지만, 그 밴드들의 곡은 아닙니다.

## 드럼 소리

- 킥, 스네어, 하이햇, 하이탐, 로우탐, 크래시 심벌: **Virtuosity Drums** 실제 어쿠스틱 드럼 녹음 샘플, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
- 44.1kHz로 맞추고, 최고 음량을 -1dB로 맞추고, 끝을 0.15초 동안 줄였습니다.
- `assets/songs/metronome.ogg`(박자 맞추기용)는 위 드럼 샘플로 만든 100 BPM 박자입니다.

## 효과음

- `assets/audio/`의 tap, coin, clear, gameover는 Hero Dash 때 코드로 직접 만든 소리입니다.
