#!/usr/bin/env python3
"""
Flytta en SID-låt (spelare + noter) till en annan adress.

  python3 tools/sidreloc.py music/mighty_flighty.sid E000 [--frames N]

Fungerar så här:

1. Låten körs i en 6502-emulator (py65): init och sedan play en gång per
   bildruta, för varje låt i filen. För varje byte i registren, i minnet
   och på stacken hålls reda på var den ursprungligen lästes (en byte i
   låten, eller operanden i en LDA #-instruktion).
2. Varje gång en adress som pekar in i låten används hittas byten som
   blev adressens höga del: operanden i en absolut instruktion (även om
   operanden skrevs dit av spelaren själv), pekaren i zero page vid
   (zp),Y och (zp,X), pekaren vid JMP () och adressen vid RTS. Den byten
   markeras för flytt. Flyttas låten ett jämnt antal sidor (256 byte)
   behöver bara höga byte ändras.
3. Den flyttade låten körs sedan sida vid sida med originalet, och varje
   skrivning till SID:en ($d400-$d418) jämförs bildruta för bildruta.
   Skiljer sig något, eller går en adress inte att spåra, avbryts flytten.

Flytten gäller bara de vägar genom spelaren som låtarna faktiskt använder
under de bildrutor som körs (standard 20000 per låt, ca 6,5 minuter);
jämförelsen kontrollerar samma bildrutor.
"""
import struct
import sys

from py65.devices.mpu6502 import MPU

SID_LO, SID_HI = 0xd400, 0xd418


def read_sid(path):
    d = open(path, 'rb').read()
    if d[:4] not in (b'PSID', b'RSID'):
        raise ValueError("%s är ingen SID-fil" % path)
    ver, off, load, init, play, songs, start, speed = struct.unpack('>HHHHHHHI', d[4:22])
    body = d[off:]
    if load == 0:
        load, body = body[0] | body[1] << 8, body[2:]
    return dict(header=d[:off], load=load, init=init or load, play=play, songs=songs,
                body=bytes(body))


class Tracer:
    """6502 med spårning av varifrån bytes kommer (taint)."""

    def __init__(self, body, load, track=True):
        self.load, self.end = load, load + len(body)
        self.mem = bytearray(65536)
        self.mem[load:self.end] = body
        self.cpu = MPU(memory=self.mem)
        self.track = track
        self.mt = {}              # minnesadress -> ursprung (adress i låten)
        self.ta = self.tx = self.ty = None
        self.relocs = set()       # bytes i låten som är höga adressbyte
        self.unresolved = []      # (pc, beskrivning)
        self.sid = []             # skrivningar till SID:en denna bildruta

    def inside(self, a):
        return self.load <= a < self.end

    def origin(self, a):
        if a in self.mt:
            return self.mt[a]
        return a if self.inside(a) else None

    def mark(self, src, pc, what):
        if src is not None and self.inside(src):
            self.relocs.add(src)
        else:
            self.unresolved.append((pc, what))

    def call(self, addr, a=0, max_steps=200000):
        m, cpu = self.mem, self.cpu
        m[0xfff0:0xfff4] = bytes([0x20, addr & 255, addr >> 8, 0x00])
        cpu.pc, cpu.a, cpu.sp = 0xfff0, a, 0xff
        self.ta = None
        steps = 0
        while cpu.pc != 0xfff3:
            self.step()
            steps += 1
            if steps > max_steps:
                raise RuntimeError("spelaren kom aldrig tillbaka ($%04x)" % addr)

    def step(self):
        m, cpu = self.mem, self.cpu
        pc = cpu.pc
        op = m[pc]
        mn, mode = cpu.disassemble[op]
        b1, b2 = m[(pc + 1) & 0xffff], m[(pc + 2) & 0xffff]
        base = b1 | b2 << 8
        x, y, sp = cpu.x, cpu.y, cpu.sp
        if pc >= 0xfff0:            # anropet till init/play (inte en del av låten)
            cpu.step()
            return
        ea = None
        if mode == 'zpg':
            ea = b1
        elif mode == 'zpx':
            ea = (b1 + x) & 0xff
        elif mode == 'zpy':
            ea = (b1 + y) & 0xff
        elif mode in ('abs', 'abx', 'aby'):
            ea = (base + (x if mode == 'abx' else y if mode == 'aby' else 0)) & 0xffff
            if self.track and self.inside(base):
                self.mark(self.origin(pc + 2), pc, "%s $%04x" % (mn, base))
        elif mode == 'ind':
            ptr = base
            tgt = m[ptr] | m[(ptr & 0xff00) | ((ptr + 1) & 0xff)] << 8
            if self.track:
                if self.inside(ptr):
                    self.mark(self.origin(pc + 2), pc, "JMP ($%04x)" % ptr)
                if self.inside(tgt):
                    self.mark(self.origin((ptr & 0xff00) | ((ptr + 1) & 0xff)), pc, "JMP-mål")
        elif mode in ('inx', 'iny'):
            zp = (b1 + x) & 0xff if mode == 'inx' else b1
            hi = (zp + 1) & 0xff
            ptr = m[zp] | m[hi] << 8
            ea = (ptr + (y if mode == 'iny' else 0)) & 0xffff
            if self.track and (self.inside(ptr) or self.inside(ea)):
                self.mark(self.mt.get(hi), pc, "%s ($%02x)" % (mn, zp))
        if mn == 'RTS' and self.track:
            lo_a, hi_a = 0x100 + ((sp + 1) & 0xff), 0x100 + ((sp + 2) & 0xff)
            tgt = (m[lo_a] | m[hi_a] << 8) + 1
            if self.inside(tgt) and hi_a in self.mt:
                self.mark(self.mt[hi_a], pc, "RTS")
        rd = None
        if ea is not None and mn not in ('STA', 'STX', 'STY', 'JMP', 'JSR'):
            rd = self.origin(ea)

        cpu.step()

        if ea is not None and mn in ('STA', 'STX', 'STY', 'INC', 'DEC', 'ASL', 'LSR',
                                     'ROL', 'ROR') and SID_LO <= ea <= SID_HI:
            self.sid.append((ea, m[ea]))
        if not self.track:
            return
        t = None
        if mn in ('LDA', 'LDX', 'LDY'):
            t = (pc + 1) if mode == 'imm' else rd
            setattr(self, {'LDA': 'ta', 'LDX': 'tx', 'LDY': 'ty'}[mn], t)
        elif mn in ('STA', 'STX', 'STY'):
            t = {'STA': self.ta, 'STX': self.tx, 'STY': self.ty}[mn]
            if t is None:
                self.mt.pop(ea, None)
            else:
                self.mt[ea] = t
        elif mn == 'TAX':
            self.tx = self.ta
        elif mn == 'TAY':
            self.ty = self.ta
        elif mn == 'TXA':
            self.ta = self.tx
        elif mn == 'TYA':
            self.ta = self.ty
        elif mn == 'PHA':
            self.mt[0x100 + sp] = self.ta
        elif mn == 'PLA':
            self.ta = self.mt.get(0x100 + cpu.sp)
        elif mn == 'JSR':
            self.mt.pop(0x100 + sp, None)
            self.mt.pop(0x100 + ((sp - 1) & 0xff), None)
        elif mn in ('ADC', 'SBC'):
            if self.ta is None:
                self.ta = (pc + 1) if mode == 'imm' else rd
        elif mn in ('AND', 'ORA', 'EOR') or (mode == 'acc'):
            self.ta = None


def scenario(t, s, frames):
    """Låt s: init och frames bildrutor. Returnerar SID-skrivningarna per bildruta."""
    out = []
    t.call(s['init'], a=0)
    for song in range(s['songs']):
        t.call(s['init'], a=song)
        for _ in range(frames):
            t.sid = []
            t.call(s['play'])
            out.append(tuple(t.sid))
    return out


def relocate(path, new_load, frames=20000, log=print):
    s = read_sid(path)
    load, body = s['load'], s['body']
    delta = new_load - load
    if delta & 0xff:
        raise ValueError("flytta ett jämnt antal sidor (256 byte)")
    t = Tracer(body, load)
    ref = scenario(t, s, frames)
    if t.unresolved:
        pcs = sorted(set(t.unresolved))[:10]
        raise RuntimeError("adresser som inte går att spåra: " +
                           ", ".join("$%04x %s" % p for p in pcs))
    out = bytearray(body)
    lo_page, hi_page = load >> 8, (load + len(body) - 1) >> 8
    for a in sorted(t.relocs):
        v = body[a - load]
        if not lo_page <= v <= hi_page + 1:
            raise RuntimeError("byten $%04x ($%02x) används som adress i låten men pekar "
                               "inte dit" % (a, v))
        out[a - load] = (v + (delta >> 8)) & 0xff
    s2 = dict(s, load=new_load, init=s['init'] + delta, play=s['play'] + delta)
    t2 = Tracer(bytes(out), new_load, track=False)
    got = scenario(t2, s2, frames)
    if got != ref:
        f = next(i for i, (a, b) in enumerate(zip(ref, got)) if a != b)
        raise RuntimeError("den flyttade låten låter annorlunda från bildruta %d" % f)
    log("sidreloc: $%04x -> $%04x, %d adressbyte flyttade, %d bildrutor x %d låtar "
        "identiska" % (load, new_load, len(t.relocs), frames, s['songs']))
    return bytes(out), sorted(t.relocs), s2


def main():
    args = sys.argv[1:]
    frames = 20000
    if '--frames' in args:
        i = args.index('--frames')
        frames = int(args[i + 1])
        del args[i:i + 2]
    body, relocs, s = relocate(args[0], int(args[1].lstrip('$'), 16), frames)
    for a in relocs:
        print("  $%04x" % a)


if __name__ == '__main__':
    main()
