#!/usr/bin/env python3
"""Generate original, deterministic PCM WAV assets for the game (stdlib only)."""
from pathlib import Path
import math
import random
import struct
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
random.seed(4816)


def save(name: str, seconds: float, sample) -> None:
    frames = bytearray()
    for index in range(int(RATE * seconds)):
        t = index / RATE
        value = max(-1.0, min(1.0, sample(t, index)))
        frames.extend(struct.pack("<h", int(value * 32767)))
    with wave.open(str(OUT / name), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(frames)


def engine(t: float, _: int) -> float:
    # Integer-cycle oscillators make the two-second loop seamless.
    fundamental = 55.0 * t
    body = math.sin(2 * math.pi * fundamental) * 0.42
    body += math.sin(2 * math.pi * fundamental * 2) * 0.24
    body += math.sin(2 * math.pi * fundamental * 3) * 0.12
    body += math.sin(2 * math.pi * fundamental * 6) * 0.06
    return body * (0.82 + 0.18 * math.sin(2 * math.pi * t))


def tire(t: float, _: int) -> float:
    squeal = math.sin(2 * math.pi * 880 * t) * 0.34
    squeal += math.sin(2 * math.pi * 1320 * t) * 0.18
    return squeal * (0.65 + 0.35 * math.sin(2 * math.pi * 7 * t)) + random.uniform(-0.08, 0.08)


def collision(t: float, _: int) -> float:
    decay = max(0.0, 1.0 - t / 0.45)
    return (random.uniform(-1, 1) * 0.65 + math.sin(2 * math.pi * 75 * t) * 0.35) * decay


def ui(t: float, _: int) -> float:
    envelope = max(0.0, 1.0 - t / 0.12)
    return math.sin(2 * math.pi * (520 + 900 * t) * t) * envelope * 0.45


def ambient(t: float, _: int) -> float:
    return random.uniform(-0.12, 0.12) + math.sin(2 * math.pi * 42 * t) * 0.05


def wind(t: float, _: int) -> float:
    # Soft filtered noise with a slow gust envelope; generated locally, no samples.
    gust = 0.55 + 0.25 * math.sin(2 * math.pi * 0.25 * t) + 0.20 * math.sin(2 * math.pi * 0.07 * t)
    return (random.uniform(-0.16, 0.16) + math.sin(2 * math.pi * 115 * t) * 0.035) * gust


save("engine.wav", 2.0, engine)
save("tire.wav", 1.0, tire)
save("collision.wav", 0.45, collision)
save("ui.wav", 0.12, ui)
save("ambient.wav", 4.0, ambient)
save("wind.wav", 4.0, wind)
print("Generated original WAV assets in", OUT)
