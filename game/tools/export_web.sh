#!/bin/bash
# 웹(브라우저) 빌드 만들기 — 폰 화면 흉내(F12 기기 모드) 테스트용
#   tools/export_web.sh            → build/web/ (릴리스 템플릿, 스레드 없음 = 특수 헤더 없이 어디서나 실행)
#   tools/export_web.sh serve      → 빌드 후 http://localhost:8060 로 띄움
set -e
source "$(dirname "$0")/godot_env.sh"
GODOT="${GODOT:-$(command -v godot || command -v godot4 || echo "$HOME/godot/Godot_v${GODOT_TAG}_linux.x86_64")}"
[ -x "$GODOT" ] || { echo "✖ Godot 실행 파일을 찾을 수 없습니다. GODOT=/경로/Godot 로 지정하세요."; exit 1; }
ensure_templates web_nothreads_release.zip web_nothreads_debug.zip
OUT="$BUILD_DIR/web"
rm -rf "$OUT"; mkdir -p "$OUT"
"$GODOT" --headless --path "$GAME_DIR" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$GAME_DIR" --export-release "Web" "$OUT/index.html"
echo "✔ 웹 빌드: $OUT ($(du -sh "$OUT" | cut -f1))"
if [ "$1" = "serve" ]; then
  echo "▶ http://localhost:8060  (Ctrl+C로 종료)"
  cd "$OUT" && python3 -m http.server 8060
fi
