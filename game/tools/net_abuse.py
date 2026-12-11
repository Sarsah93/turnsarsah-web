# 개발용: 서버 공격 흉내 시험 (서버를 띄운 뒤: python3 tools/net_abuse.py). 접속 폭주·인사 없는 접속·거대 프레임·쓰레기 자료·느린 핸드셰이크·접속 반복
# 서버 공격 흉내 (모두 127.0.0.1 = 터널 뒤 공격자와 같은 조건)
import socket, time, os, base64, struct, sys, threading
HOST, PORT = "127.0.0.1", 8910

def hs_bytes():
    key = base64.b64encode(os.urandom(16)).decode()
    return (f"GET / HTTP/1.1\r\nHost: {HOST}:{PORT}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
            f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode()

def ws_connect(timeout=5):
    s = socket.create_connection((HOST, PORT), timeout=timeout)
    s.sendall(hs_bytes())
    resp = b""
    while b"\r\n\r\n" not in resp:
        c = s.recv(4096)
        if not c: raise ConnectionError("closed during handshake")
        resp += c
    if b" 101 " not in resp.split(b"\r\n")[0]: raise ConnectionError(resp[:80])
    return s

def frame(payload, opcode=2, fake_len=None):
    n = len(payload) if fake_len is None else fake_len
    mask = os.urandom(4)
    hdr = bytes([0x80 | opcode])
    if n < 126: hdr += bytes([0x80 | n])
    elif n < 65536: hdr += bytes([0x80 | 126]) + struct.pack(">H", n)
    else: hdr += bytes([0x80 | 127]) + struct.pack(">Q", n)
    body = bytes(b ^ mask[i % 4] for i, b in enumerate(payload))
    return hdr + mask + body

_dead = set()

def _has_close(d):
    # 받은 바이트를 프레임 단위로 훑어 닫기 프레임(opcode 8)이 있는지 본다.
    # 서버는 접속 직후 ID 프레임(0x82)을 보내므로, 그 뒤에 닫기 프레임이 붙어 오는 경우가 있다.
    i = 0
    while i + 2 <= len(d):
        op = d[i] & 0x0F; n = d[i + 1] & 0x7F; i += 2
        if n == 126:
            if i + 2 > len(d): break
            n = struct.unpack(">H", d[i:i + 2])[0]; i += 2
        elif n == 127:
            if i + 8 > len(d): break
            n = struct.unpack(">Q", d[i:i + 8])[0]; i += 8
        if op == 8:
            return True
        i += n
    return False

def alive(s):
    # 서버가 끊은 연결: 빈 수신(FIN), 오류(RST), 또는 WebSocket 닫기 프레임(0x88)을 받은 경우.
    # 닫기 프레임은 데이터라서 예전처럼 "뭔가 받았으면 열림"으로 세면 이미 끊은 연결도 열린 것으로 잘못 센다.
    if id(s) in _dead:
        return False
    try:
        s.setblocking(False)
        d = s.recv(65536)
        dead = d == b"" or _has_close(d)
    except BlockingIOError:
        dead = False
    except OSError:
        dead = True
    if dead:
        _dead.add(id(s))
    return not dead

def check_server(tag):
    t = time.time()
    try:
        s = ws_connect(3); s.close()
        print(f"  [{tag}] server answers a fresh handshake in {1000*(time.time()-t):.0f} ms")
    except Exception as e:
        print(f"  [{tag}] fresh handshake FAILED: {e}")

def t_conn_flood(n=600):
    print(f"1) TCP connection flood: {n} sockets, no handshake")
    socks = []
    for i in range(n):
        try: socks.append(socket.create_connection((HOST, PORT), timeout=2))
        except Exception as e: print("   connect fail at", i, e); break
    print(f"   opened {len(socks)}")
    check_server("during flood")
    time.sleep(7)
    still = sum(alive(s) for s in socks)
    print(f"   after 7 s: {still} still open (expect 0: handshake timeout 5 s)")
    for s in socks: s.close()

def t_idle_ws(n=450):
    print(f"2) {n} WebSocket connections that never say hello (server limit 400)")
    socks = []; t = time.time()
    for i in range(n):
        try: socks.append(ws_connect())
        except Exception as e: print("   ws fail at", i, e); break
    print(f"   upgraded {len(socks)} in {time.time()-t:.1f} s (if this is over 10 s, the first ones already hit the no-hello timeout)")
    time.sleep(2)
    print(f"   after 2 s: {sum(alive(s) for s in socks)} open (expect <= 400: over-limit kicked)")
    check_server("while full")
    time.sleep(10)
    print(f"   after 12 s: {sum(alive(s) for s in socks)} open (expect 0: no-hello timeout 10 s)")
    for s in socks: s.close()

def t_big_frame():
    print("3) oversized frames")
    s = ws_connect()
    s.sendall(frame(b"", fake_len=200 * 1024 * 1024)[:14])  # 헤더만: 200MB 라고 주장
    s.sendall(os.urandom(70000))
    time.sleep(1)
    print("   200MB-claim frame -> connection", "still open (BAD?)" if alive(s) else "closed (good)")
    s.close()
    s = ws_connect()
    try:
        s.sendall(frame(os.urandom(1 << 20)))  # 실제 1MB
    except OSError: pass
    time.sleep(1)
    print("   real 1MB frame -> connection", "still open (BAD?)" if alive(s) else "closed (good)")
    s.close()

def t_garbage(n=50):
    print(f"4) {n} connections sending random binary/text frames")
    socks = [ws_connect() for _ in range(n)]
    for s in socks:
        for _ in range(30):
            try: s.sendall(frame(os.urandom(int.from_bytes(os.urandom(1), "big") + 1), opcode=2 if os.urandom(1)[0] & 1 else 1))
            except OSError: break
    time.sleep(1)
    check_server("after garbage")
    print(f"   {sum(alive(s) for s in socks)} of {n} garbage senders still open (dropped later by no-hello timeout)")
    for s in socks: s.close()

def t_slowloris(n=100):
    print(f"5) slowloris: {n} connections sending the handshake 1 byte / 0.5 s")
    socks = [socket.create_connection((HOST, PORT), timeout=2) for _ in range(n)]
    hb = hs_bytes()
    t0 = time.time(); i = 0
    while time.time() - t0 < 8:
        for s in socks:
            try: s.sendall(hb[i:i+1])
            except OSError: pass
        i += 1; time.sleep(0.5)
    print(f"   after 8 s: {sum(alive(s) for s in socks)} open (expect 0: handshake timeout 5 s)")
    for s in socks: s.close()

def t_churn(n=1500):
    print(f"6) connect/close churn: {n} quick WebSocket open+close")
    t = time.time(); ok = 0
    for i in range(n):
        try:
            s = ws_connect(3); s.close(); ok += 1
        except Exception: pass
    print(f"   {ok}/{n} in {time.time()-t:.1f} s")
    check_server("after churn")

TESTS = [t_conn_flood, t_idle_ws, t_big_frame, t_garbage, t_slowloris, t_churn]
if len(sys.argv) > 1: # 하나만: python3 tools/net_abuse.py 2
    TESTS = [TESTS[int(a) - 1] for a in sys.argv[1:]]
for f in TESTS:
    try: f()
    except Exception as e: print("   test error:", e)
    time.sleep(2)
check_server("final")
