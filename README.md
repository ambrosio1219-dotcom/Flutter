# Hero Dash

탭 한 번으로 점프하고, 공중에서 한 번 더 탭하면 대시 공격하는 횡스크롤 러너 (Flutter + Flame).

- 웹 미리보기: https://hero-dash-iota.vercel.app
- 소스 브랜치: `hero-dash` / 웹 빌드 브랜치: `hero-dash-web`

## 조작
- 탭(또는 스페이스): 점프
- 공중에서 탭: 대시 공격 (적 처치, 잠깐 무적)
- 적(슬라임·박쥐)은 밟거나 대시로 쓰러뜨리고, 바위·가시는 뛰어넘기
- 하트 3개, 250m마다 스테이지가 오르며 빨라지고 하트 1개 회복

## 코드 구조
- `lib/game/config.dart` 난이도 숫자 모음
- `lib/game/hero_dash_game.dart` 게임 본체 (생성·충돌·상태)
- `lib/game/components/` 주인공, 장애물·적·동전, 배경, 효과
- `lib/ui/overlays.dart` 점수판, 시작·일시정지·게임오버 화면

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
