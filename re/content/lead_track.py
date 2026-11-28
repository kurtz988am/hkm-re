#!/usr/bin/env python3
"""A lead's notes by its pitch through time, not by rows read whole (user 2026-11-17: "chorus_lead_3 if it transcribes
well"; the first transcription read rows on a grid the notes were not on): the line's fundamental every 5 ms by
its autocorrelation (70-1700 Hz; a frame is unvoiced if it is quiet or repeats poorly), in semitones; then by
rows of a 16th from its first sound: the row's note is the median of its frames, and how much of the row holds
that note (within 0.5 semitone) says whether one note a row is enough.
track(path) -> (start s, [per row: (midi note or None, share of the row on it, its halves' notes)]).
usage: lead_track.py LEAD.wav [BPM]   (107)"""
import sys
import wave
import numpy as np

NOTES = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']


def load(p):
    w = wave.open(p)
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
    if w.getnchannels() > 1:
        x = x.reshape(-1, w.getnchannels()).mean(axis=1)
    return x, w.getframerate()


def f0_track(x, sr, hop_s=0.005, win_s=0.046, lo=70, hi=1700):
    hop, win = int(hop_s * sr), int(win_s * sr)
    lmin, lmax = int(sr / hi), int(sr / lo)
    out, lvl = [], []
    for a in range(0, len(x) - win, hop):
        seg = x[a:a + win] - x[a:a + win].mean()
        e = float(np.sqrt((seg ** 2).mean()))
        lvl.append(e)
        if e < 1e-4:
            out.append(None)
            continue
        sp = np.fft.rfft(seg, 2 * win)
        ac = np.fft.irfft(sp * np.conj(sp))[:lmax + 2]
        ac = ac / (ac[0] + 1e-12)
        # (the first strong peak past the first dip: not a multiple of the period)
        d = np.diff(ac)
        k = lmin
        while k < lmax and not (d[k - 1] > 0 and d[k] <= 0 and ac[k] > 0.6 * ac[lmin:lmax].max()):
            k += 1
        if k >= lmax or ac[k] < 0.35:
            out.append(None)
            continue
        y0, y1, y2 = ac[k - 1], ac[k], ac[k + 1]              # (the peak between samples: a parabola)
        k = k + 0.5 * (y0 - y2) / (y0 - 2 * y1 + y2 + 1e-12)
        out.append(69 + 12 * np.log2(sr / k / 440))
    return out, np.array(lvl), hop / sr


def track(path, bpm=107):
    x, sr = load(path)
    f0, lvl, dt = f0_track(x, sr)
    loud = np.median(lvl[lvl > 0.1 * lvl.max()])
    start = int(np.argmax(lvl > 0.15 * loud)) * dt
    row = 60 / bpm / 4
    rows = []
    for r in range(int((len(x) / sr - start) / row)):
        a, b = int((start + r * row) / dt), int((start + (r + 1) * row) / dt)
        fr = [f for f, v in zip(f0[a:b], lvl[a:b]) if f is not None and v > 0.15 * loud]
        if len(fr) < 0.35 * (b - a):
            rows.append((None, 0.0, (None, None)))
            continue
        m = float(np.median(fr))
        share = float(np.mean([abs(f - m) < 0.5 for f in fr]))
        half = []
        for h0, h1 in ((a, (a + b) // 2), ((a + b) // 2, b)):
            hf = [f for f, v in zip(f0[h0:h1], lvl[h0:h1]) if f is not None and v > 0.15 * loud]
            half.append(int(round(np.median(hf))) if len(hf) > 3 else None)
        rows.append((int(round(m)), share, tuple(half)))
    return start, rows


def name(m):
    return '-' if m is None else NOTES[m % 12] + str(m // 12 - 1)


def main():
    start, rows = track(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 107)
    print(f'{sys.argv[1]}: its first sound at {start * 1000:.0f} ms; {len(rows)} rows')
    for b in range(0, len(rows), 16):
        chunk = rows[b:b + 16]
        print(f'bar {b // 16 + 1}: ' + ' '.join(f'{name(m):4s}' for m, _s, _h in chunk))
        print('  held ' + ' '.join(f'{int(s * 100):3d}%' for _m, s, _h in chunk))
        print('  half ' + ' '.join((name(h[0]) + '/' + name(h[1]) if h[0] != h[1] else '.').ljust(4)[:7] for _m, _s, h in chunk))
    ok = [s for m, s, _h in rows if m is not None]
    print(f'{np.mean([s > 0.7 for s in ok]):.0%} of the sounding rows hold one note for 70% of the row or more')


if __name__ == '__main__':
    main()
