#!/bin/bash
# 빌린 맥에서 한 번에: Godot 설치 → iOS용 Xcode 프로젝트 내보내기 → Xcode 열기
#   사용:  cd turnsarsah-web && git pull && game/tools/ios/mac_setup.sh <애플 팀 ID(10자리)>
#   팀 ID: developer.apple.com → Membership 에 있는 10자리 (예: ABCDE12345)
#          개인 무료 계정이면 Xcode → Settings → Accounts 에서 로그인 후 Personal Team 사용 가능(7일 서명)
# 필요한 것: Xcode (App Store에서 설치), 인터넷. Homebrew 불필요.
set -e
source "$(dirname "$0")/../godot_env.sh"
TEAM_ID="${1:-$APPLE_TEAM_ID}"
[ "$(uname -s)" = "Darwin" ] || { echo "✖ macOS 에서 실행하세요."; exit 1; }
xcode-select -p >/dev/null 2>&1 || { echo "✖ Xcode가 필요합니다. App Store에서 설치 후 'sudo xcode-select -s /Applications/Xcode.app' 실행"; exit 1; }
XV=$(xcodebuild -version 2>/dev/null | awk 'NR==1{print $2}' | cut -d. -f1)
if [ -n "$XV" ] && [ "$XV" -lt 26 ]; then
  echo "⚠ Xcode $XV 감지: Godot 4.7은 Xcode 26 이상(iOS 26 SDK)이 필요합니다. App Store에서 Xcode를 업데이트하세요."
fi
[ -n "$TEAM_ID" ] || { echo "✖ 팀 ID를 인자로 주세요: game/tools/ios/mac_setup.sh ABCDE12345"; exit 1; }

# 1) Godot (macOS universal) 준비
APP="$TOOLS_CACHE/Godot.app"
if [ ! -d "$APP" ]; then
  echo "▶ Godot ${GODOT_VERSION} 다운로드..."
  mkdir -p "$TOOLS_CACHE"
  curl -fL --retry 3 -o "$TOOLS_CACHE/godot_mac.zip" "$RELEASES/Godot_v${GODOT_TAG}_macos.universal.zip"
  unzip -q -o "$TOOLS_CACHE/godot_mac.zip" -d "$TOOLS_CACHE"
  rm "$TOOLS_CACHE/godot_mac.zip"
  xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
fi
GODOT="$APP/Contents/MacOS/Godot"

# 2) iOS 템플릿
ensure_templates ios.zip

# 3) 팀 ID를 임시로 넣어 Xcode 프로젝트 내보내기 (원본 설정 파일은 되돌림)
PRESETS="$GAME_DIR/export_presets.cfg"
cp "$PRESETS" "$PRESETS.bak"
trap 'mv "$PRESETS.bak" "$PRESETS"' EXIT
sed -i '' "s/application\/app_store_team_id=\"[^\"]*\"/application\/app_store_team_id=\"$TEAM_ID\"/" "$PRESETS"
mkdir -p "$BUILD_DIR/ios"
echo "▶ 에셋 import..."
"$GODOT" --headless --path "$GAME_DIR" --import >/dev/null 2>&1 || true
echo "▶ Xcode 프로젝트 내보내기..."
"$GODOT" --headless --path "$GAME_DIR" --export-debug "iOS" "$BUILD_DIR/ios/turnsarsah.ipa"
PROJ="$BUILD_DIR/ios/turnsarsah.xcodeproj"
[ -d "$PROJ" ] || { echo "✖ 내보내기 실패 (위 로그 확인)"; exit 1; }

# 4) (선택) 실기기(arm64)용 컴파일 확인 — 서명 없이.
#    Godot의 iOS 시뮬레이터 라이브러리는 x86_64 전용이라 Apple Silicon 맥의 arm64 시뮬레이터로는 링크가 안 됩니다.
#    그래서 실제 아이폰용(arm64) 빌드로 확인합니다.
if [ "$2" = "--check" ]; then
  SCHEME=$(xcodebuild -list -json -project "$PROJ" | python3 -c 'import json,sys; print(json.load(sys.stdin)["project"]["schemes"][0])')
  echo "▶ 아이폰(arm64) 컴파일 확인, 서명 없음 (scheme: $SCHEME)"
  xcodebuild -project "$PROJ" -scheme "$SCHEME" -destination 'generic/platform=iOS' \
    -configuration Debug CODE_SIGNING_ALLOWED=NO build | tail -20
  test "${PIPESTATUS[0]}" -eq 0
fi

echo "✔ 완료: $PROJ"
echo "  다음: Xcode에서 아이폰 연결 → 상단 기기 선택 → ▶(Run)."
echo "  서명 오류가 나면 Signing & Capabilities 탭에서 Team 을 선택하세요."
[ -n "$CI" ] || open "$PROJ"
