#!/usr/bin/env python3
"""
vice_video.py - spelar Mighty Flighty i riktiga VICE med testbotarna och
spelar in ett videoklipp med bild och ljud (MP4).

Hur det går till:
  * x64sc startas med vanligt ljud (så att man ser och hör spelet medan
    det spelas in) och spelar samtidigt in ljudet i en WAV-fil
    (-soundrecdev wav).
  * Emulatorn stannas en gång per bildruta (när waitFrame returnerar, dvs.
    precis efter rasteravbrottet längst ned) via VICE:s binära monitor.
    Då hämtas bilden ur VIC-II:s bildbuffert och botten bestämmer
    joysticken. Stegningen hålls i normal fart (50 bildrutor/s), annars
    slänger VICE ljud ("sound buffer overflow").
  * readJoy läser joysticken från en byte i RAM i stället för $dc00, så
    att skriptet kan styra spelet utan att röra spelets variabler.
  * Bilden skickas till ffmpeg medan spelet körs. Till sist läggs ljudet
    på (WAV-filen slutar där sista bilden togs, så början klipps bort).

Upplägg: menyn, nivå 1 och början av nivå 2 med den enkla boten (som i
smoke_test), sedan hoppar skriptet till slutet av nivå 2 och spelar nivå 3
(banan ovanifrån) med den vägsökande boten, och avslutar en stund in på
nivå 4. Liven fylls på hela tiden så att botten aldrig dör.

Kräver: VICE 3.5 eller senare (x64sc), ffmpeg och Python 3 med Pillow.

Exempel (Windows):
  python tools/vice_video.py --vice C:/GTK3VICE-3.10-win64/bin/x64sc.exe
"""
import argparse
import json
import os
import shutil
import struct
import subprocess
import sys
import time
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

from vice_test import Monitor, Game          # noqa: E402
try:
    import emu                               # noqa: F401  (smoke_test behöver py65)
except ImportError:                          # botarna klarar sig utan emulatorn
    import types
    sys.modules['emu'] = types.ModuleType('emu')
from smoke_test import bot as cave_bot, TdView, td_bot   # noqa: E402

PORT = 6502
FPS_NUM, FPS_DEN = 985248, 19656             # PAL: 50,1246 bildrutor/s
FPS = FPS_NUM / FPS_DEN
JOY_BYTE = 0x03f0                            # ledig byte i kassettbufferten
# synlig del av PAL-skärmen (384x272 med ramen) i VICE:s bildbuffert
CROP_W, CROP_H = 384, 272
NUM_RUN_WAVES = 4                            # NUM_WAVES i const.asm


class PagedRam:
    """Läser spelets minne sida för sida (256 byte) och sparar sidorna
    tills nästa bildruta - botten läser många enstaka byte."""

    def __init__(self, mon, bank):
        self.mon, self.bank, self.pages = mon, bank, {}

    def clear(self):
        self.pages = {}

    def __getitem__(self, i):
        p = i >> 8
        if p not in self.pages:
            self.pages[p] = self.mon.mem_get(p << 8, (p << 8) | 255, self.bank)
        return self.pages[p][i & 255]


class Recorder:
    def __init__(self, a, syms, mon, ffmpeg):
        self.a, self.syms, self.mon = a, syms, mon
        self.g = Game(mon, syms)
        self.ram = PagedRam(mon, self.g.ram)
        self.ffmpeg = ffmpeg
        self.frames = 0
        self.joy = 0
        self.flat = None
        self.next_t = None

    # ---- uppstart: vänta på programmet, patcha readJoy, sätt stoppet
    def setup(self):
        mon, g, labels = self.mon, self.g, self.syms['labels']
        wf = labels['waitFrame']
        for _ in range(150):
            mon.stop()
            code = bytes(mon.mem_get(wf, wf + 15, g.ram))
            if code[0] == 0xa5:             # lda frameFlag
                break
            mon.resume()
            time.sleep(0.2)
        else:
            raise RuntimeError("programmet laddades aldrig")
        self.stop_pc = wf + code.index(0x60)
        rj = labels['readJoy']
        code = bytes(mon.mem_get(rj, rj + 15, g.ram))
        lda = rj + code.index(b'\xad\x00\xdc')   # lda $dc00
        mon.mem_set(JOY_BYTE, [0xff], g.ram)
        mon.mem_set(lda, [0xad, JOY_BYTE & 255, JOY_BYTE >> 8], g.ram)
        pal = mon.palette()
        self.flat = [c for rgb in pal for c in rgb] + [0] * (768 - 3 * len(pal))
        mon.checkpoint(self.stop_pc)
        mon.resume()
        self.wait_stop()

    def wait_stop(self):
        while True:
            b = self.mon.wait_event(0x62)        # "stopped"
            if struct.unpack('<H', b[:2])[0] == self.stop_pc:
                break
            self.mon.resume()

    # ---- en bildruta: ta bilden, kör en bildruta till, i normal fart
    def grab(self):
        from PIL import Image
        w, h, xo, yo, iw, ih, buf = self.mon.display()
        x0 = xo - (CROP_W - iw) // 2
        y0 = yo - 35                            # PAL: 35 rader ram överst
        img = Image.frombytes('P', (w, h), buf)
        img.putpalette(self.flat)
        img = img.crop((x0, y0, x0 + CROP_W, y0 + CROP_H)).convert('RGB')
        self.ffmpeg.stdin.write(img.tobytes())
        self.frames += 1

    def step(self):
        self.grab()
        self.mon.mem_set(JOY_BYTE, [0xff ^ (self.joy & 0x1f)], self.g.ram)
        now = time.perf_counter()
        if self.next_t is None or now - self.next_t > 0.1:
            self.next_t = now                   # efter: börja om i stället för att rusa ikapp
        elif self.next_t > now:
            time.sleep(self.next_t - now)
        self.next_t += 1 / FPS
        self.mon.resume()
        self.wait_stop()
        self.ram.clear()

    def peek(self, name, ofs=0):
        return self.g.peek(name, ofs)

    def poke(self, name, value, ofs=0):
        self.g.poke(name, value, ofs)

    def state(self):
        return tuple(self.ram[self.g.addr(n)] for n in ('level', 'phase', 'wave', 'tdOn', 'tdState'))

    def log(self, msg):
        print("%6.1f s  %s" % (self.frames / FPS, msg), flush=True)

    # ---- bara hindren i flygfasen (--obstacles)
    def play_obstacles(self, view):
        """Hoppar över springfasen (till rymdskeppet) och flygfasens våg 1-4,
        spelar våg 5 (propellrar) och 6 (propellrar och balkar) och slutar
        när skeppet har landat."""
        self.poke('wave', NUM_RUN_WAVES - 1)
        self.poke('waveCol', 159)
        f = 0
        while self.peek('phase') != 2:          # boten springer till skeppet
            self.joy = cave_bot(view, f)
            f += 1
            self.poke('lives', 3)
            self.step()
        self.log("flygfasen: hoppar till våg 5")
        self.poke('wave', self.g.addr('OB_WAVE') - 1)
        self.poke('waveCol', 159)
        seen = None
        for f in range(int(120 * FPS)):
            self.joy = cave_bot(view, f)
            self.poke('lives', 3)
            self.step()
            st = self.state()[:3]
            if st != seen:
                seen = st
                self.log("nivå %d, fas %d, våg %d" % st)
            if st[0] >= 2:
                break
        for f in range(int(2 * FPS)):
            self.joy = cave_bot(view, f)
            self.step()

    # ---- själva spelandet
    def play(self):
        a = self.a
        self.log("menyn")
        for _ in range(int(a.menu_sec * FPS)):
            self.step()
        self.joy = 16                           # fire: starta spelet
        for _ in range(3):
            self.step()
        self.joy = 0
        for _ in range(3):
            self.step()
        assert self.peek('gameState') == 1, "spelet startade inte"

        view = type('View', (), {})()
        view.syms, view.ram = self.syms, self.ram
        if a.obstacles:
            return self.play_obstacles(view)
        seen = None
        lv2_start = None
        for f in range(int(a.cave_sec * FPS)):
            self.joy = cave_bot(view, f)
            self.poke('lives', 3)
            self.step()
            st = self.state()[:3]
            if st != seen:
                seen = st
                self.log("nivå %d, fas %d, våg %d" % st)
            if st[0] >= 2 and lv2_start is None:
                lv2_start = f
            if lv2_start is not None and f - lv2_start > a.level2_sec * FPS:
                break

        # hoppa till slutet av flygfasen på nivå 2 (som F3, fast med flygningen kvar)
        self.log("hoppar till slutet av nivå 2")
        view_f = 0
        jumped = None
        while not self.peek('tdOn'):
            lv = self.peek('level')
            if lv != jumped:            # en gång per nivå tills nivå 3 börjar
                jumped = lv
                self.poke('phase', 2)
                self.poke('scrollSpeed', 2)
                self.poke('wave', self.g.addr('NUM_FLY_WAVES') - 1)
                self.poke('waveCol', 159)
            self.joy = cave_bot(view, view_f)
            view_f += 1
            self.poke('lives', 3)
            self.poke('invuln', 10)
            self.step()
            if view_f > 1500:
                raise RuntimeError("nivå 3 startade inte")
        self.log("nivå 3: fallskärmshoppet")

        def get(name, n):
            ad = self.g.addr(name)
            return self.mon.mem_get(ad, ad + n - 1, self.g.ram)

        seen = None
        end = None
        self.joy = 0
        for f in range(int(a.level3_sec * FPS)):
            st = self.state()
            if st[3] and st[4] in (2, 3):
                self.joy = td_bot(TdView(get), f)
            else:
                self.joy = 0
            self.poke('lives', 3)
            self.step()
            st = self.state()
            if st != seen:
                seen = st
                self.log("nivå %d, ovanifrån %d, våg %d, läge %d" % (st[0], st[3], st[2], st[4]))
            if st[0] >= 4 and not st[3]:
                end = f
                break
        if end is None:
            self.log("nivå 3 tog längre tid än %d s - slutar här" % a.level3_sec)
            return
        self.log("nivå 4")
        f = 0
        for _ in range(int(a.level4_sec * FPS)):
            self.joy = cave_bot(view, f)
            f += 1
            self.poke('lives', 3)
            self.step()


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[1])
    ap.add_argument('--vice', default=shutil.which('x64sc') or 'x64sc',
                    help='sökväg till x64sc')
    ap.add_argument('--ffmpeg', default='ffmpeg')
    ap.add_argument('--sounddev', default='dx' if os.name == 'nt' else 'sdl',
                    help="VICE:s ljudenhet (t.ex. pulse, alsa; wav om datorn saknar ljud - "
                         "då hörs inget men ljudet spelas ändå in)")
    ap.add_argument('--out', default=os.path.join(ROOT, 'build', 'video', 'flighty64.mp4'))
    ap.add_argument('--scale', type=int, default=3, help='förstoring (heltal, skarpa pixlar)')
    ap.add_argument('--menu-sec', type=float, default=10)
    ap.add_argument('--cave-sec', type=float, default=180, help='högst så länge på nivå 1-2')
    ap.add_argument('--level2-sec', type=float, default=20, help='så länge på nivå 2 före hoppet')
    ap.add_argument('--level3-sec', type=float, default=240)
    ap.add_argument('--level4-sec', type=float, default=8)
    ap.add_argument('--obstacles', action='store_true',
                    help='bara hindren: hoppa direkt till flygfasens våg 5-6 på nivå 1')
    a = ap.parse_args()

    out_dir = os.path.dirname(os.path.abspath(a.out))
    os.makedirs(out_dir, exist_ok=True)
    base = os.path.splitext(os.path.abspath(a.out))[0]
    wav, raw = base + '.wav', base + '_bild.mkv'
    for p in (wav, raw):
        if os.path.exists(p):
            os.remove(p)

    prg = os.path.join(ROOT, 'build', 'flighty64.prg')
    sym = os.path.join(ROOT, 'build', 'flighty64.sym.json')
    r = subprocess.run([sys.executable, os.path.join(HERE, 'ka_subset.py'),
                        os.path.join(ROOT, 'src', 'main.asm'), '-o', prg, '--sym', sym])
    if r.returncode:
        sys.exit("Bygget misslyckades")
    with open(sym) as f:
        syms = json.load(f)

    ff = subprocess.Popen([a.ffmpeg, '-loglevel', 'error', '-y',
                           '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '%dx%d' % (CROP_W, CROP_H),
                           '-framerate', '%d/%d' % (FPS_NUM, FPS_DEN), '-i', '-',
                           '-c:v', 'libx264', '-preset', 'ultrafast', '-qp', '0', raw],
                          stdin=subprocess.PIPE)
    # wav som ljudenhet: inget hörs, men allt skrivs till filen (för datorer
    # utan ljudkort; med dummy får inspelningen inga ljudprover)
    snd = (['-sounddev', 'wav', '-soundarg', wav] if a.sounddev == 'wav' else
           ['-sounddev', a.sounddev, '-soundrecdev', 'wav', '-soundrecarg', wav])
    cmd = [a.vice, '-default'] + snd + [
           '-autostartprgmode', '1', '+drive8truedrive',
           '-binarymonitor', '-binarymonitoraddress', 'ip4://127.0.0.1:%d' % PORT,
           '-autostart', prg]
    log = open(base + '_vice.log', 'w')
    vice = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)
    rec = mon = None
    try:
        mon = Monitor(PORT)
        rec = Recorder(a, syms, mon, ff)
        rec.setup()
        rec.play()
    finally:
        ff.stdin.close()
        ff.wait()
        try:
            if mon:
                mon.quit()              # VICE avslutas och skriver klart WAV-filen
            vice.wait(timeout=30)
        except Exception:
            vice.kill()
    if not rec or not rec.frames:
        sys.exit("ingen bild spelades in")

    with wave.open(wav) as w:
        wav_sec = w.getnframes() / w.getframerate()
    video_sec = rec.frames / FPS
    offset = max(0.0, wav_sec - video_sec)      # WAV-filen slutar vid sista bilden
    print("bild %.1f s (%d bildrutor), ljud %.1f s, ljudet börjar %.3f s in" % (
        video_sec, rec.frames, wav_sec, offset))
    fade = max(0.0, video_sec - 1.5)
    s = a.scale
    r = subprocess.run([a.ffmpeg, '-loglevel', 'error', '-y', '-i', raw,
                        '-ss', '%.4f' % offset, '-i', wav,
                        '-map', '0:v', '-map', '1:a',
                        '-vf', 'scale=%d:%d:flags=neighbor,fade=t=out:st=%.2f:d=1.5' % (
                            CROP_W * s, CROP_H * s, fade),
                        '-af', 'afade=t=out:st=%.2f:d=1.5' % fade,
                        '-c:v', 'libx264', '-preset', 'slow', '-crf', '16', '-pix_fmt', 'yuv420p',
                        '-c:a', 'aac', '-b:a', '192k', '-shortest', '-movflags', '+faststart',
                        a.out])
    if r.returncode:
        sys.exit("ffmpeg misslyckades")
    with open(base + '_vice.log') as f:
        drops = sum('overflow' in line for line in f)
    if drops:
        print("VARNING: VICE slängde ljud %d gånger (se %s_vice.log)" % (drops, base))
    print("Klart:", a.out)


if __name__ == '__main__':
    main()
