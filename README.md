# Hero Dash

탭 한 번으로 점프하고, 공중에서 한 번 더 탭하면 대시 공격하는 횡스크롤 러너 (Flutter + Flame).

- 웹 미리보기: https://hero-dash-iota.vercel.app
- 소스 브랜치: `hero-dash` / 웹 빌드 브랜치: `hero-dash-web`

## 조작
- 탭(또는 스페이스): 점프
- 공중에서 탭: 대시 공격 (적 처치, 잠깐 무적)
- 적(슬라임·박쥐)은 밟거나 대시로 쓰러뜨리고, 바위·가시는 뛰어넘기
- 낮은 박쥐는 서 있으면 부딪히고, 높은 박쥐는 점프하면 부딪힌다 (둘 다 대시로 처치)
- 하트 3개. 스테이지(5개)마다 정해진 거리의 깃발까지 달리면 클리어

## 점수
- 달린 거리 1m = 1점, 동전 10점, 적 25점
- 콤보: 2.5초 안에 적을 또 쓰러뜨리면 처치 점수 x2, x3 … 최대 x5
- 클리어할 때 남은 하트 하나마다 100점
- 스테이지별 장애물 비율과 간격은 `lib/game/config.dart`의 `spawnMix`에서 조정한다
- `test/difficulty_test.dart`: 자동 플레이어가 스테이지마다 6판을 돌려 "타이밍만 맞추면 깰 수 있는지" 확인

## 소리·진동
- 효과음 8개(`assets/audio/*.wav`)는 `tool/make_sfx.py`로 직접 만든 소리라 저작권 걱정이 없다
- 설정에서 소리·진동을 끄면 바로 꺼진다. 진동은 휴대폰의 터치 진동 설정이 켜져 있어야 느껴진다

## 화면 동선
메인 → [홈] → 홈 → [게임 시작] → 스테이지 선택 → 캐릭터 선택 → 게임 방법 → [출발!] → 게임
→ 결과 → [보상 받기] → 보상 → 성공 → [성공] → 홈

- 실패하면 결과에서 [다시 도전] 또는 [동전만 받기] → 홈
- 게임 중 일시정지 → [계속하기] / [처음부터] / [그만하고 홈으로]
- 스테이지·캐릭터·게임 방법 화면은 위쪽 뒤로 버튼으로 한 단계씩 돌아간다
- 안드로이드 뒤로 가기: 게임 중엔 일시정지, 결과·보상 화면에선 보상을 받고 넘어간다 (보상을 놓치지 않게)
- 다른 앱으로 가거나 전화가 오면 게임이 저절로 멈춘다
- 홈에서 상점·기록·설정·채팅으로 가고, 위쪽 홈 버튼으로 돌아온다

## 코드 구조 (기능마다 models / services / controllers / pages)
- `lib/main.dart` 앱 시작, 화면 주소(라우트) 연결
- `lib/core/` 함께 쓰는 것: 진행 상황(동전·캐릭터·스테이지·기록) 저장, 화면 주소, 공용 버튼
- `lib/title` 메인, `lib/home` 홈, `lib/stage` 스테이지, `lib/character` 캐릭터, `lib/guide` 게임 방법
- `lib/play` 게임 화면(HUD·일시정지), `lib/result` 결과, `lib/reward` 보상, `lib/success` 성공
- `lib/shop` 상점, `lib/ranking` 기록, `lib/settings` 설정, `lib/chat` 채팅(지금은 기기 안 도움말 코치)
- `lib/game/` 게임 본체: `hero_dash_game.dart`(한 판 진행·충돌), `config.dart`(난이도), `components/`(주인공·장애물·배경)

## 실행
```
flutter pub get
flutter run -d chrome        # 웹
flutter test
```

## 안드로이드 빌드 (GitHub 자동 빌드)
`hero-dash` 브랜치에 올릴 때마다 GitHub Actions(`.github/workflows/android-release.yml`)가
테스트 → 안드로이드 빌드를 만든다. 결과는 GitHub 저장소 > Actions > 해당 실행 > 맨 아래 **Artifacts**.

- 서명 키 Secrets가 없으면: 기기 테스트용 APK만 (`hero-dash-apk-test-번호`)
- Secrets 4개를 넣으면: Play 업로드용 AAB(`hero-dash-aab-번호`) + 서명된 APK

### 서명 키 만들고 넣기 (한 번만, Windows PC)
1. 업로드 키 만들기. Android Studio에 들어 있는 keytool을 PowerShell에서 실행:
   ```
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore $HOME\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   비밀번호 두 번, 이름 등 질문에 답한다. `upload-keystore.jks` 파일과 비밀번호는 잃어버리면 안 되니 따로 보관한다 (저장소·채팅에 올리지 않기).
2. 키 파일을 글자로 바꿔 클립보드에 복사:
   ```
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\upload-keystore.jks")) | Set-Clipboard
   ```
3. GitHub 저장소 > Settings > Secrets and variables > Actions > New repository secret 으로 4개 추가:
   - `ANDROID_KEYSTORE_BASE64` : 2번에서 복사한 글자 (붙여넣기)
   - `ANDROID_KEYSTORE_PASSWORD` : 1번 비밀번호
   - `ANDROID_KEY_PASSWORD` : 1번 비밀번호 (따로 안 정했으면 같은 것)
   - `ANDROID_KEY_ALIAS` : `upload`
4. Actions > Android build > 가장 최근 실행 > Re-run all jobs (또는 hero-dash에 새로 올리기)
5. 끝나면 Artifacts에서 `hero-dash-aab-번호`를 받아 압축을 풀고 `app-release.aab`를 Play Console 비공개 테스트에 올린다.

### PC에서 직접 빌드할 때
`android/key.properties` (저장소에 안 올라감):
```
storePassword=비밀번호
keyPassword=비밀번호
keyAlias=upload
storeFile=C:\\Users\\사용자이름\\upload-keystore.jks
```
그다음 `flutter build appbundle` → `build/app/outputs/bundle/release/app-release.aab`

앱 ID는 `io.github.ambrosio1219.herodash` (Play에 처음 올린 뒤에는 바꿀 수 없음).
스토어용 512px 아이콘: `store/icon-512.png`
