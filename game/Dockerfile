# Gapday 온라인 대전 서버 (Godot 헤드리스, 권위 서버)
#   docker build -t gapday-server game/
#   docker run -p 8910:8910 gapday-server
# 호스팅 서비스가 PORT 환경변수를 주면 그 포트로 엽니다. TLS(wss://)는 호스팅 쪽 프록시가 맡습니다.
FROM debian:bookworm-slim

ARG GODOT_VERSION=4.7.2
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip \
 && curl -fsSL -o /tmp/godot.zip \
    "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
 && unzip -q /tmp/godot.zip -d /opt \
 && mv "/opt/Godot_v${GODOT_VERSION}-stable_linux.x86_64" /usr/local/bin/godot \
 && rm /tmp/godot.zip \
 && apt-get purge -y curl unzip && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*

RUN useradd -m gapday
WORKDIR /srv/game
COPY --chown=gapday . .
USER gapday
# 리소스 가져오기(.godot/ 캐시) — 빌드 때 한 번
RUN godot --headless --path . --import >/dev/null 2>&1 || true

ENV PORT=8910
EXPOSE 8910
CMD ["godot", "--headless", "--path", ".", "res://scenes/server.tscn"]
