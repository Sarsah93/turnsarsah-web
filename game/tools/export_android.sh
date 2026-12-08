#!/bin/bash
# 안드로이드 APK 만들기 (Linux / macOS / Windows Git Bash)
#   tools/export_android.sh            → 디버그 APK (테스트용, 폰에 바로 설치 가능)
#   tools/export_android.sh release    → 릴리스 AAB/APK (스토어용, 아래 환경변수 필요)
# 필요: Godot 4.7.x (GODOT 환경변수 또는 PATH의 godot), JDK 17+, Android SDK(ANDROID_HOME)
# 릴리스 서명: GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD
set -e
source "$(dirname "$0")/godot_env.sh"
MODE="${1:-debug}"
GODOT="${GODOT:-$(command -v godot || command -v godot4 || true)}"
[ -n "$GODOT" ] || { echo "✖ Godot 실행 파일을 찾을 수 없습니다. GODOT=/경로/Godot 로 지정하세요."; exit 1; }
[ -n "$ANDROID_HOME" ] || ANDROID_HOME="${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}"
ensure_templates android_debug.apk android_release.apk

# 디버그 키 없으면 생성
if [ "$MODE" = "debug" ] && [ -z "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH" ]; then
  KS="$TOOLS_CACHE/debug.keystore"
  if [ ! -f "$KS" ]; then
    mkdir -p "$TOOLS_CACHE"
    keytool -genkeypair -keystore "$KS" -storepass android -alias androiddebugkey -keypass android \
      -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
  fi
  export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KS" GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
fi

# 에디터 설정에 SDK/JDK 경로 기록 (Godot는 여기서 읽습니다)
"$GODOT" --headless --path "$GAME_DIR" --quit >/dev/null 2>&1 || true
for f in "$HOME/.config/godot"/editor_settings-*.tres "$HOME/Library/Application Support/Godot"/editor_settings-*.tres; do
  [ -f "$f" ] || continue
  grep -v '^export/android/android_sdk_path\|^export/android/java_sdk_path' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  echo "export/android/android_sdk_path = \"$ANDROID_HOME\"" >> "$f"
  [ -n "$JAVA_HOME" ] && echo "export/android/java_sdk_path = \"$JAVA_HOME\"" >> "$f"
done

mkdir -p "$BUILD_DIR/android"
if [ "$MODE" = "release" ]; then
  OUT="$BUILD_DIR/android/turnsarsah-release.apk"
  "$GODOT" --headless --path "$GAME_DIR" --export-release "Android" "$OUT"
else
  OUT="$BUILD_DIR/android/turnsarsah-debug.apk"
  "$GODOT" --headless --path "$GAME_DIR" --export-debug "Android" "$OUT"
fi
[ -f "$OUT" ] && echo "✔ 완료: $OUT" || { echo "✖ 실패 (위 로그 확인)"; exit 1; }
echo "  폰 설치: adb install -r \"$OUT\"  (또는 파일을 폰으로 옮겨 실행)"
