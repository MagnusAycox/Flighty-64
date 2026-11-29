#!/usr/bin/env python3
"""
Gör om en PSID-fil till assemblerdata som spelet kan inkludera.

  python3 tools/sid2asm.py music/flighty_ingame.sid src/music_data.asm

Filen får konstanterna MUSIC_LOAD/MUSIC_INIT/MUSIC_PLAY/MUSIC_END och
lägger låten (spelaren + noterna) på sin egen adress med "* =". Låten
måste ligga just där den är exporterad, den går inte att flytta.
"""
import struct
import sys


def main():
    src, dst = sys.argv[1], sys.argv[2]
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
    end = load + len(body)
    with open(dst, 'w', encoding='utf-8') as f:
        f.write("// Genererad av tools/sid2asm.py från %s - ändra inte här.\n" % src)
        f.write("// \"%s\" av %s (%s), %d låt(ar), startlåt %d\n" % (name, author, released, songs, start))
        f.write(".const MUSIC_LOAD = $%04x\n" % load)
        f.write(".const MUSIC_INIT = $%04x        // A = låtnummer (0 = första)\n" % init)
        f.write(".const MUSIC_PLAY = $%04x        // en gång per bildruta\n" % play)
        f.write(".const MUSIC_END  = $%04x        // första lediga byte efter låten\n" % end)
        f.write(".const MUSIC_SONG = %d\n\n" % (start - 1))
        f.write('* = MUSIC_LOAD "Musik"\n')
        for i in range(0, len(body), 16):
            f.write("    .byte " + ", ".join("$%02x" % b for b in body[i:i + 16]) + "\n")
    print("%s: $%04x-$%04x (%d byte), init $%04x, play $%04x" % (dst, load, end - 1, len(body), init, play))


if __name__ == '__main__':
    main()
