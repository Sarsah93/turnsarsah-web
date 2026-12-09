#!/bin/bash
# 내 PC 에서 온라인 대전 서버 + Cloudflare 터널 띄우기 (macOS / Linux)
#   game/tools/host_server.sh                 → 임시 주소(trycloudflare.com, 계정 필요 없음, 켤 때마다 바뀜)
#   CF_TUNNEL=gapday PUBLIC_HOST=play.내도메인 game/tools/host_server.sh
#                                             → 고정 주소(Cloudflare 계정·도메인, 'cloudflared tunnel create' 로 미리 만든 터널)
# 필요한 것: Godot 4.7.2 (GODOT=/경로 로 지정 가능), cloudflared (https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/)
# 끄기: Ctrl+C (서버와 터널 함께 꺼짐)
set -u
source "$(dirname "$0")/godot_env.sh"
GODOT="${GODOT:-$(command -v godot || command -v godot4 || echo "$HOME/godot/Godot_v${GODOT_TAG}_linux.x86_64")}"
PORT="${PORT:-8910}"
PAGES_URL="${PAGES_URL:-https://sarsah93.github.io/turnsarsah-web/}"
LOG_DIR="$BUILD_DIR/server-logs"
mkdir -p "$LOG_DIR"

[ -x "$GODOT" ] || { echo "✖ Godot 를 찾을 수 없어요. GODOT=/경로/Godot 로 지정하세요."; exit 1; }
command -v cloudflared >/dev/null || { echo "✖ cloudflared 가 없어요. 설치: brew install cloudflared (맥) / 위 주소에서 내려받기"; exit 1; }

PIDS=()
cleanup() { echo; echo "■ 끄는 중…"; for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null; done; pkill -f "server.tscn -- --port=$PORT" 2>/dev/null; exit 0; }
trap cleanup INT TERM

# 1) 게임 서버: 혹시 멈추거나 오류로 꺼지면 3초 뒤 자동으로 다시 켬
(
  while true; do
    echo "[$(date '+%F %T')] server start" >> "$LOG_DIR/server.log"
    "$GODOT" --headless --path "$GAME_DIR" res://scenes/server.tscn -- --port="$PORT" >> "$LOG_DIR/server.log" 2>&1
    echo "[$(date '+%F %T')] server exited ($?) → restart in 3s" >> "$LOG_DIR/server.log"
    sleep 3
  done
) &
PIDS+=($!)
for i in $(seq 1 30); do grep -q "listening on $PORT" "$LOG_DIR/server.log" 2>/dev/null && break; sleep 1; done
echo "✔ 게임 서버: ws://127.0.0.1:$PORT  (기록: $LOG_DIR/server.log)"

# 2) 터널: 내 PC 의 포트를 열지 않고(공유기 설정 불필요), Cloudflare 쪽으로 바깥에서 나가는 연결만 만든다.
#    바깥 사람은 https/wss 로 Cloudflare 에 붙고, Cloudflare 가 이 PC 의 서버로 전해 준다(내 IP 는 드러나지 않음).
if [ -n "${CF_TUNNEL:-}" ]; then
  cloudflared tunnel --no-autoupdate run --url "http://localhost:$PORT" "$CF_TUNNEL" > "$LOG_DIR/tunnel.log" 2>&1 &
  PIDS+=($!)
  HOST="${PUBLIC_HOST:?PUBLIC_HOST=고정 주소(예: play.example.com) 를 함께 지정하세요}"
else
  cloudflared tunnel --no-autoupdate --url "http://localhost:$PORT" > "$LOG_DIR/tunnel.log" 2>&1 &
  PIDS+=($!)
  HOST=""
  for i in $(seq 1 40); do
    HOST=$(grep -oE "[a-z0-9-]+\.trycloudflare\.com" "$LOG_DIR/tunnel.log" | head -1)
    [ -n "$HOST" ] && break
    sleep 1
  done
  [ -n "$HOST" ] || { echo "✖ 터널 주소를 받지 못했어요. $LOG_DIR/tunnel.log 를 확인하세요."; cleanup; }
fi

echo "✔ 터널: wss://$HOST"
echo
echo "▶ 친구에게 보낼 링크 (이 주소로 열면 이 서버로 붙어요):"
echo "   ${PAGES_URL}?server=wss://$HOST"
echo
echo "  (Ctrl+C 로 끄기. 임시 주소는 켤 때마다 바뀌어요.)"
wait
