#!/usr/bin/env python3
"""Gapday 오리지널 사운드 합성기 (numpy + ffmpeg).

외부 음원 없이 모든 효과음·옹알이 음절·배경음을 수식으로 만든다 → 라이선스 걱정 없음, 같은 입력이면 같은 결과.
사용: python3 tools/audio/synth.py [sfx|voice|bgm|all]
출력: assets/audio/{sfx,voice,bgm}/*.ogg
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 32000
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "audio")
rng = np.random.default_rng(1313)


# ───────────────────────── 기본 재료 ─────────────────────────
def t_of(dur):
    return np.arange(int(SR * dur)) / SR


def env_adsr(n, a=0.005, d=0.08, s=0.6, r=0.1):
    """n 샘플짜리 ADSR. 마지막 r 초는 릴리즈."""
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(0, n - a_n - d_n - r_n)
    e = np.concatenate([
        np.linspace(0, 1, max(a_n, 1), endpoint=False),
        np.linspace(1, s, max(d_n, 1), endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, max(r_n, 1)),
    ])
    return np.pad(e, (0, max(0, n - len(e))))[:n]


def env_exp(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def osc(freq, dur, kind="sine", phase=0.0):
    """freq 는 숫자 또는 샘플별 배열(글라이드)."""
    n = int(SR * dur)
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,)) if np.ndim(freq) else np.full(n, float(freq))
    ph = 2 * np.pi * np.cumsum(f) / SR + phase
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "square":  # 부드러운 사각파(홀수 배음 몇 개)
        return sum(np.sin(ph * k) / k for k in (1, 3, 5, 7)) * 0.9
    if kind == "saw":
        return sum(np.sin(ph * k) / k * (-1) ** (k + 1) for k in range(1, 8)) * 0.6
    raise ValueError(kind)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(x, cutoff):
    """한 극 저역통과 (cutoff 는 숫자). 벡터화: 지수 이동평균을 IIR 로."""
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    # 짧은 효과음에만 쓰므로 루프 비용 허용
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def glide(f0, f1, dur, curve=1.0):
    n = int(SR * dur)
    k = np.linspace(0, 1, n) ** curve
    return f0 * (f1 / f0) ** k


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, sec, total):
    out = np.zeros(int(SR * total))
    s = int(SR * sec)
    e = min(len(out), s + len(x))
    out[s:e] += x[:e - s]
    return out


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def reverb_ir(dur=1.4, decay=0.35, bright=0.5):
    n = int(SR * dur)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / (decay * SR))
    ir = lowpass(ir, 2500 + 5000 * bright) if n < 80000 else ir
    ir[0] = 0
    return ir / np.sqrt(np.sum(ir ** 2))


def convolve(x, ir):
    n = len(x) + len(ir) - 1
    size = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:n]


def wet(x, amount=0.18, ir=None):
    ir = reverb_ir() if ir is None else ir
    return mix(x, convolve(x, ir) * amount)


def norm(x, peak=0.89):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def fade_out(x, sec=0.02):
    n = min(len(x), int(SR * sec))
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def write_ogg(path, x, stereo=None, q=4):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = stereo if stereo is not None else x[:, None]
    data = np.clip(data, -1, 1)
    pcm = (data * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        tmp = tf.name
    with wave.open(tmp, "wb") as w:
        w.setnchannels(pcm.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    os.unlink(tmp)


# ───────────────────────── 악기 ─────────────────────────
def pluck(freq, dur, bright=0.6, decay=0.45):
    """뜯는 현(우쿨렐레·피치카토): 높은 배음일수록 빨리 사라지는 가산 합성."""
    t = t_of(dur)
    out = np.zeros_like(t)
    for k in range(1, 9):
        amp = (bright ** (k - 1)) / k
        out += amp * np.sin(2 * np.pi * freq * k * t * (1 + 0.0007 * k)) * np.exp(-t * (1 / decay) * (1 + 0.6 * k))
    out *= env_adsr(len(t), a=0.002, d=0.01, s=1.0, r=0.03)
    return out


def bell(freq, dur, ratio=3.5, index=2.0, decay=0.6):
    """오르골·셀레스타: FM 종소리."""
    t = t_of(dur)
    mod = np.sin(2 * np.pi * freq * ratio * t) * index * np.exp(-t / (decay * 0.5))
    return np.sin(2 * np.pi * freq * t + mod) * np.exp(-t / decay) * env_adsr(len(t), 0.001, 0.01, 1.0, 0.02)


def marimba(freq, dur):
    t = t_of(dur)
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.35) + 0.35 * np.sin(2 * np.pi * freq * 3.93 * t) * np.exp(-t / 0.06)
    return x * env_adsr(len(t), 0.001, 0.01, 1.0, 0.02)


def softlead(freq, dur, kind="tri", vib=5.0, depth=0.004):
    t = t_of(dur)
    f = freq * (1 + depth * np.sin(2 * np.pi * vib * t) * np.clip(t / 0.15, 0, 1))
    return osc(f, dur, kind) * env_adsr(len(t), 0.02, 0.08, 0.7, min(0.12, dur * 0.4))


def flute(freq, dur):
    t = t_of(dur)
    f = freq * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.2, 0, 1))
    x = osc(f, dur, "sine") + 0.18 * osc(f * 2, dur, "sine") + 0.03 * noise(dur)
    return x * env_adsr(len(t), 0.04, 0.1, 0.75, min(0.1, dur * 0.4))


def pad(freqs, dur):
    t = t_of(dur)
    x = np.zeros_like(t)
    for f in freqs:
        for det in (-0.004, 0.004):
            x += osc(f * (1 + det), dur, "tri")
    return x / (2 * len(freqs)) * env_adsr(len(t), 0.25, 0.3, 0.8, 0.35)


def kick(dur=0.25):
    t = t_of(dur)
    f = 50 + 110 * np.exp(-t / 0.035)
    return osc(f, dur) * np.exp(-t / 0.12)


def snare(dur=0.18, brush=False):
    t = t_of(dur)
    n = highpass(noise(dur), 900 if not brush else 1800)
    body = osc(190, dur) * np.exp(-t / 0.05)
    return (n * np.exp(-t / (0.07 if not brush else 0.11)) * (0.6 if brush else 0.9) + body * (0.0 if brush else 0.5))


def hat(dur=0.05, open_=False):
    t = t_of(dur if not open_ else 0.18)
    return highpass(noise(len(t) / SR), 6000) * np.exp(-t / (0.015 if not open_ else 0.06))


def shaker(dur=0.07):
    t = t_of(dur)
    return highpass(noise(dur), 4500) * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2


def woodblock(freq=900, dur=0.08):
    t = t_of(dur)
    return np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.018)


# ───────────────────────── 효과음 ─────────────────────────
def sfx_all():
    d = os.path.join(OUT, "sfx")
    S = {}
    ir_s = reverb_ir(0.6, 0.15)

    # UI
    S["ui_click"] = woodblock(1300, 0.06) * 0.8 + bell(2600, 0.06, 2.0, 0.5, 0.03) * 0.3
    S["ui_open"] = mix(at(bell(mtof(84), 0.25, 2, 0.6, 0.12), 0, 0.3), at(bell(mtof(91), 0.25, 2, 0.6, 0.12), 0.05, 0.3))
    S["ui_close"] = mix(at(bell(mtof(91), 0.2, 2, 0.5, 0.1), 0, 0.25), at(bell(mtof(84), 0.2, 2, 0.5, 0.1), 0.05, 0.25))
    S["ui_toggle"] = woodblock(1000, 0.05) + woodblock(1500, 0.05) * 0.5
    S["error"] = mix(at(softlead(mtof(52), 0.12, "square"), 0, 0.3), at(softlead(mtof(49), 0.16, "square"), 0.11, 0.3)) * 0.6
    # 상점
    coin = lambda f, tt: at(bell(f, 0.35, 1.5, 1.2, 0.16), tt, 0.45)
    S["buy"] = mix(coin(mtof(88), 0), coin(mtof(95), 0.06)) * 0.8
    S["sell"] = mix(coin(mtof(95), 0), coin(mtof(88), 0.05), coin(mtof(83), 0.1)) * 0.7
    whoosh = highpass(noise(0.32), 700) * np.sin(np.pi * np.linspace(0, 1, int(0.32 * SR))) ** 2
    S["reroll"] = mix(whoosh * 0.5, *[at(woodblock(800 + 120 * i, 0.05) * 0.5, 0.03 + 0.045 * i, 0.4) for i in range(5)])
    S["xp"] = mix(*[at(bell(mtof(72 + s), 0.2, 2, 0.8, 0.1), 0.04 * i, 0.4) for i, s in enumerate([0, 4, 7, 12])]) * 0.6
    S["levelup"] = wet(mix(*[at(bell(mtof(72 + s), 0.5, 3, 1.0, 0.25), 0.07 * i, 0.9) for i, s in enumerate([0, 4, 7, 12, 16])]) * 0.6, 0.25, ir_s)
    S["lock"] = woodblock(700, 0.07) + at(woodblock(1100, 0.07), 0.06, 0.13)[:int(0.07 * SR)] * 0
    S["lock"] = mix(woodblock(700, 0.07), at(woodblock(1150, 0.07), 0.07, 0.16))
    # 합성(별 오름): 반짝이 올라가는 아르페지오 + 종
    def sparkle(base, steps, gap, tail=0.8):
        return mix(*[at(bell(mtof(base + s), tail, 3.5, 1.5, 0.3), gap * i, tail + gap * len(steps)) for i, s in enumerate(steps)])
    S["merge"] = wet(sparkle(79, [0, 4, 7, 12, 16], 0.05) * 0.6, 0.3, ir_s)
    S["merge4"] = wet(mix(sparkle(74, [0, 4, 7, 11, 14, 19, 24], 0.06, 1.2) * 0.6, at(pad([mtof(62), mtof(66), mtof(69)], 1.4) * 0.25, 0.1, 1.6)), 0.35)
    S["item_get"] = wet(mix(at(bell(mtof(86), 0.4, 2.0, 1.0, 0.2), 0, 0.5), at(bell(mtof(93), 0.4, 2, 1, 0.2), 0.08, 0.5)) * 0.7, 0.2, ir_s)
    S["item_up"] = wet(sparkle(84, [0, 7, 12, 19], 0.06, 0.6) * 0.6, 0.25, ir_s)
    S["draft_pick"] = wet(mix(S["buy"], at(sparkle(81, [0, 5, 9], 0.05, 0.5), 0.08, 0.8)) * 0.7, 0.2, ir_s)
    S["augment"] = wet(mix(*[at(bell(mtof(n), 1.0, 2.0, 1.5, 0.5) * 0.5, 0.09 * i, 1.6) for i, n in enumerate([67, 71, 74, 79, 83])]), 0.4)
    S["timer_tick"] = woodblock(1600, 0.05) * 0.7
    S["card_flick"] = highpass(noise(0.05), 2500) * env_exp(int(0.05 * SR), 0.012) * 0.8
    # 라운드·전투 시작
    S["round_start"] = wet(mix(whoosh, at(bell(mtof(76), 0.6, 2, 1, 0.3) * 0.5, 0.12, 0.9)), 0.2, ir_s)
    horn = lambda m, s, dur: at(softlead(mtof(m), dur, "saw", 6, 0.006) * 0.4, s, 0.9)
    S["fight_start"] = wet(mix(horn(67, 0, 0.12), horn(67, 0.14, 0.12), horn(74, 0.28, 0.45), at(kick(0.3), 0.28, 0.9) * 0.8, at(snare(0.2) * 0.4, 0.28, 0.9)), 0.25, ir_s)
    # 승패 징글
    def jingle(notes, gap, inst=bell, tail=0.5, amt=0.3):
        tot = gap * len(notes) + tail + 0.3
        return wet(mix(*[at(inst(mtof(n), tail) * 0.5, gap * i, tot) for i, n in enumerate(notes)]), amt)
    S["win"] = jingle([72, 76, 79, 84, 88], 0.08, lambda f, d: bell(f, d, 2, 1.2, 0.35))
    S["lose"] = jingle([67, 63, 60, 55], 0.14, lambda f, d: softlead(f, d * 0.8, "tri"), 0.5, 0.25) * 0.8
    S["draw"] = jingle([67, 67], 0.16, lambda f, d: softlead(f, d * 0.6, "tri"), 0.35, 0.2) * 0.7
    S["game_win"] = jingle([60, 64, 67, 72, 76, 79, 84, 88, 91], 0.07, lambda f, d: bell(f, d, 3, 1.4, 0.5), 1.2, 0.4)
    S["game_over"] = jingle([72, 71, 67, 64, 60], 0.18, lambda f, d: bell(f, d, 2, 0.8, 0.5), 1.0, 0.35) * 0.8
    S["hand_reveal"] = wet(mix(*[at(S["card_flick"], 0.06 * i, 0.9) for i in range(5)], at(sparkle(84, [0, 4, 7, 12], 0.04, 0.5) * 0.5, 0.3, 0.9)), 0.2, ir_s)

    # 전투
    thud = lambda f: osc(glide(f * 1.8, f, 0.12), 0.12) * env_exp(int(0.12 * SR), 0.03)
    S["hit"] = mix(thud(120) * 0.8, highpass(noise(0.05), 1500) * env_exp(int(0.05 * SR), 0.01) * 0.5)
    S["hit2"] = mix(thud(150) * 0.8, highpass(noise(0.05), 2000) * env_exp(int(0.05 * SR), 0.008) * 0.5)
    S["hit_magic"] = mix(bell(mtof(81), 0.2, 1.41, 2.5, 0.08) * 0.6, thud(200) * 0.3)
    S["crit"] = wet(mix(thud(90), highpass(noise(0.1), 1200) * env_exp(int(0.1 * SR), 0.03) * 0.7, at(bell(mtof(96), 0.25, 2, 1, 0.1) * 0.4, 0.01, 0.3)), 0.15, ir_s)
    S["shoot"] = osc(glide(1400, 500, 0.12), 0.12, "tri") * env_exp(int(0.12 * SR), 0.05) * 0.6
    S["death"] = wet(mix(highpass(noise(0.35), 400) * np.sin(np.pi * np.linspace(0, 1, int(0.35 * SR))) * 0.5, osc(glide(500, 120, 0.3), 0.3, "tri") * env_exp(int(0.3 * SR), 0.12) * 0.5), 0.2, ir_s)
    S["revive"] = wet(sparkle(76, [0, 7, 12, 19, 24], 0.05, 0.6) * 0.6, 0.3)
    S["miss"] = highpass(noise(0.15), 2500) * np.sin(np.pi * np.linspace(0, 1, int(0.15 * SR))) * 0.4
    S["poison"] = mix(*[at(osc(glide(300 + 80 * i, 700 + 80 * i, 0.07), 0.07) * env_exp(int(0.07 * SR), 0.03) * 0.4, 0.05 * i, 0.3) for i in range(3)])
    S["bleed"] = lowpass(noise(0.18), 900) * env_exp(int(0.18 * SR), 0.05) * 0.9
    S["slow"] = osc(glide(600, 300, 0.25), 0.25, "sine") * env_exp(int(0.25 * SR), 0.1) * 0.5
    # 스킬 10종
    S["sk_strike"] = mix(highpass(noise(0.16), 1800) * np.sin(np.pi * np.linspace(0, 1, int(0.16 * SR))) ** 0.5 * 0.6, at(thud(110), 0.1, 0.3))
    S["sk_cleave"] = wet(mix(highpass(noise(0.3), 900) * np.sin(np.pi * np.linspace(0, 1, int(0.3 * SR))) * 0.7, at(thud(80), 0.2, 0.45), at(thud(100) * 0.6, 0.24, 0.45)), 0.15, ir_s)
    S["sk_bolt"] = wet(mix(osc(glide(300, 1600, 0.25, 0.5), 0.25, "saw") * env_adsr(int(0.25 * SR), 0.01, 0.05, 0.6, 0.08) * 0.35, at(bell(mtof(88), 0.3, 1.41, 3, 0.12) * 0.4, 0.2, 0.55)), 0.2, ir_s)
    S["sk_leap"] = mix(osc(glide(250, 900, 0.22), 0.22, "tri") * env_adsr(int(0.22 * SR), 0.01, 0.05, 0.7, 0.05) * 0.4, at(kick(0.3) * 0.9, 0.24, 0.55), at(lowpass(noise(0.25), 600) * env_exp(int(0.25 * SR), 0.08) * 0.6, 0.24, 0.55))
    S["sk_shield"] = wet(mix(*[at(bell(mtof(n), 0.7, 1.0, 0.6, 0.35) * 0.35, 0.03 * i, 0.9) for i, n in enumerate([60, 67, 72, 76])], pad([mtof(60), mtof(67)], 0.6) * 0.25), 0.3)
    S["sk_heal"] = wet(mix(*[at(bell(mtof(n), 0.6, 2.0, 0.8, 0.3) * 0.35, 0.07 * i, 1.0) for i, n in enumerate([72, 76, 79, 84, 88])]), 0.35)
    S["sk_stun"] = wet(mix(thud(140), at(mix(*[at(bell(mtof(91 + s), 0.25, 1.4, 1.2, 0.1) * 0.3, 0.07 * i, 0.5) for i, s in enumerate([0, 3, 0, 3])]), 0.05, 0.6)), 0.2, ir_s)
    S["sk_dot"] = wet(mix(*[at(osc(glide(180 + 60 * i, 420 + 60 * i, 0.12), 0.12, "tri") * env_exp(int(0.12 * SR), 0.05) * 0.4, 0.06 * i, 0.6) for i in range(5)], lowpass(noise(0.5), 500) * 0.25 * np.sin(np.pi * np.linspace(0, 1, int(0.5 * SR)))), 0.25)
    S["sk_gold"] = mix(*[coin(mtof(n), 0.05 * i) for i, n in enumerate([84, 88, 91, 96])]) * 0.6
    S["sk_rally"] = wet(mix(horn(62, 0, 0.18), horn(69, 0.18, 0.4), at(snare(0.2) * 0.4, 0.18, 0.9), at(kick(0.25) * 0.6, 0.0, 0.9)), 0.3)

    for k, v in S.items():
        write_ogg(os.path.join(d, k + ".ogg"), norm(fade_out(v), 0.85 if not k.startswith("ui") else 0.7))
    print("sfx", len(S))


# ───────────────────────── 옹알이 음절 ─────────────────────────
# 모음 포먼트(F1,F2,F3) — 귀여운 목소리라 실제보다 조금 높게
VOWELS = {"a": (850, 1450, 2800), "e": (520, 2100, 2900), "i": (330, 2500, 3300), "o": (560, 1000, 2700), "u": (380, 900, 2500)}


def formant_voice(f0, vowel, dur, cons=None):
    """성대 펄스(배음 묶음)에 모음 포먼트 무게를 줘서 '아/에/이/오/우' 느낌. f0 는 MIDI 60 기준, 재생 때 pitch 로 바꿈."""
    t = t_of(dur)
    f = f0 * (1 + 0.04 * np.sin(2 * np.pi * 7 * t)) * glide(1.06, 0.97, dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    F = VOWELS[vowel]
    x = np.zeros_like(t)
    for k in range(1, 28):
        hk = f0 * k
        w = sum(np.exp(-((hk - fm) / (90 + 0.06 * fm)) ** 2) * g for fm, g in zip(F, (1.0, 0.7, 0.3)))
        x += w * np.sin(ph * k) / (1 + 0.15 * k)
    x *= env_adsr(len(t), 0.012, 0.03, 0.8, 0.04)
    if cons == "p":   # 짧은 파열
        x = mix(highpass(noise(0.015), 1500) * 0.5, at(x, 0.012, dur))
    elif cons == "m":  # 콧소리로 시작
        x = mix(osc(f0, 0.03) * env_adsr(int(0.03 * SR), 0.005, 0.01, 0.8, 0.01) * 0.5, at(x, 0.02, dur))
    elif cons == "t":
        x = mix(highpass(noise(0.01), 3000) * 0.6, at(x, 0.008, dur))
    return x


def voice_all():
    d = os.path.join(OUT, "voice")
    f0 = mtof(60)
    n = 0
    for v in VOWELS:
        for c in (None, "p", "m", "t"):
            x = formant_voice(f0, v, 0.11, c)
            write_ogg(os.path.join(d, "syl_%s%s.ogg" % (c or "", v)), norm(fade_out(x, 0.015), 0.8), q=3)
            n += 1
    print("voice", n)


# ───────────────────────── 배경음 ─────────────────────────
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUAL = {"maj": [0, 4, 7], "maj7": [0, 4, 7, 11], "m": [0, 3, 7], "m7": [0, 3, 7, 10], "7": [0, 4, 7, 10],
        "6": [0, 4, 7, 9], "m6": [0, 3, 7, 9], "9": [0, 4, 7, 10, 14], "sus": [0, 5, 7], "dim": [0, 3, 6]}


def chord(sym):
    """'Fmaj7', 'Bbm7', 'C#m' → (근음 MIDI 피치클래스, 간격들)"""
    r = NOTE[sym[0]]
    i = 1
    if len(sym) > 1 and sym[1] in "#b":
        r += 1 if sym[1] == "#" else -1
        i = 2
    q = sym[i:] or "maj"
    return r % 12, QUAL[q]


class Song:
    def __init__(self, bpm, beats_per_bar, bars, swing=0.0):
        self.bpm, self.bpb, self.bars, self.swing = bpm, beats_per_bar, bars, swing
        self.beat = 60.0 / bpm
        self.len = self.beat * beats_per_bar * bars
        self.tail = 2.5
        self.n = int(SR * (self.len + self.tail))
        self.tracks = {}

    def time(self, bar, beat):
        b = beat
        frac = b - int(b)
        if self.swing and abs(frac - 0.5) < 1e-6:
            b = int(b) + 0.5 + self.swing / 2
        return (bar * self.bpb + b) * self.beat

    def add(self, track, x, sec, gain=1.0, pan=0.0):
        buf = self.tracks.setdefault(track, [np.zeros(self.n), pan])[0]
        s = int(SR * sec)
        e = min(self.n, s + len(x))
        if e > s:
            buf[s:e] += x[:e - s] * gain

    def render(self, rev=0.22, levels=None):
        L = np.zeros(self.n)
        R = np.zeros(self.n)
        ir = reverb_ir(2.0, 0.55)
        for name, (buf, pan) in self.tracks.items():
            g = (levels or {}).get(name, 1.0)
            L += buf * g * (1 - max(0, pan))
            R += buf * g * (1 + min(0, pan))
        send = convolve((L + R) / 2, ir)[:self.n] * rev
        L, R = L + send, R + send
        # 이음매 없는 반복: 끝에서 넘친 꼬리(잔향·여음)를 처음에 겹친다
        loop = int(SR * self.len)
        for ch in (L, R):
            ch[:self.n - loop] += ch[loop:]
        L, R = L[:loop], R[:loop]
        m = max(np.max(np.abs(L)), np.max(np.abs(R)))
        return np.stack([L, R], 1) / m * 0.8


def melody_from(prog, scale, seed, rhythm_bank, base=72, rng_=None):
    """2마디 동기(rhythm) 반복으로 AABA' 구조의 선율을 만든다. 강박 = 화음음, 약박 = 음계 이웃음."""
    r = np.random.default_rng(seed)
    notes = []  # (bar, beat, dur, midi)
    motifs = {}
    prev = base
    for bar, sym in enumerate(prog):
        root, iv = chord(sym)
        tones = sorted({(root + i) % 12 for i in iv})
        sec = (bar // 4) % 4
        key = ("A" if sec in (0, 1, 3) else "B", bar % 4)
        if key in motifs and not (sec == 3 and bar % 4 == 3):
            rh, contour = motifs[key]
        else:
            rh = rhythm_bank[r.integers(len(rhythm_bank))]
            contour = r.integers(-3, 4, len(rh))
            motifs[key] = (rh, contour)
        for (beat, dur), c in zip(rh, contour):
            strong = abs(beat - round(beat)) < 1e-6 and int(beat) % 2 == 0
            cand = [m for m in range(base - 7, base + 13) if (m % 12) in (tones if strong else scale)]
            target = prev + int(c)
            m = min(cand, key=lambda q: abs(q - target) + 0.01 * r.random())
            notes.append((bar, beat, dur, m))
            prev = m
        if sec == 3 and bar % 4 == 3:  # 마지막 마디: 으뜸화음 근음으로 착지
            notes[-1] = (notes[-1][0], notes[-1][1], notes[-1][2], min(range(base - 5, base + 8), key=lambda q: (q % 12 != root, abs(q - prev))))
    return notes


def scale_of(root, mode):
    modes = {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10],
             "phrygian": [0, 1, 3, 5, 7, 8, 10], "harmonic": [0, 2, 3, 5, 7, 8, 11], "pent": [0, 2, 4, 7, 9]}
    return sorted({(root + i) % 12 for i in modes[mode]})


def comp(song, prog, inst, octave=60, pattern=((0, 1.5), (2, 1.5)), track="comp", gain=0.25, pan=0.0):
    for bar, sym in enumerate(prog):
        root, iv = chord(sym)
        for beat, dur in pattern:
            for i in iv[:4]:
                m = octave + ((root + i - octave % 12) % 12)
                song.add(track, inst(mtof(m), dur * song.beat), song.time(bar, beat), gain / len(iv[:4]) * 2.2, pan)


def bassline(song, prog, inst, pattern, track="bass", gain=0.5, octave=36):
    for bar, sym in enumerate(prog):
        root, iv = chord(sym)
        for beat, dur, deg in pattern:
            m = octave + (root + (iv[deg % len(iv)] if deg >= 0 else 0)) % 12 + (12 if deg == 9 else 0)
            song.add(track, inst(mtof(m), dur * song.beat), song.time(bar, beat), gain)


def drums(song, pattern, track="drums", gain=0.5, fill_every=8):
    """pattern: {악기: [박자...]}"""
    kit = {"k": lambda: kick() * 0.9, "s": lambda: snare() * 0.6, "b": lambda: snare(0.25, True) * 0.5,
           "h": lambda: hat() * 0.3, "o": lambda: hat(open_=True) * 0.25, "sh": lambda: shaker() * 0.35,
           "w": lambda: woodblock(950) * 0.35, "w2": lambda: woodblock(700) * 0.35}
    cache = {k: f() for k, f in kit.items()}
    for bar in range(song.bars):
        for k, beats in pattern.items():
            for b in beats:
                song.add(track, cache[k], song.time(bar, b), gain * (0.85 + 0.3 * rng.random()))
        if fill_every and bar % fill_every == fill_every - 1:
            for i in range(4):
                song.add(track, cache["s"] * (0.5 + 0.15 * i), song.time(bar, song.bpb - 1 + i * 0.25), gain)


def play_melody(song, notes, inst, track="lead", gain=0.4, pan=0.0, octave_shift=0):
    for bar, beat, dur, m in notes:
        song.add(track, inst(mtof(m + octave_shift), dur * song.beat * 1.05), song.time(bar, beat), gain, pan)


RH_CALM = [[(0, 1), (1, 0.5), (1.5, 0.5), (2, 2)], [(0, 1.5), (1.5, 0.5), (2, 1), (3, 1)], [(0, 0.5), (0.5, 0.5), (1, 1), (2, 1.5), (3.5, 0.5)], [(0, 2), (2, 1), (3, 1)]]
RH_WALTZ = [[(0, 1), (1, 1), (2, 1)], [(0, 2), (2, 1)], [(0, 1.5), (1.5, 0.5), (2, 1)], [(0, 3)]]
RH_BUSY = [[(0, 0.5), (0.5, 0.5), (1, 0.5), (1.5, 0.5), (2, 1), (3, 0.5), (3.5, 0.5)], [(0, 0.75), (0.75, 0.75), (1.5, 0.5), (2, 1), (3, 1)], [(0, 1), (1, 0.5), (1.5, 0.5), (2, 0.5), (2.5, 0.5), (3, 1)], [(0, 0.5), (0.5, 1), (1.5, 0.5), (2, 2)]]


def bgm_title():
    # 오르골 왈츠 + 피치카토 + 은은한 패드, 재즈 화음(카드 테이블 느낌)
    prog = ["Fmaj7", "Dm7", "Gm7", "C7", "Fmaj7", "Am7", "Bbmaj7", "C7"] * 2
    s = Song(96, 3, len(prog))
    sc = scale_of(5, "major")
    mel = melody_from(prog, sc, 7, RH_WALTZ, base=79)
    play_melody(s, mel, lambda f, d: bell(f, d + 0.6, 3.5, 1.4, 0.7), "lead", 0.45, 0.15)
    bassline(s, prog, lambda f, d: pluck(f, d + 0.3, 0.5, 0.3), [(0, 1, 0)], gain=0.55, octave=41)
    comp(s, prog, lambda f, d: pluck(f, d, 0.7, 0.2), 60, ((1, 0.8), (2, 0.8)), gain=0.22, pan=-0.2)
    for bar, sym in enumerate(prog):
        r, iv = chord(sym)
        s.add("pad", pad([mtof(60 + (r + i - 0) % 12) for i in iv[:3]], s.beat * 3), s.time(bar, 0), 0.18)
    return s.render(0.3)


def bgm_planning():
    # 준비 단계: 스윙 라운지 — 마림바 선율, 우쿨렐레 반주, 브러시 드럼
    prog = ["Bbmaj7", "Gm7", "Cm7", "F7", "Dm7", "G7", "Cm7", "F7"] * 2
    s = Song(92, 4, len(prog), swing=0.33)
    sc = scale_of(10, "major")
    mel = melody_from(prog, sc, 21, RH_CALM, base=76)
    play_melody(s, mel, marimba, "lead", 0.5, 0.1)
    bassline(s, prog, lambda f, d: pluck(f, d + 0.2, 0.45, 0.35), [(0, 1, 0), (1, 1, 2), (2, 1, 1), (3, 1, 2)], gain=0.5, octave=34)
    comp(s, prog, lambda f, d: pluck(f, d, 0.8, 0.15), 58, ((1, 0.5), (2.5, 0.5), (3, 0.5)), gain=0.2, pan=-0.25)
    drums(s, {"b": [1, 3], "sh": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], "k": [0, 2.5]}, gain=0.4, fill_every=0)
    return s.render(0.2)


def bgm_combat():
    # 전투: 통통 튀는 장난감 밴드
    prog = ["Am", "F", "C", "G", "Am", "F", "Dm7", "E7"] * 2
    s = Song(128, 4, len(prog))
    sc = scale_of(9, "minor")
    mel = melody_from(prog, sc, 33, RH_BUSY, base=76)
    play_melody(s, mel, lambda f, d: softlead(f, d, "square", 6, 0.003), "lead", 0.28, 0.1)
    play_melody(s, mel, lambda f, d: bell(f, d + 0.2, 2, 0.8, 0.2), "lead2", 0.18, -0.1, 12)
    bassline(s, prog, lambda f, d: pluck(f, d, 0.6, 0.2), [(0, 0.5, 0), (0.5, 0.5, 9), (1.5, 0.5, 0), (2, 0.5, 2), (3, 0.5, 0), (3.5, 0.5, 1)], gain=0.55, octave=33)
    comp(s, prog, lambda f, d: pluck(f, d, 0.9, 0.08), 60, ((0.5, 0.25), (1.5, 0.25), (2.5, 0.25), (3.5, 0.25)), gain=0.16, pan=-0.3)
    drums(s, {"k": [0, 1.5, 2, 3], "s": [1, 3], "h": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], "w": [0.75, 2.75]}, gain=0.45)
    return s.render(0.16)


BOSS_LANDS = {
    # 같은 선율을 땅마다 조·선법·악기만 바꿈
    "meadow": dict(root=2, mode="dorian", lead="flute", tempo=138, drums="toy"),
    "desert": dict(root=9, mode="phrygian", lead="pluck", tempo=132, drums="hand"),
    "forest": dict(root=4, mode="minor", lead="marimba", tempo=144, drums="war"),
    "cave": dict(root=1, mode="harmonic", lead="bell", tempo=128, drums="echo"),
    "swamp": dict(root=7, mode="minor", lead="wobble", tempo=122, drums="swing"),
}


def bgm_boss(land):
    cfg = BOSS_LANDS[land]
    r = cfg["root"]
    names = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    i = lambda k: names[(r + k) % 12]
    prog = [i(0) + "m", i(8), i(5) + "m", i(7) + "7", i(0) + "m", i(10), i(8), i(7) + "7"] * 2
    s = Song(cfg["tempo"], 4, len(prog), swing=0.25 if cfg["drums"] == "swing" else 0.0)
    sc = scale_of(r, cfg["mode"])
    mel = melody_from(prog, sc, 99, RH_BUSY, base=74 + (r - 2 if r <= 6 else r - 14))
    leads = {
        "flute": lambda f, d: flute(f, d),
        "pluck": lambda f, d: pluck(f, d + 0.25, 0.85, 0.3),
        "marimba": marimba,
        "bell": lambda f, d: bell(f, d + 0.5, 2.0, 1.2, 0.45),
        "wobble": lambda f, d: softlead(f, d, "saw", 3.5, 0.015),
    }
    play_melody(s, mel, leads[cfg["lead"]], "lead", 0.38 if cfg["lead"] != "wobble" else 0.22, 0.1)
    bassline(s, prog, lambda f, d: osc(f, d, "tri") * env_adsr(int(SR * d), 0.005, 0.05, 0.6, 0.05), [(0, 0.75, 0), (0.75, 0.75, 0), (1.5, 0.5, 9), (2, 0.75, 0), (2.75, 0.75, 2), (3.5, 0.5, 1)], gain=0.55, octave=31 + r)
    comp(s, prog, lambda f, d: pad([f], d), 57, ((0, 4),), gain=0.22)
    kits = {
        "toy": {"k": [0, 2, 2.5], "s": [1, 3], "h": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]},
        "hand": {"k": [0, 1.5, 2.5], "w": [1, 3], "w2": [0.5, 1.75, 2.25, 3.5], "sh": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]},
        "war": {"k": [0, 0.75, 1.5, 2, 2.75, 3.5], "s": [1, 3], "o": [3.5]},
        "echo": {"k": [0, 2.5], "s": [1, 3], "w": [0.5, 2], "h": [1.5, 3.5]},
        "swing": {"k": [0, 2.5], "b": [1, 3], "h": [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]},
    }
    drums(s, kits[cfg["drums"]], gain=0.5)
    return s.render(0.3 if land == "cave" else 0.18)


def bgm_result():
    prog = ["C", "Am7", "Fmaj7", "G", "Em7", "Am7", "Dm7", "G7"]
    s = Song(80, 4, len(prog))
    mel = melody_from(prog, scale_of(0, "major"), 5, RH_CALM, base=79)
    play_melody(s, mel, lambda f, d: bell(f, d + 0.8, 3.5, 1.2, 0.8), "lead", 0.45)
    for bar, sym in enumerate(prog):
        r, iv = chord(sym)
        s.add("pad", pad([mtof(55 + (r + i - 7) % 12) for i in iv[:4]], s.beat * 4), s.time(bar, 0), 0.25)
    bassline(s, prog, lambda f, d: pluck(f, d + 0.4, 0.4, 0.5), [(0, 2, 0), (2, 2, 2)], gain=0.45, octave=36)
    return s.render(0.35)


def bgm_all():
    d = os.path.join(OUT, "bgm")
    jobs = {"title": bgm_title, "planning": bgm_planning, "combat": bgm_combat, "result": bgm_result}
    for land in BOSS_LANDS:
        jobs["boss_" + land] = (lambda l: (lambda: bgm_boss(l)))(land)
    for name, f in jobs.items():
        st = f()
        write_ogg(os.path.join(d, name + ".ogg"), None, stereo=st, q=2)
        print("bgm", name, "%.1fs" % (len(st) / SR))


# ───────────────────────── 유닛별 스킬 소리 · 스킨 장식 소리 ─────────────────────────
def sfx_skills():
    """유닛 개성 스킬 소리(sk_*) + 스킨 장식(ss_*). 기존 효과음은 건드리지 않고 이 소리들만 쓴다."""
    d = os.path.join(OUT, "sfx")
    S = {}
    ir_s = reverb_ir(0.6, 0.15)
    ir_l = reverb_ir(1.4, 0.35)
    lin = lambda dur: np.linspace(0, 1, int(dur * SR))
    hump = lambda dur, pw=1.0: np.sin(np.pi * lin(dur)) ** pw
    thud = lambda f, dur=0.14: osc(glide(f * 1.8, f, dur), dur) * env_exp(int(dur * SR), 0.035)
    whoosh = lambda dur, hp=700: highpass(noise(dur), hp) * hump(dur, 2)
    def tone(f0, f1, dur, kind="sine", tau=None):
        x = osc(glide(f0, f1, dur), dur, kind)
        return x * (env_exp(int(dur * SR), tau) if tau else env_adsr(int(dur * SR), 0.005, 0.05, 0.7, dur * 0.3))
    def coin(m, t0):
        return at(bell(mtof(m), 0.35, 1.5, 1.2, 0.16), t0, t0 + 0.4)

    S["sk_toy"] = mix(whoosh(0.18, 1500) * 0.5, at(tone(900, 1500, 0.1, "square", 0.04) * 0.25, 0.1, 0.3), at(thud(220) * 0.6, 0.12, 0.3))
    S["sk_pinecone"] = mix(*[at(mix(woodblock(620 + 90 * i, 0.07), osc(glide(900, 300, 0.08), 0.08, "tri") * env_exp(int(0.08 * SR), 0.03) * 0.4), 0.07 * i, 0.4) for i in range(3)])
    S["sk_gallop"] = mix(*[at(mix(thud(90 + 20 * (i % 2), 0.1) * 0.8, lowpass(noise(0.06), 800) * env_exp(int(0.06 * SR), 0.02) * 0.4), 0.09 * i, 0.5) for i in range(5)])
    S["sk_pound"] = wet(mix(kick(0.35) * 1.1, lowpass(noise(0.4), 500) * env_exp(int(0.4 * SR), 0.12) * 0.8, thud(70, 0.3) * 0.6), 0.15, ir_s)
    S["sk_howl"] = wet(np.concatenate([osc(glide(420, 760, 0.35, 0.6), 0.35, "tri"), osc(glide(760, 560, 0.45), 0.45, "tri")]) * hump(0.8, 0.6) * 0.45, 0.4, ir_l)
    S["sk_clang"] = wet(mix(bell(mtof(81), 0.6, 2.76, 3.0, 0.25) * 0.5, bell(mtof(88), 0.5, 3.1, 2.0, 0.2) * 0.35, highpass(noise(0.05), 3000) * env_exp(int(0.05 * SR), 0.01) * 0.5), 0.25, ir_s)
    S["sk_mushroom"] = wet(mix(*[at(tone(260 + 70 * i, 520 + 70 * i, 0.09, "sine", 0.035) * 0.6, 0.08 * i, 0.5) for i in range(4)], lowpass(noise(0.4), 700) * hump(0.4) * 0.2), 0.2, ir_s)
    S["sk_snore"] = mix(lowpass(noise(0.5), 300) * hump(0.5, 1.5) * 0.9 * (1 + 0.6 * np.sin(2 * np.pi * 34 * lin(0.5) * 0.5)), at(osc(glide(500, 900, 0.35), 0.35, "sine") * hump(0.35) * 0.25, 0.55, 0.95))
    S["sk_royal"] = wet(mix(whoosh(0.25, 900) * 0.5, at(softlead(mtof(72), 0.12, "saw") * 0.3, 0.05, 0.6), at(softlead(mtof(79), 0.3, "saw") * 0.3, 0.17, 0.6)), 0.3, ir_s)
    S["sk_wrap"] = mix(*[at(highpass(noise(0.12), 2000) * hump(0.12) * 0.45, 0.09 * i, 0.5) for i in range(4)])
    S["sk_hiss"] = highpass(noise(0.4), 4000) * hump(0.4, 0.6) * 0.5
    S["sk_bite"] = mix(woodblock(500, 0.06) * 0.8, at(woodblock(380, 0.06) * 0.7, 0.04, 0.14), highpass(noise(0.03), 2500) * env_exp(int(0.03 * SR), 0.008) * 0.4)
    S["sk_feather"] = mix(*[at(highpass(noise(0.07), 1500) * hump(0.07) * 0.5, 0.05 * i, 0.5) for i in range(7)])
    S["sk_poke"] = mix(highpass(noise(0.06), 3000) * env_exp(int(0.06 * SR), 0.015) * 0.6, tone(1400, 700, 0.07, "tri", 0.025) * 0.5)
    S["sk_sweep"] = mix(whoosh(0.35, 500) * 0.7, at(thud(120) * 0.4, 0.25, 0.45))
    S["sk_spikes"] = mix(*[at(mix(highpass(noise(0.03), 3500) * env_exp(int(0.03 * SR), 0.006) * 0.6, tone(2000 + 300 * i, 1200, 0.03, "tri", 0.01) * 0.3), 0.035 * i, 0.4) for i in range(7)])
    S["sk_sand"] = wet(mix(lowpass(noise(0.7), 1200) * hump(0.7, 0.8) * 0.6, thud(80, 0.3) * 0.5, *[at(highpass(noise(0.03), 2500) * env_exp(int(0.03 * SR), 0.01) * 0.3, 0.1 + 0.08 * i, 0.8) for i in range(6)]), 0.2, ir_s)
    S["sk_roar"] = wet(mix(lowpass(osc(glide(140, 95, 0.7), 0.7, "saw"), 900) * hump(0.7, 0.5) * 0.55, lowpass(noise(0.7), 1200) * hump(0.7, 0.8) * 0.35), 0.25, ir_s)
    S["sk_riddle"] = wet(mix(*[at(bell(mtof(n), 0.6, 1.0, 0.8, 0.3) * 0.35, 0.06 * i, 1.0) for i, n in enumerate([74, 77, 81, 84, 81])], pad([mtof(62), mtof(69)], 0.8) * 0.15), 0.45, ir_l)
    S["sk_breath"] = wet(mix(lowpass(noise(0.7), 2200) * hump(0.7, 0.5) * 0.6, lowpass(osc(glide(110, 80, 0.7), 0.7, "saw"), 600) * hump(0.7) * 0.25), 0.2, ir_s)
    S["sk_bonk"] = mix(woodblock(420, 0.12) * 0.9, at(bell(mtof(96), 0.3, 1.4, 1.0, 0.1) * 0.25, 0.03, 0.35), thud(160) * 0.5)
    S["sk_axe"] = mix(whoosh(0.18, 1200) * 0.5, at(thud(100) * 0.8, 0.15, 0.35), at(highpass(noise(0.06), 1500) * env_exp(int(0.06 * SR), 0.015) * 0.6, 0.15, 0.35))
    S["sk_drum"] = wet(mix(*[at(mix(kick(0.25) * (1.0 if i % 2 == 0 else 0.7), osc(140 if i % 2 == 0 else 180, 0.2) * env_exp(int(0.2 * SR), 0.06) * 0.4), 0.14 * i, 1.0) for i in range(6)]), 0.2, ir_s)
    S["sk_shadow"] = wet(mix(lowpass(noise(0.45), 1500) * hump(0.45) * 0.5, osc(glide(300, 90, 0.45), 0.45, "sine") * hump(0.45) * 0.35), 0.35, ir_l)
    S["sk_firefrost"] = wet(mix(lowpass(noise(0.35), 1800) * hump(0.35) * 0.55, at(mix(*[bell(mtof(n), 0.4, 2.76, 2.0, 0.15) * 0.3 for n in (91, 95, 98)]), 0.2, 0.7)), 0.25, ir_s)
    S["sk_boing"] = tone(180, 520, 0.22, "sine", 0.12) * (1 + 0.3 * np.sin(2 * np.pi * 28 * lin(0.22))) * 0.7
    S["sk_smooch"] = mix(at(highpass(noise(0.04), 1500) * env_exp(int(0.04 * SR), 0.01) * 0.6, 0.0, 0.3), tone(700, 1600, 0.06, "sine", 0.02) * 0.6, at(bell(mtof(91), 0.3, 2.0, 0.8, 0.12) * 0.3, 0.06, 0.35))
    S["sk_web"] = mix(highpass(noise(0.15), 2500) * env_exp(int(0.15 * SR), 0.04) * 0.5, tone(1800, 400, 0.15, "tri", 0.06) * 0.35)
    S["sk_echo"] = wet(mix(*[at(osc(glide(520, 380, 0.45), 0.45, "sine") * (1 + 0.2 * np.sin(2 * np.pi * 6 * lin(0.45))) * hump(0.45) * (0.4 * 0.6 ** i), 0.18 * i, 1.0) for i in range(3)]), 0.5, ir_l)
    S["sk_hug"] = mix(lowpass(noise(0.2), 900) * hump(0.2) * 0.5, at(softlead(mtof(76), 0.15, "tri") * 0.3, 0.12, 0.5), at(softlead(mtof(72), 0.25, "tri") * 0.3, 0.26, 0.5))
    S["sk_crystal"] = wet(mix(*[at(bell(mtof(n), 0.7, 3.5, 2.5, 0.3) * 0.3, 0.05 * i, 1.0) for i, n in enumerate([88, 95, 91, 100, 96])]), 0.4, ir_l)
    S["sk_stone"] = mix(lowpass(noise(0.4), 600) * env_exp(int(0.4 * SR), 0.12) * 0.7, *[at(woodblock(300 + 60 * i, 0.06) * 0.5, 0.05 * i, 0.45) for i in range(5)])
    S["sk_javelin"] = mix(whoosh(0.28, 1800) * 0.5, tone(900, 500, 0.28, "tri", 0.1) * 0.25, at(woodblock(450, 0.08) * 0.6, 0.27, 0.4))
    S["sk_shell"] = mix(woodblock(260, 0.12) * 0.9, at(woodblock(340, 0.1) * 0.6, 0.08, 0.25), lowpass(noise(0.12), 600) * env_exp(int(0.12 * SR), 0.04) * 0.4)
    S["sk_chomp"] = mix(lowpass(noise(0.06), 1500) * env_exp(int(0.06 * SR), 0.02) * 0.6, thud(130) * 0.8, at(woodblock(300, 0.07) * 0.8, 0.02, 0.2))
    S["sk_meditate"] = wet(mix(*[osc(mtof(n), 1.2) * np.exp(-lin(1.2) * 2.5) * 0.25 for n in (57, 69, 76)], at(bell(mtof(81), 1.0, 2.0, 0.6, 0.6) * 0.3, 0.0, 1.2)), 0.45, ir_l)
    S["sk_splash"] = wet(mix(thud(90) * 0.7, lowpass(noise(0.5), 2500) * env_exp(int(0.5 * SR), 0.12) * 0.6, *[at(tone(500 + 120 * i, 1300, 0.05, "sine", 0.02) * 0.25, 0.05 + 0.05 * i, 0.6) for i in range(5)]), 0.2, ir_s)
    S["sk_glitch"] = mix(*[at(osc(np.full(int(0.04 * SR), 300 + (i * 397) % 1500), 0.04, "square") * 0.25, 0.045 * i, 0.5) for i in range(8)])
    # 시즌 2: 전설 4마리 + 이레
    S["sk_fold"] = wet(mix(*[at(highpass(noise(0.05), 3000) * env_exp(int(0.05 * SR), 0.012) * 0.6, 0.07 * i, 0.4) for i in range(3)], at(tone(500, 900, 0.12, "tri", 0.05) * 0.3, 0.2, 0.5), at(bell(mtof(84), 0.5, 2.0, 1.0, 0.25) * 0.3, 0.26, 0.8), at(bell(mtof(91), 0.5, 2.0, 1.0, 0.25) * 0.25, 0.34, 0.9)), 0.35, ir_l)
    S["sk_hush"] = mix(highpass(noise(0.35), 2500) * hump(0.35, 1.5) * 0.5, at(whoosh(0.15, 2000) * 0.5, 0.3, 0.5))
    S["sk_frost"] = wet(mix(highpass(noise(0.08), 3500) * env_exp(int(0.08 * SR), 0.02) * 0.6, thud(180) * 0.4, *[at(bell(mtof(n), 0.5, 2.76, 2.5, 0.2) * 0.28, 0.03 + 0.04 * i, 0.7) for i, n in enumerate([96, 100, 103, 98])]), 0.3, ir_s)
    S["sk_mirror"] = wet(mix(*[at(bell(mtof(n), 0.6, 3.0, 1.5, 0.35) * 0.3, 0.045 * i, 1.0) for i, n in enumerate([79, 83, 86, 90, 95, 98])], at(tone(1200, 2600, 0.3, "sine", 0.12) * 0.12, 0.1, 0.6)), 0.45, ir_l)
    S["sk_acorn"] = mix(*[at(mix(woodblock(700 + 80 * (i % 3), 0.06) * 0.7, osc(glide(1100, 600, 0.05), 0.05, "tri") * env_exp(int(0.05 * SR), 0.015) * 0.3), 0.06 * i, 0.5) for i in range(5)], at(thud(110, 0.2) * 0.6, 0.32, 0.6))
    S["sk_chirp"] = mix(*[at(osc(glide(2200 + 200 * i, 3200 + 300 * i, 0.06), 0.06, "sine") * hump(0.06) * 0.4, 0.09 * i, 0.4) for i in range(3)], at(whoosh(0.2, 900) * 0.4, 0.25, 0.5), at(thud(120) * 0.5, 0.32, 0.55))
    S["sk_rebirth"] = wet(mix(*[at(bell(mtof(n), 0.6, 2.0, 0.8, 0.3) * 0.32, 0.07 * i, 1.0) for i, n in enumerate([72, 76, 79, 84, 88])], at(osc(glide(1800, 3000, 0.08), 0.08, "sine") * hump(0.08) * 0.3, 0.38, 0.6), pad([mtof(60), mtof(67)], 0.7) * 0.12), 0.45, ir_l)
    S["sk_reunion"] = wet(mix(*[at(bell(mtof(n), 0.9, 2.0, 0.8, 0.5) * 0.25, 0.12 * i, 1.3) for i, n in enumerate([67, 71, 74, 79, 83])], at(pad([mtof(55), mtof(62), mtof(71)], 1.0) * 0.15, 0.2, 1.3)), 0.5, ir_l)
    # 시즌 3: 용암 지대 (대장간)
    S["sk_ember"] = mix(*[at(highpass(noise(0.03), 2500) * env_exp(int(0.03 * SR), 0.006) * (0.5 + 0.1 * (i % 3)), 0.035 * i + 0.01 * (i % 2), 0.45) for i in range(9)], lowpass(noise(0.45), 1200) * hump(0.45) * 0.3)
    S["sk_hammer"] = mix(thud(150, 0.18) * 0.8, at(bell(mtof(81), 0.45, 2.76, 3.0, 0.12) * 0.45, 0.0, 0.5), at(bell(mtof(88), 0.3, 3.1, 2.0, 0.08) * 0.25, 0.01, 0.5), *[at(highpass(noise(0.02), 4000) * env_exp(int(0.02 * SR), 0.005) * 0.35, 0.03 + 0.03 * i, 0.5) for i in range(5)])
    S["sk_anvil"] = wet(mix(thud(110, 0.25) * 0.8, bell(mtof(76), 1.1, 2.76, 3.5, 0.5) * 0.5, at(bell(mtof(83), 0.9, 3.1, 2.5, 0.35) * 0.3, 0.0, 1.1), lowpass(noise(0.3), 700) * env_exp(int(0.3 * SR), 0.08) * 0.4), 0.3, ir_l)
    S["sk_pour"] = mix(lowpass(noise(0.7), 600) * hump(0.7) * 0.55, *[at(tone(160 + 40 * (i % 3), 320 + 50 * (i % 4), 0.07, "sine", 0.03) * 0.35, 0.08 * i, 0.75) for i in range(8)], at(highpass(noise(0.35), 3000) * env_exp(int(0.35 * SR), 0.12) * 0.35, 0.4, 0.75))
    S["sk_bellows"] = mix(lowpass(noise(0.35), 900) * hump(0.35) * 0.6, at(lowpass(noise(0.4), 1400) * hump(0.4) * 0.7, 0.38, 0.8), at(woodblock(220, 0.1) * 0.4, 0.34, 0.8), at(softlead(mtof(64), 0.25, "tri") * 0.18, 0.5, 0.8))
    S["sk_mint"] = wet(mix(thud(120, 0.2) * 0.8, bell(mtof(79), 0.6, 2.76, 3.0, 0.3) * 0.4, *[at(bell(mtof(n), 0.4, 3.5, 1.5, 0.2) * 0.3, 0.12 + 0.06 * i, 0.8) for i, n in enumerate([91, 95, 98])]), 0.3, ir_s)
    # 스킨 장식 (시즌)
    S["ss_jingle"] = wet(mix(*[at(mix(bell(mtof(n), 0.4, 3.1, 2.5, 0.18) * 0.3, highpass(noise(0.08), 5000) * env_exp(int(0.08 * SR), 0.03) * 0.3), 0.07 * i, 0.9) for i, n in enumerate([88, 88, 88, 91, 84, 86, 88])]), 0.3, ir_s)
    S["ss_spooky"] = wet(mix(osc(glide(660, 440, 0.8), 0.8, "sine") * (1 + 0.3 * np.sin(2 * np.pi * 7 * lin(0.8))) * hump(0.8) * 0.35, at(bell(mtof(70), 0.6, 1.41, 1.5, 0.3) * 0.25, 0.1, 0.9), at(bell(mtof(73), 0.6, 1.41, 1.5, 0.3) * 0.25, 0.3, 0.9)), 0.5, ir_l)
    S["ss_heart"] = wet(mix(*[at(bell(mtof(n), 0.5, 2.0, 0.8, 0.25) * 0.35, 0.08 * i, 1.0) for i, n in enumerate([79, 83, 86, 91])], at(softlead(mtof(86), 0.3, "sine") * 0.15, 0.25, 0.8)), 0.35, ir_l)
    S["ss_candy"] = wet(mix(*[at(tone(600 + 150 * i, 1400 + 150 * i, 0.06, "sine", 0.025) * 0.45, 0.06 * i, 0.6) for i in range(4)], at(bell(mtof(96), 0.3, 2.0, 1.0, 0.12) * 0.3, 0.24, 0.6)), 0.25, ir_s)
    S["ss_skin"] = wet(mix(*[at(bell(mtof(n), 0.35, 3.0, 1.2, 0.18) * 0.3, 0.05 * i, 0.6) for i, n in enumerate([84, 91, 96])]), 0.3, ir_s)

    for k, v in S.items():
        write_ogg(os.path.join(d, k + ".ogg"), norm(fade_out(v), 0.8))
    print("skill sfx", len(S))


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("sfx", "all"):
        sfx_all()
    if what in ("skills", "all"):
        sfx_skills()
    if what in ("voice", "all"):
        voice_all()
    if what in ("bgm", "all"):
        bgm_all()
