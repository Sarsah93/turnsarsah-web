# 갭데이 개인정보 처리방침 / Gapday Privacy Policy

> 게임 안 [설정 → 개인정보 처리방침]에 나오는 글과 같은 내용입니다(`i18n/strings.csv`의 `PRIVACY_TEXT`, 5개 언어).
> 웹에 올린 뒤 그 주소를 `scripts/state/telemetry.gd`의 `POLICY_URL`에 적으면 게임 안에 [웹에서 보기] 단추가 생깁니다.
> 스토어(구글 플레이·앱스토어)에도 이 주소를 개인정보 처리방침 URL로 넣습니다.

시행일: (출시일)  ·  만든 곳: Gapday Team

## 한국어

**1. 기기에 저장하는 것**
설정, 진행 기록(도감·업적·원정), 이어하기 판은 이 기기(웹은 브라우저 저장소)에만 저장돼요. 설정의 데이터 초기화로 지울 수 있어요.

**2. 온라인 대전**
판을 진행하려고 닉네임, 꾸미기 선택, 게임 안 행동을 서버로 보내요. 판이 끝나면 서버에 남기지 않아요. 문제를 고치려고 서버 기록에 닉네임이 잠깐 남을 수 있어요.

**3. 익명 통계 (선택, 기본 꺼짐)**
설정에서 직접 켠 경우에만 판 결과(모드·난이도·등수·라운드 수·걸린 시간), 원정 결과, 게임 버전·플랫폼·언어를 무작위 익명 번호와 함께 보내요. 이름·이메일·기기 ID·광고 ID·위치·연락처는 모으지 않아요. 끄면 익명 번호를 지우고 더는 보내지 않아요.

**4. 광고와 결제**
지금 버전에는 광고와 인앱 결제가 없어요.

**5. 어린이**
나이와 관계없이 누구인지 알아볼 수 있는 정보를 모으지 않아요.

**6. 문의와 변경**
문의는 스토어 페이지의 개발자 연락처로 보내 주세요. 이 방침이 바뀌면 게임 업데이트와 함께 알려요.

## English

**1. Stored on your device**
Settings, progress (codex, achievements, story) and your saved run stay on this device (in the browser's storage on the web). You can erase them with Reset data in Settings.

**2. Online play**
To run a match, your nickname, outfit choices and in-game actions are sent to the server. Nothing is kept on the server after the match ends. Server logs may briefly contain your nickname for troubleshooting.

**3. Anonymous statistics (optional, off by default)**
Only if you turn this on in Settings, we send match results (mode, difficulty, place, rounds, duration), story results, and the game version, platform and language, together with a random anonymous number. We never collect your name, email, device ID, advertising ID, location or contacts. Turning it off deletes the anonymous number and stops sending.

**4. Ads and payments**
This version has no ads and no in-app purchases.

**5. Children**
We do not collect information that identifies anyone, at any age.

**6. Contact and changes**
Please contact us through the developer contact on the store page. If this policy changes, we will tell you with a game update.

## 익명 통계가 보내는 것 (개발 메모)

`Telemetry.flush()`가 판이 끝날 때 한 번, 켜 둔 경우에만 `ENDPOINT`로 POST 합니다.

```json
{"id": "a1b2c3d4e5f60718", "v": "0.1.0", "b": "3f2a1c9", "os": "Android", "lang": "ko",
 "ev": [{"e": "game_end", "t": 1765500000, "variant": "classic", "diff": "hard", "place": 3, "rounds": 21, "secs": 1460},
        {"e": "story_clear", "t": 1765500100, "stage": "c1s4", "stars": 3},
        {"e": "endless_end", "t": 1765500200, "diff": "normal", "reached": 1104, "secs": 2100}]}
```

- `id`: 켤 때 기기에서 만든 무작위 8바이트. 끄면 지움. 기기·계정과 연결되지 않음.
- 서버에서 받는 쪽은 IP 주소를 저장하지 않게 설정해야 합니다(받는 서비스를 고를 때 확인).
