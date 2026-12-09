# 빌드 가이드 — 웹 · 안드로이드 · iOS

> 이 컨테이너에서 실제로 확인한 것: **안드로이드 디버그 APK 생성·서명 성공**(arm64, 약 33MB), **리눅스에서 iOS용 Xcode 프로젝트 생성 성공**.
> 아직 못 한 것: 실제 폰에서 실행(기기 없음), 맥에서 Xcode 빌드(맥 없음 → GitHub Actions 맥 서버로 자동 확인하도록 설정해 둠).

---

## 0. 가장 쉬운 길: GitHub Actions가 대신 빌드
`game/` 폴더가 바뀌어 push되면 자동으로 돌아갑니다. (저장소가 공개라 macOS 서버도 무료)

| 워크플로 | 하는 일 | 결과물 받는 곳 |
|---|---|---|
| `game-android` | 로직 테스트 → 디버그 APK | GitHub → Actions → 실행 기록 → **Artifacts: gapday-android-debug** |
| `game-ios` | Xcode 프로젝트 생성 → 아이폰(arm64)용 컴파일 확인(서명 없이) | **Artifacts: gapday-ios-xcode-project** (zip) |

- APK는 폰으로 옮겨 설치하면 바로 실행됩니다(설정에서 "출처를 알 수 없는 앱" 허용 필요).
- 수동 실행: Actions 탭 → 워크플로 선택 → **Run workflow**.

---

## 1. 안드로이드 (내 PC에서)
### 준비 (1회)
1. Godot 4.7.2 표준판
2. [Android Studio](https://developer.android.com/studio) 설치 → SDK Manager에서 **Android SDK Build-Tools**, **Platform-Tools** 설치 (JDK 17은 Android Studio에 포함)
3. 환경변수: `ANDROID_HOME`(SDK 경로), `JAVA_HOME`(JDK 경로), `GODOT`(Godot 실행 파일 경로)

### 빌드
```bash
game/tools/export_android.sh
```
- 결과: `build/android/gapday-debug.apk`
- 처음 한 번은 export template(약 1.3GB)을 자동으로 받습니다.
- 폰을 USB로 연결했다면: `adb install -r build/android/gapday-debug.apk`

### 스토어 출시용(나중에)
1. 출시 키 만들기 (한 번, **절대 잃어버리면 안 됨** — 백업 필수)
   `keytool -genkeypair -keystore release.keystore -alias gapday -keyalg RSA -keysize 2048 -validity 10000`
2. 환경변수 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD` 설정 후
   `game/tools/export_android.sh release`
3. Google Play는 AAB를 요구 → 그때 프리셋에서 Gradle 빌드 + AAB로 바꿉니다(별도 작업 예정).

---

## 2. iOS (빌린 맥에서)
### 맥에 필요한 것
- **Xcode 26 이상** (App Store, 무료) — Godot 4.7은 iOS 26 SDK가 필요합니다. 설치 후 한 번 실행해서 추가 구성요소 설치. (빌린 맥의 macOS가 오래돼 Xcode 26이 안 깔리면 GitHub Actions 결과물을 쓰세요)
- 애플 계정
  - 무료 계정: 내 아이폰에 7일짜리 테스트 설치까지 가능
  - **Apple Developer Program($99/년)**: TestFlight·App Store 출시에 필요

### 명령 하나로
```bash
git clone https://github.com/Sarsah93/turnsarsah-web.git   # 이미 있으면 git pull
cd turnsarsah-web
git checkout claude/exciting-faraday-kjgsoj                  # (main에 합쳐지기 전까지)
game/tools/ios/mac_setup.sh <팀ID 10자리>
```
스크립트가 하는 일: Godot 맥용 다운로드 → iOS 템플릿 설치 → Xcode 프로젝트 내보내기 → Xcode 자동 실행.
그다음 Xcode에서:
1. 아이폰을 케이블로 연결, 상단에서 기기 선택
2. 왼쪽 프로젝트 → **Signing & Capabilities** → Team 선택(자동 서명)
3. ▶ Run → 아이폰에서 "설정 → 일반 → VPN 및 기기 관리"에서 개발자 신뢰

- 팀 ID 위치: developer.apple.com → Account → **Membership details**
  (무료 계정이면 아무 10자리나 넣고, Xcode에서 Personal Team을 고르면 됩니다)
- 컴파일만 확인하려면: `game/tools/ios/mac_setup.sh <팀ID> --check`

### Godot 없이 더 빠르게
GitHub Actions의 `gapday-ios-xcode-project.zip`을 받아 풀고 `ios/gapday.xcodeproj`를 열어도 됩니다(위 1~3 동일).

---

## W. 웹(브라우저) — 폰 화면 테스트용
- 내 PC: `game/tools/export_web.sh serve` → http://localhost:8060 (크롬 F12 → 기기 모드 → 가로로 회전)
- 자동 배포: `.github/workflows/game-web.yml` 이 GitHub Pages로 올립니다. 최초 1회 설정:
  1. 저장소 Settings → Pages → Source: **GitHub Actions**
  2. Settings → Environments → **github-pages** → Deployment branches에 작업 브랜치 추가
  3. Actions → game-web → Run workflow (또는 다음 push) → 주소: `https://sarsah93.github.io/turnsarsah-web/`
- 스레드 없는 템플릿(`web_nothreads`)이라 특별한 서버 헤더 없이 어디서나 실행됩니다. 세로로 들면 "가로로 돌려 주세요" 안내가 뜹니다.
- 용량: 약 45MB(대부분 엔진 wasm). Pages가 gzip으로 보내 실제 전송은 약 15MB.

## S. 온라인 대전 서버 (실시간 8인)
게임 규칙을 그대로 돌리는 **권위 서버**(Godot 헤드리스)입니다. 클라이언트는 서버가 보낸 시드로 전투를 직접 재생하고, 승패는 서버 판정을 따릅니다.
- 내 PC에서: `godot --headless --path game res://scenes/server.tscn -- --port=8910` → 게임에서 🌐 온라인 → 빠른 대전
  - 시험 봇: `godot --headless --path game res://scenes/net_bot.tscn -- --url=ws://127.0.0.1:8910 --name=Bot1` (여러 개 띄우면 사람 자리로 들어감)
  - 웹 빌드에서 자동 시험: `index.html?netbot=1&server=ws://127.0.0.1:8910`
  - 결정성 검사: `--simhash=1` (웹: `?simhash=1`) → 리눅스와 웹의 해시가 같아야 함 (2026-12 확인: 같음)
- 도커: `docker build -t gapday-server game/` → `docker run -p 8910:8910 gapday-server`
  - 호스팅이 주는 `PORT` 환경변수를 따릅니다. 메모리 약 150MB + 방당 수 MB, CPU는 전투 계산 때만 잠깐.
- **HTTPS 페이지(GitHub Pages)에서는 `wss://` 주소만 붙습니다.** 호스팅 쪽 TLS 프록시(Fly.io·Render·Railway 기본 제공, 직접 VPS면 Caddy 등)를 앞에 두세요.
- 클라이언트가 찾는 서버 주소(앞에 있는 것이 우선):
  1. 설정에 저장된 `server_url` (온라인 화면 맨 아래에 표시)
  2. 웹 주소창 `?server=wss://...`
  3. `game/scripts/net/net.gd` 의 `DEFAULT_URL` 상수 ← **호스팅을 정하면 여기에 넣고 다시 빌드**
  4. 없으면 `ws://127.0.0.1:8910` (내 PC)
- 프로토콜 버전 `Net.PROTO`: 서버·클라이언트 규칙이 바뀌면 올립니다(다르면 "업데이트 필요" 안내).
- 빠른 대전: 20초 대기 후 빈자리는 봇. 방 코드: 4글자, 방장이 시작. 나가거나 끊기면 그 자리를 봇이 이어서 둡니다.

### S-1. 내 PC + Cloudflare 터널로 열기 (현재 방식)
공유기 포트를 열 필요가 없고, 내 PC 의 IP 도 드러나지 않습니다. PC 에서 Cloudflare 로 *나가는* 연결만 만듭니다.
1. 준비: Godot 4.7.2(윈도우는 `..._win64_console.exe`), cloudflared (`winget install --id Cloudflare.cloudflared` / 맥 `brew install cloudflared`)
2. 실행
   - 윈도우: `PowerShell -ExecutionPolicy Bypass -File .\game\tools\host_server.ps1 -Godot "C:\경로\Godot_v4.7.2-stable_win64_console.exe"`
   - 맥/리눅스: `GODOT=/경로/Godot game/tools/host_server.sh`
3. 화면에 나온 링크(`https://sarsah93.github.io/turnsarsah-web/?server=wss://….trycloudflare.com`)를 친구에게 보내면 그 서버로 붙습니다.
   - 임시 주소는 켤 때마다 바뀝니다. 고정 주소가 필요하면 Cloudflare 계정+도메인으로 이름 있는 터널을 만들고
     `-Tunnel 이름 -PublicHost play.도메인`(맥: `CF_TUNNEL=… PUBLIC_HOST=…`)으로 실행 → 그 주소를 `Net.DEFAULT_URL` 에 넣으면 링크 없이도 붙습니다.
4. 서버가 오류로 꺼지면 3초 뒤 자동으로 다시 켜집니다. 기록: `build/server-logs/server.log`, `tunnel.log`
5. PC 가 꺼지거나 잠자기에 들어가면 서버도 멈춥니다(전원 설정에서 잠자기 끄기 권장).

### S-2. 보안·안전장치 (요약)
| 위협 | 막는 방법 |
|---|---|
| 클라이언트 조작(칩·상점·승패 바꾸기) | 서버가 모든 규칙을 직접 계산(권위 서버). 클라이언트는 "이걸 사고 싶다" 요청만 보내고, 서버가 단계·칩·칸·개수를 검사 |
| 남의 화면에 가짜 상태 보내기 | 서버만 상태를 보낼 수 있음(RPC authority) + 클라이언트끼리 중계 끔(`server_relay=false`) |
| 숨김 정보 엿보기 | 다른 사람의 상점은 보내지 않음. 전투 시드는 전투 시작 때만 |
| 악성 자료(코드가 든 객체, 거대 꾸러미) | 객체 풀기 끔, 서버 수신 버퍼 64KB, 행동 이름 허용 목록·인자 개수/길이/자료형 검사 |
| 요청 폭주·도배 | 1초 40회 제한, 넘기를 5번 반복하면 끊음, 이모트 1.5초 간격 |
| 접속만 하고 자리 차지 | 10초 안에 인사(버전·이름) 안 하면 끊음, 웹소켓 핸드셰이크 5초 제한, 전체 400·주소당 6 접속(터널 뒤에선 Cloudflare 가 막음) |
| 비밀방 코드 맞히기 | 틀린 코드 1분 6회 넘으면 잠시 차단, 코드는 암호학적 난수 |
| 닉네임 사칭·화면 깨짐 | 글자·숫자·한글·가나·한자 중 게임 글꼴에 있는 것만, 제어·방향·보이지 않는 문자와 [ ] 제거, 12자 |
| 도청·변조(전송 중) | 남의 서버는 `wss://`(TLS)만 허용, 평문 `ws://` 는 내 PC·집 안 네트워크만 |
| 접속 끊김 | 그 자리는 서버의 봇이 이어서 둠, 판 전체 상태를 단계마다 다시 보내 빠진 메시지 회복 |
| 저장 파일 손상·조작 | 서명(HMAC-SHA256)·직전 정상본 백업·임시 파일에 쓰고 확인 후 교체·자료형 검사 (`scripts/state/save_file.gd`) |

- 기기 안 저장은 기기 주인이 결국 바꿀 수 있습니다(서명은 우연한 손상·가벼운 조작 방지). 그래서 온라인에서 중요한 값은 전부 서버가 정합니다.
- 꾸미기(스킨)는 보이는 것만이라 승패에 영향이 없습니다. 서버는 실제로 있는 스킨인지만 확인합니다.
- 시험: `godot --headless --path game res://scenes/net_bot.tscn -- --attack` (서버 방어 시험: 폭주·코드 맞히기·가짜 상태·이상한 이름)

## 3. 버전·식별자 (출시 전 확정 필요)
| 항목 | 현재 값 | 비고 |
|---|---|---|
| 패키지/번들 ID | `com.sarsah.gapday` | 스토어에 처음 올리는 순간 고정됨(이후 변경 불가) |
| 표시 이름 | Gapday | 확정 (2026-12) |
| 버전 | 0.1.0 (code 1) | |
| 앱 아이콘 | `game/icon.png` (임시: 마스코트 렌더) | 캐릭터 디자인 확정 후 교체 |
| 아키텍처 | 안드로이드 arm64 / iOS arm64 | 구형 32비트 기기는 제외 |
