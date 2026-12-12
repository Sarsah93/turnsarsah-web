# 테스터 전용 웹 배포 (Cloudflare Pages + Access)

목표: 소스 저장소는 비공개로 바꾸고, 웹 빌드는 **초대한 테스터만** 열 수 있게 한다.
main 에 올리면 지금처럼 자동으로 새 빌드가 올라간다(`.github/workflows/game-web.yml`의 `deploy-cloudflare`).

순서가 중요하다. **Cloudflare 쪽이 먼저 되는 걸 확인한 뒤** 저장소를 비공개로 바꾼다
(무료 요금제에서 비공개로 바꾸면 GitHub Pages 주소는 바로 멈춘다).

## 1. Cloudflare 키 만들기 (Cloudflare 대시보드)
1. 오른쪽 위 프로필 → **My Profile → API Tokens → Create Token → Create Custom Token**
2. 권한: **Account · Cloudflare Pages · Edit** 하나만. 이름은 아무거나(예: gapday-deploy).
3. 만든 토큰 값을 복사해 둔다(한 번만 보인다).
4. 대시보드 첫 화면 오른쪽(또는 Workers & Pages 화면)의 **Account ID**도 복사해 둔다.

## 2. GitHub 에 넣기
저장소 **Settings → Secrets and variables → Actions → New repository secret** 으로 두 개:
- `CLOUDFLARE_API_TOKEN` = 1의 토큰
- `CLOUDFLARE_ACCOUNT_ID` = 1의 Account ID

그다음 main 에 무엇이든 올라가면(또는 Actions → game-web → Run workflow) `gapday` 프로젝트가 만들어지고
`https://gapday.pages.dev` 에 올라간다. 이름이 이미 쓰이고 있으면 `gapday-xxxx.pages.dev` 처럼 붙는다:
Workers & Pages 화면에서 실제 주소를 확인한다.

## 3. 테스터만 들어오게 막기 (Cloudflare Zero Trust · 50명까지 무료)
1. 대시보드 왼쪽 **Zero Trust** → 처음이면 팀 이름을 정하고 Free 요금제 선택(결제 정보를 물을 수 있지만 0원).
2. **Access → Applications → Add an application → Self-hosted**
   - Application domain: 2에서 확인한 주소(예: `gapday.pages.dev`)
   - 미리보기 주소도 막으려면 하나 더: `*.gapday.pages.dev`
3. **Policy**: Action = Allow, Include = **Emails** → 테스터 이메일을 하나씩 넣는다.
4. 로그인 방법: **One-time PIN**(이메일로 받은 6자리 숫자). 테스터는 계정을 만들 필요가 없다.
5. 테스터를 빼거나 더할 때는 3의 이메일 목록만 고친다.

## 4. 확인한 뒤 정리
1. 휴대폰 시크릿 창으로 주소를 열어 PIN 화면이 뜨는지, 등록한 메일로 들어가지는지 확인한다.
2. 테스터들에게 새 주소를 알린다.
3. GitHub: **Settings → Pages** 에서 배포를 끄고, **Settings → General → Danger Zone → Change visibility → Private**.

## 알아 둘 것
- 비공개 저장소는 GitHub Actions 무료 시간이 한 달 2,000분이다. macOS(iOS 빌드)는 10배로 계산되어 금방 닳는다.
  iOS 빌드는 필요할 때만 수동으로 돌리는 게 좋다.
- 웹 빌드 파일(.pck)은 들어온 테스터의 브라우저가 받아 가는 파일이다. 여기서 코드를 뽑기 어렵게 만드는 건
  배포 직전의 난독화·암호화 단계에서 한다.
