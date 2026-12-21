"""Cut a seamless loop out of a Sonic Pi recording.

Sonic Pi records from the moment it is told to, so the file starts with a bit
of silence, then the first pass, whose start has no reverb tail from a pass
before it. This finds where the sound starts, skips that first pass and keeps
exactly one loop from there: its start carries the tail of the pass before,
just as it will in the game, where the end runs back into the start.

Then it evens out the level (peak at -1 dBFS) and writes 16-bit stereo WAV,
ready for oggenc.

    python3 music/schneiden.py in.wav out.wav --beats 64 --bpm 56
"""

import argparse
import array
import wave


def read(path):
    with wave.open(path, "rb") as w:
        channels, width, rate = w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(w.getnframes())
    if width == 2:
        samples = [s / 32768 for s in array.array("h", raw)]
    elif width == 3:
        # Sonic Pi records 24-bit PCM.
        samples = [int.from_bytes(raw[i:i + 3], "little", signed=True) / 8388608
                   for i in range(0, len(raw), 3)]
    else:
        raise SystemExit(f"unexpected sample width {width}")
    return channels, rate, samples


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("source")
    parser.add_argument("target")
    parser.add_argument("--beats", type=int, default=64)
    parser.add_argument("--bpm", type=float, default=56)
    args = parser.parse_args()

    channels, rate, samples = read(args.source)
    first = next(i for i, s in enumerate(samples) if abs(s) > 1e-4) // channels
    loop = round(args.beats * 60 / args.bpm * rate)
    start = first + loop
    cut = samples[start * channels:(start + loop) * channels]
    if len(cut) < loop * channels:
        raise SystemExit("recording too short for two passes")

    peak = max(abs(s) for s in cut)
    gain = 10 ** (-1 / 20) / peak
    pcm = array.array("h", (max(-32767, min(32767, round(s * gain * 32767))) for s in cut))

    with wave.open(args.target, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    print(f"{args.target}: {loop / rate:.2f} s, start at {first / rate:.2f} s, gain {gain:.2f}")


if __name__ == "__main__":
    main()
