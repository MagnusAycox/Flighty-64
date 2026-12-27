#!/usr/bin/env python3
"""
Gör om en PSID-fil till assemblerdata som spelet kan inkludera.

  python3 tools/sid2asm.py music/mighty_flighty.sid src/music_data.asm [--shadow $c1e0] [--reloc $ee00]

Filen får konstanterna MUSIC_LOAD/MUSIC_INIT/MUSIC_PLAY/MUSIC_END och
lägger låten (spelaren + noterna) på sin egen adress med "* =".

--reloc ADR: låten flyttas till ADR med tools/sidreloc.py (spelaren körs,
adressbyten spåras, och den flyttade låten jämförs med originalet). Då
läggs låten som data (musicData, MUSIC_SIZE byte) som spelet kopierar till
ADR vid start, i stället för med "* =".

--shadow ADR: spelarens skrivningar till stämmornas register
(STA $d400-$d406,X, X = 0/7/14) styrs om till 21 byte RAM på ADR, och en
rutin musicOut läggs efter låten. Den kopierar skuggregistren till SID:en
i samma ordning som spelaren skriver dem, för stämma 1 till och med den som
byten MUSIC_VOICES (= ADR+21) anger: 14 = stämma 1-2, 21 = alla tre. Då
kan spelet låta en låt som använder tre stämmor (menyn) och en som bara
använder två (spelet, där ljudeffekterna har stämma 3) dela spelare, även
om spelaren skriver till stämma 3 varje bildruta. Volym och filter
($d415-$d418) skrivs fortfarande direkt.
"""
import os
import struct
import sys


def find_voice_stores(body, load):
    """STA $d400+r,X (r = 0-6) i spelarkoden: [(offset, r)] i kodordning.
    Spelarkoden ligger först i filen; noterna efter den kan innehålla samma
    bytemönster av en slump, så bara de första 1024 byten söks igenom."""
    out = []
    for i in range(min(len(body), 1024) - 2):
        if body[i] == 0x9d and body[i + 2] == 0xd4 and body[i + 1] <= 6:
            out.append((i, body[i + 1]))
    regs = [r for _, r in out]
    if sorted(regs) != list(range(7)):
        sys.exit("hittade inte exakt en STA $d400-$d406,X per register: %s" %
                 ["$%04x: $d40%x" % (load + i, r) for i, r in out])
    return out


def main():
    args = sys.argv[1:]
    shadow = None
    reloc = None
    if '--reloc' in args:
        i = args.index('--reloc')
        reloc = int(args[i + 1].lstrip('$'), 16)
        del args[i:i + 2]
    if '--shadow' in args:
        i = args.index('--shadow')
        shadow = int(args[i + 1].lstrip('$'), 16)
        del args[i:i + 2]
    src, dst = args[0], args[1]
    d = open(src, 'rb').read()
    if d[:4] not in (b'PSID', b'RSID'):
        sys.exit("%s är ingen SID-fil" % src)
    ver, off, load, init, play, songs, start, speed = struct.unpack('>HHHHHHHI', d[4:22])
    name, author, released = (d[a:a + 32].rstrip(b'\0').decode('latin-1') for a in (22, 54, 86))
    body = d[off:]
    if load == 0:
        load, body = body[0] | body[1] << 8, body[2:]
    if init == 0:
        init = load
    if reloc is not None:
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import sidreloc
        body, _, moved = sidreloc.relocate(src, reloc)
        load, init, play = moved['load'], moved['init'], moved['play']
    stores = []
    if shadow is not None:
        body = bytearray(body)
        stores = find_voice_stores(body, load)
        for i, r in stores:                  # STA $d40r,X -> STA shadow+r,X
            body[i + 1] = (shadow + r) & 0xff
            body[i + 2] = (shadow + r) >> 8
    end = load + len(body)
    with open(dst, 'w', encoding='utf-8') as f:
        f.write("// Genererad av tools/sid2asm.py från %s - ändra inte här.\n" % src)
        f.write("// \"%s\" av %s (%s), %d låt(ar), startlåt %d\n" % (name, author, released, songs, start))
        f.write(".const MUSIC_LOAD = $%04x\n" % load)
        f.write(".const MUSIC_INIT = $%04x        // A = låtnummer (0 = första)\n" % init)
        f.write(".const MUSIC_PLAY = $%04x        // en gång per bildruta\n" % play)
        f.write(".const MUSIC_SONG = %d          // startlåten i SID-filen\n" % (start - 1))
        f.write(".const MUSIC_SONGS = %d\n" % songs)
        if shadow is not None:
            f.write(".const MUSIC_SHADOW = $%04x      // 21 byte: stämmornas register\n" % shadow)
            f.write(".const MUSIC_VOICES = $%04x      // 14 = stämma 1-2 till SID:en, 21 = alla tre\n"
                    % (shadow + 21))
            f.write("// Spelarens STA $d400-$d406,X går till MUSIC_SHADOW:\n")
            for i, r in stores:
                f.write("//   $%04x: STA $d40%x,X\n" % (load + i, r))
        f.write("\n")
        if reloc is None:
            f.write('* = MUSIC_LOAD "Musik"\n')
            for i in range(0, len(body), 16):
                f.write("    .byte " + ", ".join("$%02x" % b for b in body[i:i + 16]) + "\n")
        else:
            f.write(".const MUSIC_SIZE = $%04x\n" % len(body))
            f.write(".const MUSIC_END  = MUSIC_LOAD + MUSIC_SIZE\n")
        if shadow is not None:
            f.write("\n// musicOut: skuggregistren till SID:en, en gång per bildruta efter\n")
            f.write("// MUSIC_PLAY. Det är musiken som skriver (tools/emu.py räknar\n"
                    "// skrivningar mellan musicOut och musicOutEnd som musikens).\n")
            f.write("musicOut:\n    ldx #0\n!voice:\n")
            for _, r in stores:
                f.write("    lda MUSIC_SHADOW+%d,x\n    sta $d40%x,x\n" % (r, r))
            f.write("    txa\n    clc\n    adc #7\n    tax\n    cpx MUSIC_VOICES\n    bcc !voice-\n    rts\n")
            f.write("musicOutEnd:\n")
        if reloc is None:
            f.write("\nMUSIC_END:                      // första lediga byte efter musiken\n")
        else:
            f.write("\n// Låten, flyttad till MUSIC_LOAD. Kopieras dit vid start (copyMusic) och\n"
                    "// får därför ligga sist i programmet, även ovanför $8000.\n"
                    "musicData:\n")
            for i in range(0, len(body), 16):
                f.write("    .byte " + ", ".join("$%02x" % b for b in body[i:i + 16]) + "\n")
            f.write("musicDataEnd:\n")
    print("%s: $%04x-$%04x (%d byte), init $%04x, play $%04x%s" % (
        dst, load, end - 1, len(body), init, play,
        ", skuggregister $%04x (%d skrivningar omdirigerade)" % (shadow, len(stores))
        if shadow is not None else ""))


if __name__ == '__main__':
    main()
