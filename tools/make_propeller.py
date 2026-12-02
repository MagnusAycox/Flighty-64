#!/usr/bin/env python3
"""
make_propeller.py - räknar fram propellern i flygfasen och skriver
src/propeller_data.asm.

Propellern ritas i ett block av 6x6 multicolor-tecken (48x48 pixlar,
24 multicolor-pixlar breda). Den är ett blad rakt genom navet (två
bladhalvor) som är brett vid navet och smalt ute vid spetsarna. För
varje vinkel och pixelrad är formen
en enda sammanhängande bit, så den lagras som start och slut (i
multicolor-pixlar) per rad. Spelet ritar om bara de byte som ändras.

  python3 tools/make_propeller.py [--sim]

--sim provar hur svårt det är att ta sig förbi (se simulate()).
"""
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'src', 'propeller_data.asm')

SIZE = 48           # pixlar (6 tecken)
MCW = SIZE // 2     # multicolor-pixlar per rad
FRAMES = 32         # vinklar på ett halvt varv (bladet är symmetriskt)
HALF_LEN = 23.0     # bladets halva längd (pixlar)
HUB_W = 5.5         # halva bredden vid navet
TIP_W = 2.0         # halva bredden ute vid spetsen (bladet smalnar av, så
                    # formen är konvex och varje rad blir en enda bit)
EMPTY = 0xff


def spans(frame):
    """[(x0, x1) eller None] för varje pixelrad, i multicolor-pixlar."""
    a = math.pi * frame / FRAMES
    dx, dy = math.cos(a), -math.sin(a)          # moturs på skärmen
    nx, ny = -dy, dx
    c = SIZE / 2
    out = []
    for row in range(SIZE):
        py = row + 0.5 - c
        xs = []
        for i in range(MCW):
            px = 2 * i + 1 - c
            along = px * dx + py * dy
            across = px * nx + py * ny
            w = HUB_W - (HUB_W - TIP_W) * abs(along) / HALF_LEN
            if abs(along) <= HALF_LEN and abs(across) <= w:
                xs.append(i)
        if xs:
            assert xs == list(range(xs[0], xs[-1] + 1)), (frame, row, xs)
            out.append((xs[0], xs[-1]))
        else:
            out.append(None)
    return out


def simulate():
    """Grov provkörning: skeppet (kollisionsbox 21x11) flyger rakt fram
    genom propellern på konstant höjd. Hur stor del av alla starttider
    och höjder klarar sig, för olika varvtider och farter?"""
    table = [spans(f) for f in range(FRAMES)]
    gap = 8 * 8                                 # tunnelns öppning (PROP_GAP rader)
    top = (gap - SIZE) // 2                     # propellerns överkant i tunneln
    for rate, step in ((4, 1), (4, 2)):
        for speed in (2, 3, 4):
            ok = tot = 0
            for h in range(0, gap - 11 + 1):    # skeppsboxens överkant i tunneln
                for t0 in range(FRAMES * rate // step):
                    tot += 1
                    hit = False
                    # boxens vänsterkant från -21 till 48 relativt blocket
                    for k, x in enumerate(range(-21, SIZE + 1, speed)):
                        frame = ((t0 + k) // rate * step) % FRAMES
                        for y in range(h, h + 11):
                            r = y - top
                            if 0 <= r < SIZE and table[frame][r]:
                                x0, x1 = table[frame][r]
                                if x <= 2 * x1 + 1 and x + 20 >= 2 * x0:
                                    hit = True
                                    break
                        if hit:
                            break
                    ok += not hit
            print("vinkel +%d var %d:e bildruta (halvt varv %.1f s), fart %d px/bildruta: "
                  "%4.1f %% av försöken klarar sig" % (step, rate, rate * FRAMES / step / 50, speed, 100 * ok / tot))


def main():
    if '--sim' in sys.argv:
        simulate()
        return
    lines = ["// GENERERAD FIL - ändra tools/make_propeller.py och kör om den.",
             "// Propellern: start och slut (multicolor-pixel 0-%d) per pixelrad," % (MCW - 1),
             "// %d vinklar på ett halvt varv. $ff = tom rad." % FRAMES,
             "",
             ".const PROP_FRAMES = %d" % FRAMES,
             ".const PROP_SIZE   = %d          // pixlar (rader)" % SIZE,
             "",
             "propX0Lo: .byte " + ", ".join("<propX0_%d" % f for f in range(FRAMES)),
             "propX0Hi: .byte " + ", ".join(">propX0_%d" % f for f in range(FRAMES)),
             ""]
    for f in range(FRAMES):
        sp = spans(f)
        x0 = [s[0] if s else EMPTY for s in sp]
        x1 = [s[1] if s else EMPTY for s in sp]
        lines.append("propX0_%d:    // vinkel %.1f grader, sedan slutet (X1) %d byte längre fram" % (
            f, 180 * f / FRAMES, SIZE))
        for vals in (x0, x1):
            for i in range(0, SIZE, 16):
                lines.append("    .byte " + ", ".join("$%02x" % v for v in vals[i:i + 16]))
    with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write("\n".join(lines) + "\n")
    print("Skrev", OUT)


if __name__ == '__main__':
    main()
