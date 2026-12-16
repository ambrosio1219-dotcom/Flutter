# Hero Dash

탭 한 번으로 점프하고, 공중에서 한 번 더 탭하면 대시 공격하는 횡스크롤 러너 (Flutter + Flame).

- 웹 미리보기: https://hero-dash-iota.vercel.app
- 소스 브랜치: `hero-dash` / 웹 빌드 브랜치: `hero-dash-web`

## 조작
- 탭(또는 스페이스): 점프
- 공중에서 탭: 대시 공격 (적 처치, 잠깐 무적)
- 적(슬라임·박쥐)은 밟거나 대시로 쓰러뜨리고, 바위·가시는 뛰어넘기
- 하트 3개, 250m마다 스테이지가 오르며 빨라지고 하트 1개 회복

## 화면 동선
메인 → [홈] → 홈 → [게임 시작] → 스테이지 선택 → 캐릭터 선택 → 게임 방법 → [출발!] → 게임
→ 결과 → [보상 받기] → 보상 → 성공 → [성공] → 홈

- 실패하면 결과에서 [다시 도전] 또는 [동전만 받기] → 홈
- 게임 중 일시정지 → [그만하고 홈으로]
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

## 안드로이드 출시 빌드 (Windows PC)
1. 업로드 키 만들기 (한 번만, 파일과 비밀번호는 잃어버리지 않게 따로 보관):
   ```
   keytool -genkey -v -keystore %USERPROFILE%\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. `android/key.properties` 파일 만들기 (저장소에 올라가지 않음):
   ```
   storePassword=비밀번호
   keyPassword=비밀번호
   keyAlias=upload
   storeFile=C:\\Users\\사용자이름\\upload-keystore.jks
   ```
3. `flutter build appbundle` → `build/app/outputs/bundle/release/app-release.aab` 를 Play Console에 업로드

앱 ID는 `io.github.ambrosio1219.herodash` (Play에 처음 올린 뒤에는 바꿀 수 없음).
스토어용 512px 아이콘: `store/icon-512.png`
