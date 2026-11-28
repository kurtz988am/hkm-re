#!/usr/bin/env python3
"""A picture's black lines softened, for the build (content/frames.py: a fighter's "soften" in content/frames.txt;
user 2026-11-17, of content/soften.py's trial: "it doesn't seem to work for any sprite but Maria though (inside
and contour)"). The trial's third version, the same rule in plain Python: the black pixels (colour 1) that are
lines (not part of any 3 x 3 block of black) take a dark colour by the colour most of their 8 neighbours have
(a tie: the lightest): skin and tan dark brown, pink dark red, the blues and white dark blue, grey dark teal;
by a dark colour, or by black and the background alone, they stay black. Colour 0 is the background. No pixel
is added or removed: the picture's mask is the same."""
LUMA = [127.4, 0.0, 117.3, 211.5, 145.0, 54.4, 199.6, 225.0, 126.6, 162.7, 152.7, 89.7, 76.2, 65.5, 97.9, 255.0]
FAMILY = {6: 11, 7: 11, 9: 11, 10: 5, 2: 13, 3: 13, 15: 13, 4: 14}
NEAR = [(dy, dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]


def soften(rows):
    """rows: a picture's colours (lists of 0-15); the same softened (new lists)."""
    h, w = len(rows), len(rows[0])
    at = lambda y, x: rows[y][x] if 0 <= y < h and 0 <= x < w else 0
    black = lambda y, x: at(y, x) == 1
    core = [[all(black(y + dy, x + dx) for dy, dx in NEAR) for x in range(w)] for y in range(h)]
    out = [list(r) for r in rows]
    for y in range(h):
        for x in range(w):
            if rows[y][x] != 1:
                continue
            if any(0 <= y + dy < h and 0 <= x + dx < w and core[y + dy][x + dx] for dy, dx in NEAR):
                continue                                  # (solid black: hair, boots, a shadow)
            votes = {}
            for dy, dx in NEAR:
                c = at(y + dy, x + dx)
                if (dy or dx) and c >= 2:
                    votes[c] = votes.get(c, 0) + 1
            if votes:
                best = max(votes, key=lambda c: (votes[c], LUMA[c]))
                out[y][x] = FAMILY.get(best, 1)
    return out
