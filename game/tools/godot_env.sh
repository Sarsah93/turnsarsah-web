#!/bin/bash
# 공용: Godot 버전/경로 설정. 다른 스크립트가 source 해서 씁니다.
GODOT_VERSION="${GODOT_VERSION:-4.7.2}"
GODOT_TAG="${GODOT_VERSION}-stable"
GAME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="$(cd "$GAME_DIR/.." && pwd)"
BUILD_DIR="$REPO_DIR/build"
TOOLS_CACHE="$BUILD_DIR/.tools"
RELEASES="https://github.com/godotengine/godot/releases/download/${GODOT_TAG}"
case "$(uname -s)" in
  Darwin) TEMPLATES_DIR="$HOME/Library/Application Support/Godot/export_templates/${GODOT_VERSION}.stable" ;;
  *)      TEMPLATES_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_VERSION}.stable" ;;
esac

## 필요한 export template 파일만 받아서 설치 (전체 tpz 약 1.3GB를 한 번 받음)
ensure_templates() {
  local need=("$@")
  local missing=0
  for f in "${need[@]}"; do [ -f "$TEMPLATES_DIR/$f" ] || missing=1; done
  [ $missing -eq 0 ] && return 0
  mkdir -p "$TOOLS_CACHE" "$TEMPLATES_DIR"
  local tpz="$TOOLS_CACHE/templates-${GODOT_VERSION}.tpz"
  if [ ! -f "$tpz" ]; then
    echo "▶ export template 다운로드 중 (약 1.3GB, 최초 1회)..."
    curl -fL --retry 3 -o "$tpz.part" "$RELEASES/Godot_v${GODOT_TAG}_export_templates.tpz" && mv "$tpz.part" "$tpz"
  fi
  local tmp="$TOOLS_CACHE/tpl_x"
  rm -rf "$tmp"; mkdir -p "$tmp"
  local args=()
  for f in "${need[@]}" version.txt; do args+=("templates/$f"); done
  unzip -o -q "$tpz" "${args[@]}" -d "$tmp"
  cp "$tmp"/templates/* "$TEMPLATES_DIR/"
  rm -rf "$tmp"
  echo "✔ templates 설치: $TEMPLATES_DIR"
}
