#!/usr/bin/env python3
"""
Automatiskt röktest för Mighty Flighty (utan KickAssembler/VICE).

1. Bygger src/main.asm med tools/ka_subset.py
2. Kör spelet i tools/emu.py med en enkel "bot" som spelar:
   meny (logo-effekten) -> springfas (4 vågor) -> rymdskepp -> flygfas (4 vågor)
   -> landning -> nivå 2 -> game over -> topplista
   och sedan nivå 3 (banan ovanifrån): slutet av nivå 2 -> "PREPARE TO
   JUMP" -> fallskärmshopp -> multiplexer -> 4 vågor -> porten sprängs ->
   STAGE CLEAR -> nivå 4
3. Kontrollerar att inget kraschar, att alla faser och alla monstertyper
   dyker upp och att en bildruta aldrig tar mer CPU-tid än vad som finns.

Kör:  python3 tools/smoke_test.py [--shots katalog] [--level3] [--extra]
      (--level3: bara testet av nivå 3, --extra: bara extraliven)
"""
import copy
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import emu  # noqa: E402

PRG = os.path.join(ROOT, 'build', 'flighty64.prg')
SYM = os.path.join(ROOT, 'build', 'flighty64.sym.json')
FRAME_CYCLES = 312 * 63


def check_frames(c, what, start, end=None):
    """Ledig tid per bildruta från bildruta start till end (tiden i waitLoop,
    då har huvudloopen och alla avbrott, även musiken, gjort sitt).
    Nivåövergångar (end) får ta flera bildrutor och räknas inte."""
    idle = c.frame_idle[start + 2:end]
    low = min(idle)
    print("%s: minst %d lediga cykler i en bildruta (%.0f%%)" % (what, low, 100.0 * low / FRAME_CYCLES))
    assert low > 0, "%s: en bildruta hann inte bli klar" % what


def check_sid(c, what):
    """Musiken äger kanal 1-2 och volym/filter, spelets effekter bara kanal 3."""
    game = {r for r, music in c.sid_writes if not music}
    music = {r for r, m in c.sid_writes if m}
    assert game and game <= set(range(0x0e, 0x15)), \
        "%s: spelet skriver till SID-register utanför kanal 3: %s" % (what, sorted(game))
    assert {0x00, 0x04, 0x07, 0x0b, 0x18} <= music, "%s: musiken spelas inte" % what
    assert not music & set(range(0x0e, 0x15)), "%s: musiken rör kanal 3" % what


def wait_menu(c):
    """Kör tills menyn är igång (initieringen tar några dussin bildrutor:
    tecken, logo, tabeller som räknas ut vid start)."""
    for _ in range(400):
        c.run_frame()
        if c.ram[addr(c, 'frameCount')] >= 10:
            return
    raise AssertionError("menyn kom aldrig igång")


def addr(c, name):
    return c.syms['consts'].get(name, c.syms['labels'].get(name))


def peek(c, name, ofs=0):
    return c.ram[addr(c, name) + ofs]


def column(c, x):
    fine = peek(c, 'fine')
    base = peek(c, 'ringBase')
    t = x - 24 - fine
    col = 0 if t < 0 else min(40, t >> 3)
    i = (base + col) & 63
    return peek(c, 'RING_CEILY', i), peek(c, 'RING_FLOORY', i)


def bot(c, f):
    """En enkel spelare: skjuter hela tiden, hoppar inför hinder, flyger i mitten."""
    px, py, phase = peek(c, 'px'), peek(c, 'py'), peek(c, 'phase')
    j = 16 if f % 12 < 6 else 0
    if phase != 2:
        feet = py + 21
        for dx in (20, 28, 36, 44):
            _, fy = column(c, px + dx)
            if fy < feet or fy == 255:
                j |= 1
        if phase == 1 and peek(c, 'scrollSpeed') == 0:
            j |= 8              # skeppet väntar: spring fram till det
        else:
            if px < 70:
                j |= 8
            if px > 100:
                j |= 4
    else:
        prop, bars = fly_obstacles(c)
        if prop or bars:
            return j | fly_plan(c, prop, bars)  # våg 5-6: förbi propellrar och balkar
        c1, f1 = column(c, px + 40)
        c2, f2 = column(c, px + 12)
        mid = (max(c1, c2) + min(f1, f2)) // 2 - 10
        if py > mid + 2:
            j |= 1
        elif py < mid - 2:
            j |= 2
        if px < 60:
            j |= 8
        if px > 80:
            j |= 4
    return j


_PROP_SPANS = []


def fly_obstacles(c):
    """Propellern och balkarna i flygfasen (obstacles.asm), läst ur minnet:
    (propeller eller None, lista med balkar)."""
    prop = None
    if peek(c, 'propOn'):
        col = (peek(c, 'propRing') - peek(c, 'ringBase')) & 63
        if col < 41 or col >= 64 - addr(c, 'PROP_COLS'):    # som propPos
            if col >= 64 - addr(c, 'PROP_COLS'):
                col -= 64
            prop = {'x': 24 + peek(c, 'fine') + 8 * col,
                    'top': addr(c, 'PLAY_Y0') + 8 * peek(c, 'propTop'),
                    'angle': peek(c, 'propAngle'), 'timer': peek(c, 'propTimer'),
                    'rate': addr(c, 'PROP_RATE'), 'step': peek(c, 'propStep')}
    bars = []
    for i in range(addr(c, 'NUM_MON')):
        if peek(c, 'M_TYPE', i) == addr(c, 'T_BAR'):
            x = peek(c, 'M_XLO', i) + 256 * peek(c, 'M_XHI', i)
            bars.append({'x': x - 65536 if x >= 32768 else x, 'y': peek(c, 'M_Y', i),
                         'up': peek(c, 'M_VY', i), 'v': peek(c, 'M_PHASE', i),
                         'lo': peek(c, 'M_BASEY', i), 'hi': peek(c, 'M_TIMER', i)})
    return prop, bars


_fly = {'plan': None, 'age': 0}


def fly_plan(c, prop, bars, horizon=60):
    """Skeppet förbi hindren. En plan = (höjd h, väntetid k): vänta k
    bildrutor (joystick vänster, så att skeppet står still mot grottan)
    medan skeppet glider mot höjden h, och flyg sedan åt höger. Varje plan
    följs `horizon` bildrutor framåt mot väggarna (som shipHitsWall),
    propellerns blad (samma tabeller som spelet, som propHit) och balkarna
    (som barMove och collisions). Den plan som klarar sig och väntar
    kortast väljs, och ny plan räknas ut var 4:e bildruta.
    Ut: joystickbitar."""
    if not _PROP_SPANS:
        import make_propeller
        _PROP_SPANS.extend(make_propeller.spans(f) for f in range(make_propeller.FRAMES))
    k = {n: addr(c, n) for n in ('S_LEFT', 'S_RIGHT', 'S_TOP', 'S_BOT', 'S_MIN_Y', 'S_MAX_Y',
                                 'PROP_SIZE', 'PROP_FRAMES', 'BAR_H')}
    walls = {}

    def wall(x):
        if x not in walls:
            walls[x] = column(c, x)
        return walls[x]

    def joy_at(plan, i, py):
        h, wait = plan
        j = 4 if i < wait else 8
        if py > h + 1:
            j |= 1
        elif py < h - 1:
            j |= 2
        return j

    # bildrutorna där propellern tar nästa vinkel (som propUpdate): när
    # timern är ute och scrollen går fine 3 -> 1 (2 px per bildruta)
    renders = [0] * (horizon + 1)
    if prop:
        timer, fine, n = prop['timer'], peek(c, 'fine'), 0
        for t in range(1, horizon + 1):
            if timer:
                timer -= 1
            if not timer and (fine - 2 * (t - 1)) % 8 == 3:
                n += 1
                timer = prop['rate']
            renders[t] = n

    def survive(plan, start):
        px, py = peek(c, 'px'), peek(c, 'py')
        bs = [dict(b) for b in bars]
        for t in range(1, horizon + 1):
            joy = joy_at(plan, start + t - 1, py)
            if joy & 1 and py >= k['S_MIN_Y'] + 2:
                py -= 2
            if joy & 2 and py < k['S_MAX_Y']:
                py += 2
            if joy & 4 and px >= 26:
                px -= 2
            if joy & 8 and px < 200:
                px += 2
            L, R, T, B = px + k['S_LEFT'], px + k['S_RIGHT'], py + k['S_TOP'], py + k['S_BOT']
            for x in (L, R):                    # grottan har flyttats 2*t pixlar
                cy, fy = wall(x + 2 * t)
                if T < cy or B >= fy:
                    return t
            if prop:
                n = renders[t]
                sp = _PROP_SPANS[(prop['angle'] + n * prop['step']) % k['PROP_FRAMES']]
                bx = prop['x'] - 2 * t
                for y in range(max(T, prop['top']), min(B, prop['top'] + k['PROP_SIZE'] - 1) + 1):
                    s = sp[y - prop['top']]
                    if s and L <= bx + 2 * s[1] + 1 and R >= bx + 2 * s[0]:
                        return t
            for b in bs:
                if b['up']:
                    b['y'] -= b['v']
                    if b['y'] < b['lo']:
                        b['y'], b['up'] = b['lo'], 0
                else:
                    b['y'] += b['v']
                    if b['y'] >= b['hi']:
                        b['y'], b['up'] = b['hi'], 1
                bx = b['x'] - 2 * t
                if L <= bx + 46 and R >= bx + 1 and T <= b['y'] + k['BAR_H'] - 1 and B >= b['y']:
                    return t
        return horizon + 1

    st = _fly
    st['age'] += 1
    if st['plan'] is None or st['age'] >= 4:
        px, py = peek(c, 'px'), peek(c, 'py')
        cy, fy = wall(px + 40)
        top, bot = cy - k['S_TOP'] + 2, fy - k['S_BOT'] - 3     # höjder där skeppet får plats
        heights = sorted({max(top, min(bot, h)) for h in range(top, bot + 1, 6)} | {py},
                         key=lambda h: abs(h - py))
        best = None
        for wait in range(0, 33, 4):
            for h in heights:
                t = survive((h, wait), 0)
                if best is None or (t, -wait) > best[0]:
                    best = ((t, -wait), (h, wait))
                if t > horizon:
                    break
            if best[0][0] > horizon:
                break
        st['plan'], st['age'] = best[1], 0
    j = joy_at(st['plan'], st['age'], peek(c, 'py'))
    if j & 8 and peek(c, 'px') > 100:
        j &= ~8                                 # inte för långt fram
    return j


class TdView:
    """Det nivå 3-boten behöver veta, läst ur minnet via get(namn, antal)."""

    def __init__(self, get):
        self.get = get
        st = get('tdState', 1)[0]
        self.state = st
        self.px = get('px', 1)[0] + 256 * get('pxHi', 1)[0]
        self.py = get('py', 1)[0]
        self.fine = get('tdFine', 1)[0]
        self.wrow = get('tdWrow', 1)[0]
        self.ring = get('MAP_RING', 64 * 40) if st in (2, 3) else None
        self.gren = get('tdGren', 1)[0]
        self.gate_y = get('tdGateY', 1)[0]
        self.pg_on = get('pgOn', 1)[0]
        # skjuta: kan ett skott gå i väg nu, och var står soldaterna?
        self.can_fire = get('fireCool', 1)[0] == 0 and 0 in get('B_ON', 2)
        n = TD_NUM_E
        types, xl, xh, ys = (get(k, n) for k in ('E_TYPE', 'E_XL', 'E_XH', 'E_Y'))
        self.soldiers = [(xl[i] + 256 * xh[i], ys[i]) for i in range(n) if types[i] == 1]

    def char_at(self, x, y):
        """Samma uträkning som tdCharAt i topdown.asm."""
        line = y + 1
        top = TD_TOP_LINE + self.fine
        row = self.wrow + 1 if line < top else self.wrow - ((line - top) >> 3)
        col = max(0, min(39, (x - 24) >> 3))
        return self.ring[(row & 63) * 40 + col]

    def solid(self, x, y):
        c = self.char_at(x, y)
        return c >= 192 or 112 <= c < 120      # hinder eller taggtråd

    def crate(self, x, y):
        return 108 <= self.char_at(x + 11, y + 15) < 112   # som tdCrateCheck

    def shot_stop(self, x, y):
        """Som tdShotBlocked: sandsäckar, muren och porten stoppar skott."""
        return 196 <= self.char_at(x, y) < 240


TD_BOX = ((6, 10), (17, 10), (6, 19), (17, 19))   # samma hörn som tdBlocked
TD_TOP_LINE = 67    # som i const.asm (tdRasterTop:s tabeller förutsätter 67)
TD_SCROLL_Y = 136   # som i const.asm: högre upp scrollar banan (kontrolleras i test_level3)
TD_NUM_E = 5        # NUM_E i tdobjects.asm


def td_aim(v):
    """Riktningen (joystickbitar) som träffar närmaste soldat, eller 0.
    Samma startpunkter och fart som tdFire (tdShotXO/YO/DX/DY), och
    soldatens mitt i träffboxen från tdEnemyBox (x+5..19, y+2..18).
    Skottens mitt räknas som (x+4, y+2) (skottet är 8x4)."""
    best = None
    for ex, ey in v.soldiers:
        cx, cy = ex + 12, ey + 10                   # soldatens mitt
        rx, ry = cx - v.px, cy - v.py               # relativt gubbens sprite
        if ry < -4 and abs(rx - 12) < 9:            # upp: skottet går längs x = px+12
            d = 1
        elif abs(ry - 10) < 8 and rx < 0:           # vänster: längs y = py+10
            d = 4
        elif abs(ry - 10) < 8 and rx > 16:          # höger: skottet börjar vid px+16
            d = 8
        elif ry < -4 and rx < 0 and abs((rx - ry) - 6) < 9:    # upp-vänster: x-y = px+6-py
            d = 5
        elif ry < -4 and rx > 12 and abs((rx + ry) - 18) < 9:  # upp-höger: x+y = px+18+py
            d = 9
        else:
            continue
        if not _td_shot_reaches(v, d, cx, cy):
            continue                                # tegel i vägen
        dist = abs(rx) + abs(ry)
        if best is None or dist < best[0]:
            best = (dist, d)
    return best[1] if best else 0


# skottens mitt när de skjuts (relativt gubbens sprite) och fart per bildruta,
# från tdShotXO/YO/DX/DY i topdown.asm (+4, +2 till skottets mitt)
_TD_SHOT = {1: (12, -4, 0, -6), 4: (4, 10, -6, 0), 8: (20, 10, 6, 0),
            5: (6, 0, -4, -4), 9: (18, 0, 4, -4)}


def _td_shot_reaches(v, d, cx, cy):
    """Följer skottet bildruta för bildruta som tdBullets och tdCollide:
    flytta, stanna mot tegel, träffa soldaten (boxarna överlappar)."""
    x0, y0, dx, dy = _TD_SHOT[d]
    x, y = v.px + x0, v.py + y0
    for _ in range(60):
        x += dx
        y += dy
        if y < TD_TOP_LINE - 6 or not 0 < x < 350:
            return False
        if v.shot_stop(x, y):
            return False
        if abs(x - cx) < 11 and abs(y - cy) < 10:
            return True
    return False


_td_plan = {'path': [], 'key': None, 'idle': 0}


def td_bot(v, f):
    """Nivå 3: hitta en väg (bredden först, rutnät på 4 pixlar) från gubben
    till ett mål och följ den. Målet är överkanten av spelplanen där banan
    kan scrolla vidare - eller vid porten: en plats under porten där en
    granat (fire + ned) når fram, eller en låda med granater."""
    if v.state not in (2, 3):
        return 0
    aim = td_aim(v) if v.can_fire else 0
    if aim:
        return aim | 16         # en soldat i skottlinjen: skjut åt det hållet
    j = 0
    plan = _td_plan

    def free(x, y):
        return not any(v.solid(x + a, y + b) for a, b in TD_BOX)

    if v.state == 2:
        def goal(x, y):
            return y <= TD_SCROLL_Y and free(x, y - 1)
        mode = 'scroll'
    elif v.gren:
        # samma villkor som tdGateBlast: smällen (x+13, y-70) inom 21
        # pixlar från portens mitt och 40 över till 10 under dess nederkant
        def goal(x, y):
            return abs(x + 13 - 184) < 21 and v.gate_y - 40 <= y - 70 <= v.gate_y + 10
        mode = 'gate'
    else:
        goal = v.crate
        mode = 'crate'
    key = (mode, v.wrow, v.fine)
    if plan['key'] != key or not plan['path'] or plan['idle'] > 8:
        plan['key'] = key
        plan['idle'] = 0
        plan['path'] = td_find_path(v, free, goal)
    path = plan['path']
    while path and path[0] == (v.px, v.py):
        path.pop(0)
        plan['idle'] = 0
    if mode == 'gate' and goal(v.px, v.py):
        return 0 if v.pg_on or f % 4 else 16 | 2      # kasta granat
    if not path:
        if mode == 'scroll' and v.py <= TD_SCROLL_Y and free(v.px, v.py - 1):
            return j | 1        # vid överkanten: uppåt (banan scrollar)
        if mode != 'scroll':
            return j
        return j | 2            # ingen väg syns: backa
    nx, ny = path[0]
    plan['idle'] += 1
    if nx < v.px:
        j |= 4
    elif nx > v.px:
        j |= 8
    if ny < v.py:
        j |= 1
    elif ny > v.py and not j & 16:
        j |= 2                  # (fire + ned är granatkast)
    return j


def td_find_path(v, free, goal):
    """Bredden först från gubben till en position där goal(x, y) är sant.
    Rutnät på 4 pixlar, vägen returneras som en lista positioner."""
    step = 4
    start = (v.px, v.py)
    prev = {start: None}
    queue = [start]
    found = None
    i = 0
    while i < len(queue):
        x, y = queue[i]
        i += 1
        if goal(x, y):
            found = (x, y)
            break
        for nx, ny in ((x, max(TD_SCROLL_Y, y - step)), (max(24, x - step), y),
                       (min(320, x + step), y), (x, min(222, y + step))):
            if (nx, ny) not in prev and free(nx, ny):
                prev[(nx, ny)] = (x, y)
                queue.append((nx, ny))
    if found is None:
        return []
    path = []
    node = found
    while node != start:
        path.append(node)
        node = prev[node]
    path.reverse()
    # dela upp i steg om 1 pixel (spelaren går 1 pixel per bildruta och axel)
    fine, (x, y) = [], start
    for nx, ny in path:
        while (x, y) != (nx, ny):
            x += (nx > x) - (nx < x)
            y += (ny > y) - (ny < y)
            fine.append((x, y))
    return fine


def emu_reader(c):
    def get(name, n):
        a = addr(c, name)
        return bytes(c.ram[a:a + n])
    return get


def test_level3(shots=None):
    """Nivå 3: övergången från nivå 2, hoppet, vågorna och nivå 4."""
    c = emu.load(PRG, SYM)
    assert addr(c, 'TD_TOP_LINE') == TD_TOP_LINE, "TD_TOP_LINE har ändrats: se tdRasterTop"
    assert addr(c, 'TD_SCROLL_Y') == TD_SCROLL_Y, "TD_SCROLL_Y har ändrats: ändra i smoke_test.py också"
    wait_menu(c)
    c.ram[addr(c, 'debugLevel')] = 2
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    assert peek(c, 'level') == 2 and peek(c, 'tdOn') == 0, "nivå 2 startade inte"
    # hoppa till slutet av flygfasen på nivå 2
    c.ram[addr(c, 'phase')] = 2
    c.ram[addr(c, 'scrollSpeed')] = 2
    c.ram[addr(c, 'wave')] = addr(c, 'NUM_FLY_WAVES') - 1
    c.ram[addr(c, 'waveCol')] = 159
    bonus = False
    for f in range(600):
        c.ram[addr(c, 'lives')] = 3
        c.ram[addr(c, 'invuln')] = 10
        c.run_frame()
        bonus = bonus or peek(c, 'lives') == 4  # extralivet (kan komma en bildruta före)
        if peek(c, 'tdOn'):
            break
    assert peek(c, 'tdOn') == 1 and peek(c, 'level') == 3, "nivå 3 startade inte efter nivå 2"
    assert bonus, "inget extraliv efter nivå 2"
    print("nivå 3: startade efter %d bildrutor (PREPARE TO JUMP)" % f)
    c.frame_busy.clear()
    c.sid_writes.clear()

    # fallskärmshoppet: gubben sjunker, åtta sprites (4 kupol, 3 lager, skugga)
    ys = []
    for f in range(400):
        c.joy = 8 if 30 < f < 50 else 0
        c.run_frame()
        if peek(c, 'tdState') == 0 and (ys or peek(c, 'py') < 110):   # efter tdStart
            ys.append(peek(c, 'py'))
            if len(ys) == 20:
                assert c.io[0x15] == 0xff, "fallskärmen ska använda alla 8 sprites"
                assert c.io[0x1c] == 0x80, "fallskärm och gubbe ska vara hires, skuggan multicolor"
                if shots:
                    c.render(os.path.join(shots, 'niva3_fallskarm.png'))
        if peek(c, 'tdState') == 2:
            break
    assert peek(c, 'tdState') == 2, "landade aldrig"
    assert ys == sorted(ys) and ys[-1] - ys[0] > 60, "gubben sjunker inte"
    print("nivå 3: landade efter %d bildrutor" % f)
    test_mux(copy.deepcopy(c), shots)

    # spela: banan scrollar, vågorna byts, STAGE CLEAR, nivå 4
    play_start = c.frame
    seen = set()
    wrow0, stuck, last_wrow = peek(c, 'tdWrow'), 0, None
    max_gren = gate_frames = kills = deaths = 0
    score = lambda: int(bytes(c.ram[addr(c, 'score'):addr(c, 'score') + 3]).hex())
    for f in range(9000):
        pstate, s0 = peek(c, 'pState'), score()
        v = TdView(emu_reader(c))
        c.joy = td_bot(v, f)
        c.ram[addr(c, 'lives')] = 3
        c.run_frame()
        st = (peek(c, 'level'), peek(c, 'tdOn'), peek(c, 'wave'), peek(c, 'tdState'))
        if st not in seen:
            print("bildruta %5d: nivå %d, ovanifrån %d, våg %d, läge %d" % ((f,) + st))
            seen.add(st)
            if shots and st[1] and st[3] in (3, 4):
                c.render(os.path.join(shots, 'niva3_port%d.png' % st[3]))
        max_gren = max(max_gren, peek(c, 'tdGren'))
        kills += score() - s0 >= 100          # en soldat = 100 poäng
        deaths += peek(c, 'pState') != 0 and pstate == 0
        if peek(c, 'tdOn') and peek(c, 'tdState') == 3:
            gate_frames += 1
            assert gate_frames < 3000, "porten sprängdes aldrig"
        if peek(c, 'tdOn') and peek(c, 'tdState') == 2:
            # HUD-raden 25 rader/yscroll 3, spelplanen 24 rader/yscroll = tdFine
            d011_hud = c.line_regs[52][0]
            d011_play = c.line_regs[100][0]
            assert d011_hud == 0x1b, "HUD-radens $d011: %02x" % d011_hud
            assert d011_play & 0x18 == 0x10, "spelplanens $d011: %02x" % d011_play
            w = peek(c, 'tdWrow')
            stuck = stuck + 1 if w == last_wrow else 0
            last_wrow = w
            if stuck >= 600 and shots:
                c.render(os.path.join(shots, 'niva3_fast.png'))
            assert stuck < 600, "boten har fastnat vid världsrad %d" % w
            if shots and f == 700:
                c.render(os.path.join(shots, 'niva3_spel.png'))
        if peek(c, 'level') == 4 and peek(c, 'tdOn') == 0:
            assert peek(c, 'lives') == 4, "inget extraliv efter nivå 3"
            break
    level3_end = c.frame - 2                # (övergången till nivå 4 räknas inte)
    for _ in range(5):                      # beginCave bygger grottan (flera bildrutor)
        c.run_frame()
    assert peek(c, 'level') == 4 and peek(c, 'tdOn') == 0 and peek(c, 'phase') == 0, \
        "nivå 4 (springfas) startade inte efter nivå 3"
    assert {s[2] for s in seen if s[1]} == {0, 1, 2, 3}, "alla vågor på nivå 3 nåddes inte"
    assert any(s[3] == 3 for s in seen) and any(s[3] == 4 for s in seen), "porten nåddes/sprängdes inte"
    assert max_gren > 0, "boten fick aldrig några granater"
    assert kills > 0, "inga soldater sköts"
    print("nivå 3: %d soldater skjutna, boten dog %d gånger, porten sprängd efter %d bildrutor" % (
        kills, deaths, gate_frames))
    busy = max(c.frame_busy[2:])
    print("nivå 3: klar efter %d bildrutor, mest CPU-tid %d cykler (%.0f%%)" % (
        f, busy, 100.0 * busy / FRAME_CYCLES))
    assert busy < FRAME_CYCLES, "en bildruta tog för lång tid"
    check_frames(c, "nivå 3 med musik", play_start, level3_end)
    check_sid(c, "nivå 3")


def test_mux(c, shots=None):
    """Multiplexern: 12 objekt på olika höjder ska alla synas, de 4 sista
    via raster-avbrott som återanvänder hårdvarusprite 0-3."""
    def place():
        for i in range(5):                      # soldater (står still)
            for name, val in (('E_TYPE', 1), ('E_XL', 40 + i * 50), ('E_XH', 0),
                              ('E_Y', 70 + i * 30), ('E_ST', 1), ('E_TM', 200), ('E_POSE', 0)):
                c.ram[addr(c, name) + i] = val
        for i in range(4):                      # fiendeskott (står still)
            for name, val in (('EB_ON', 1), ('EB_XL', 60 + i * 60), ('EB_XH', 0),
                              ('EB_Y', 75 + i * 35), ('EB_DX', 0), ('EB_DY', 0)):
                c.ram[addr(c, name) + i] = val
        for i in range(2):                      # explosioner
            x = 250 + i * 40
            for name, val in (('FX_T', 24), ('FX_XL', x & 255), ('FX_XH', x >> 8),
                              ('FX_Y', 90 + i * 70)):
                c.ram[addr(c, name) + i] = val
        c.ram[addr(c, 'tdSpawnT')] = 200
    c.joy = 0
    for _ in range(3):
        place()
        c.run_frame()
    c.run_frame()
    vs, mp = peek(c, 'vsN'), peek(c, 'mpN')
    assert vs == 12 and mp == 4, "multiplexern: %d sprites, %d i schemat" % (vs, mp)
    # varje schemalagd sprite ska ha sina register i VIC:en när den visas
    for k in range(mp):
        hw, y = peek(c, 'MP_HW', k), peek(c, 'MP_Y', k)
        regs, ptrs = c.line_spr[y + 1]
        # (pekaren kan skilja en bild: explosionerna animeras)
        assert regs[1 + 2 * hw] == y and regs[2 * hw] == peek(c, 'MP_X', k) \
            and abs(ptrs[hw] - peek(c, 'MP_P', k)) <= 1, \
            "multiplexad sprite %d (hårdvara %d, y %d) visas inte rätt" % (k, hw, y)
    if shots:
        c.render(os.path.join(shots, 'niva3_mux.png'))
    print("nivå 3: multiplexern visar %d sprites, %d av dem via raster-avbrott" % (vs, mp))


def test_memory():
    """Minnet: kod och grafik under $8000 (musiken ligger sist i programmet
    och får sträcka sig förbi, den kopieras till MUSIC_LOAD under KERNAL
    först av allt). Efter starten ska musiken ligga orörd där, och
    propellrarnas listor ($e000-) får inte nå in i den."""
    with open(PRG, 'rb') as f:
        prg = f.read()
    end = 0x0801 + len(prg) - 2
    c = emu.load(PRG, SYM)
    md, load, size = addr(c, 'musicData'), addr(c, 'MUSIC_LOAD'), addr(c, 'MUSIC_SIZE')
    assert md <= 0x8000, "kod och grafik ($%04x) går in i grafiken på $8000" % md
    assert end <= 0xd000, "programmet ($%04x) går in i I/O-området på $d000" % end
    src = prg[2 + md - 0x0801: 2 + md - 0x0801 + size]
    # kör starten (avbrotten är av) tills propInit har byggt listorna, innan
    # musiken har initierats och spelats (spelaren skriver i sitt eget minne)
    pi = addr(c, 'propInit')
    call = bytes([0x20, pi & 255, pi >> 8])
    at = prg.index(call, 2 + addr(c, 'start') - 0x0801) - 2 + 0x0801 + 3
    for _ in range(3000000):
        if c.mpu.pc == at:
            break
        c.mpu.step()
    assert c.mpu.pc == at, "starten kom aldrig förbi propInit"
    lists_end = peek(c, 'memDst') | peek(c, 'memDst', 1) << 8
    assert bytes(c.ram[load:load + size]) == src, "musiken på $%04x skrevs över vid starten" % load
    assert lists_end <= load, "propellerlistorna ($%04x) når in i musiken" % lists_end
    print("minne: kod+grafik slutar på $%04x (%d byte kvar under $8000), musiken $%04x-$%04x, "
          "propellerlistorna slutar på $%04x" % (md - 1, 0x8000 - md, load, load + size - 1,
                                                  lists_end - 1))


def test_extra_life():
    """Extraliv vid 1000, 5000 och sedan var 5000:e poäng, högst 9 liv."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    nxt = lambda: bytes(c.ram[addr(c, 'EXTRA_NEXT'):addr(c, 'EXTRA_NEXT') + 3]).hex()
    assert nxt() == '001000', "första extralivet ska vara vid 1000, inte %s" % nxt()

    def at(score, lives=None):
        if lives is not None:
            c.ram[addr(c, 'lives')] = lives
        c.ram[addr(c, 'invuln')] = 50               # monstren får inte störa
        a = addr(c, 'score')
        c.ram[a:a + 3] = bytes.fromhex(score)
        for _ in range(4):
            c.run_frame()
        return peek(c, 'lives'), nxt()

    assert at('000980', 3) == (3, '001000'), "extraliv för tidigt"
    assert at('001000') == (4, '005000'), "inget extraliv vid 1000"
    assert at('004980') == (4, '005000'), "extraliv för tidigt (5000)"
    assert at('005003') == (5, '010000'), "inget extraliv vid 5000"
    assert at('010000') == (6, '015000'), "inget extraliv vid 10000"
    assert at('015000', 9) == (9, '020000'), "fler än 9 liv"
    assert peek(c, 'hudMsgTimer') > 0, "EXTRA LIFE! visas inte"
    print("extraliv: vid 1000, 5000, 10000, 15000 ... (högst 9 liv)")


KEY_F1, KEY_F3, KEY_F5, KEY_F7 = (0, 4), (0, 5), (0, 6), (0, 3)   # (rad, kolumn)


def press(c, key, frames=3):
    c.keys = {key}
    for _ in range(4):
        c.run_frame()
    c.keys = set()
    for _ in range(frames):
        c.run_frame()


def test_keys():
    """F1 nästa våg, F3 nästa nivå, F5 mega-missiler av/på, F7 granater."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    c.ram[addr(c, 'invuln')] = 250
    c.keys = {KEY_F1}                       # hålls nere: bara en våg
    for _ in range(16):
        c.run_frame()
    c.keys = set()
    c.run_frame()
    assert peek(c, 'wave') == 1, "F1 (nedhållen) ska ge exakt en ny våg: %d" % peek(c, 'wave')
    press(c, KEY_F5)
    assert peek(c, 'megaOn') == 1, "F5 slog inte på mega-missilerna"
    press(c, KEY_F5)
    assert peek(c, 'megaOn') == 0, "F5 slog inte av mega-missilerna"
    press(c, KEY_F3, 5)
    assert peek(c, 'level') == 2 and peek(c, 'wave') == 0 and peek(c, 'tdOn') == 0, "F3 gav inte nivå 2"
    lives = peek(c, 'lives')
    press(c, KEY_F3, 5)
    assert peek(c, 'level') == 3 and peek(c, 'tdOn') == 1, "F3 gav inte nivå 3"
    assert peek(c, 'lives') == lives, "F3 ska inte ge extraliv"
    for _ in range(400):                    # vänta tills han har landat
        c.run_frame()
        if peek(c, 'tdState') == 2:
            break
    press(c, KEY_F7)
    press(c, KEY_F7)
    press(c, KEY_F7)
    assert peek(c, 'tdGren') == 9, "F7 gav inte granater (högst 9): %d" % peek(c, 'tdGren')
    press(c, KEY_F1)
    assert peek(c, 'wave') == 1, "F1 bytte inte våg på nivå 3"
    assert c.io[0xc02] == 0, "port A ska vara ingång efter tangentbordet (joysticken)"
    press(c, KEY_F3, 5)
    assert peek(c, 'level') == 4 and peek(c, 'tdOn') == 0, "F3 gav inte nivå 4"
    print("tangenter: F1 nästa våg, F3 nästa nivå, F5 mega av/på, F7 granater")


def test_ship_waits():
    """Rymdskeppet stannar på skärmen (och grottan med det) tills gubben
    har klivit in. Förut scrollade det ut till vänster och kom tillbaka."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    for _ in range(4):
        press(c, KEY_F1)
    assert peek(c, 'phase') == 1, "skeppet kom inte efter våg 4"
    ship = lambda: [i for i in range(8) if peek(c, 'M_TYPE', i) == addr(c, 'T_SHIP')]
    xs = []
    for f in range(600):                    # stå still och vänta
        c.ram[addr(c, 'invuln')] = 100
        c.run_frame()
        s_ = ship()
        if s_:
            xs.append(peek(c, 'M_XLO', s_[0]) + 256 * peek(c, 'M_XHI', s_[0]))
    assert len(ship()) == 1 and peek(c, 'scrollSpeed') == 0, "skeppet och grottan stannade inte"
    assert len(set(xs[-200:])) == 1 and xs[-1] <= 200, "skeppet står inte still: %s" % xs[-5:]
    for f in range(400):                    # gå till skeppet och hoppa in
        c.ram[addr(c, 'invuln')] = 100
        c.joy = 8 | (16 if f % 20 < 3 else 0) | (1 if f % 30 < 10 else 0)
        c.run_frame()
        if peek(c, 'phase') == 2:
            break
    c.joy = 0
    assert peek(c, 'phase') == 2 and peek(c, 'scrollSpeed') == 2, "kom inte in i skeppet / grottan scrollar inte"
    print("rymdskeppet väntar vid x=%d tills gubben kliver in" % xs[-1])


def test_floater_shoots(shots=None):
    """Flygfasen, våg 3-4: svävarna skjuter mot skeppet (inte i våg 1-2)."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    for _ in range(4):
        press(c, KEY_F1)
    c.ram[addr(c, 'phase')] = 2
    c.ram[addr(c, 'scrollSpeed')] = 2
    c.ram[addr(c, 'level')] = 6             # tätare skott

    def run(wave, frames):
        c.ram[addr(c, 'wave')] = wave
        c.ram[addr(c, 'py')] = 120              # mitt i grottan, inte mot golvet
        shots_seen, killed = 0, False
        for f in range(frames):
            for i in range(8):                  # en svävare framför skeppet
                c.ram[addr(c, 'M_TYPE') + i] = 0
            for name, val in (('M_TYPE', 5), ('M_XLO', 200), ('M_XHI', 0), ('M_SPEED', 0),
                              ('M_BASEY', 30), ('M_TIMER', peek(c, 'py')), ('M_PHASE', 0)):
                c.ram[addr(c, name)] = val
            c.ram[addr(c, 'spawnTimer')] = 200
            c.ram[addr(c, 'wave')] = wave
            c.ram[addr(c, 'lives')] = 3
            c.ram[addr(c, 'invuln')] = 0
            near = any(peek(c, 'CEB_ON', k) and peek(c, 'CEB_X', k) < peek(c, 'px') + 40
                       for k in range(3))
            c.run_frame()
            shots_seen += sum(peek(c, 'CEB_ON', k) for k in range(3))
            if peek(c, 'pState'):
                killed = near                   # dog av ett skott (inte av berget)
                if shots and wave == 2:
                    c.render(os.path.join(shots, 'svavare_skjuter.png'))
                break
        return shots_seen, killed

    seen, killed = run(1, 150)
    assert seen == 0, "svävarna ska inte skjuta i våg 2"
    c.ram[addr(c, 'pState')] = 0
    seen, killed = run(2, 150)
    assert seen > 0, "svävarna skjuter inte i våg 3"
    assert killed, "svävarens skott träffar inte skeppet"
    print("svävarna skjuter mot skeppet i flygfasens våg 3-4")


def test_gate_crate(shots=None):
    """Vid porten utan granater: den nya lådan ska gå att nå och plocka upp."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.ram[addr(c, 'debugLevel')] = 3
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for f in range(400):                        # fallskärmen ned
        c.run_frame()
        if peek(c, 'tdState') == 2:
            break
    for _ in range(4):                          # F1 x 4: muren med porten
        press(c, KEY_F1)
    _td_plan.update(path=[], key=None, idle=0)
    for f in range(3000):
        v = TdView(emu_reader(c))
        c.joy = td_bot(v, f)
        c.ram[addr(c, 'lives')] = 3
        c.run_frame()
        if peek(c, 'tdState') == 3:
            break
    assert peek(c, 'tdState') == 3, "porten nåddes inte"
    for i in range(5):                          # inga soldater som stör
        c.ram[addr(c, 'E_TYPE') + i] = 0
    c.ram[addr(c, 'tdGren')] = 0
    c.ram[addr(c, 'pgOn')] = 0
    c.ram[addr(c, 'tdCrateT')] = 1
    c.joy = 0
    c.run_frame()
    c.run_frame()
    ring = addr(c, 'MAP_RING')                  # bara den nya lådan (kolumn 8 eller 30)
    for i in range(64 * 40):
        if 108 <= c.ram[ring + i] < 112 and i % 40 not in (8, 9, 30, 31):
            c.ram[ring + i] = 88
    v = TdView(emu_reader(c))

    def free(x, y):
        return not any(v.solid(x + a, y + b) for a, b in TD_BOX)
    crates = [(x, y) for x in range(24, 320, 2) for y in range(TD_SCROLL_Y, 223)
              if v.crate(x, y) and free(x, y)]
    assert crates, "lådan vid porten går inte att nå"
    for f in range(600):                        # boten går och hämtar den
        for i in range(5):
            c.ram[addr(c, 'E_TYPE') + i] = 0
        c.ram[addr(c, 'tdSpawnT')] = 200
        c.ram[addr(c, 'lives')] = 3
        c.joy = td_bot(TdView(emu_reader(c)), f) & ~16     # bara gå, inte skjuta/kasta
        c.run_frame()
        if peek(c, 'tdGren'):
            break
    if shots:
        c.render(os.path.join(shots, 'niva3_portlada.png'))
    assert peek(c, 'tdGren') == 4, "lådan vid porten plockades inte upp"
    print("nivå 3: lådan vid porten går att nå (efter %d bildrutor)" % f)


def test_turbo(shots=None):
    """Flygfasen: längst fram går grottan 4 px/bildruta, i mitten 3, annars
    2. Turbon tömmer mätaren; tom mätare = vanlig fart tills den fyllts på."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    for _ in range(4):
        press(c, KEY_F1)
    c.ram[addr(c, 'phase')] = 2
    c.ram[addr(c, 'scrollSpeed')] = 2
    c.ram[addr(c, 'py')] = 120
    for i in range(8):
        c.ram[addr(c, 'M_TYPE') + i] = 0

    def fly(px, frames):
        speeds, idle0 = [], len(c.frame_idle)
        for _ in range(frames):
            c.ram[addr(c, 'px')] = px
            c.ram[addr(c, 'py')] = 120
            c.ram[addr(c, 'invuln')] = 100           # inga krockar med grottan
            c.ram[addr(c, 'lives')] = 3
            c.ram[addr(c, 'propOn')] = 0
            c.ram[addr(c, 'spawnTimer')] = 200
            c.run_frame()
            speeds.append(peek(c, 'scrollSpeed'))
        return speeds, min(c.frame_idle[idle0 + 1:])

    sp, _ = fly(60, 20)
    assert set(sp[2:]) == {2}, "vanlig fart längst bak: %s" % set(sp)
    sp, _ = fly(120, 20)
    assert set(sp[2:]) == {3}, "3 px/bildruta i mitten: %s" % set(sp)
    m0 = peek(c, 'turboMeter')
    sp, low = fly(180, 40)
    assert set(sp[2:]) == {4}, "4 px/bildruta längst fram: %s" % set(sp)
    assert peek(c, 'turboMeter') < m0 - 30, "turbon tömmer inte mätaren"
    if shots:
        c.render(os.path.join(shots, 'turbo.png'))
    assert low > 0, "en bildruta i turbo hann inte bli klar"
    sp, _ = fly(180, 300)                            # tills mätaren är tom
    assert peek(c, 'turboLock') == 1 and sp[-1] == 2, "tom mätare ska ge vanlig fart"
    sp, _ = fly(60, 200)                             # fyll på
    assert peek(c, 'turboLock') == 0, "mätaren låses inte upp när den fyllts på"
    sp, _ = fly(180, 5)
    assert sp[-1] == 4, "turbo igen efter påfyllning"
    c.ram[addr(c, 'propOn')] = 1                     # propeller: ingen turbo
    c.run_frame()
    assert peek(c, 'scrollSpeed') == 2, "ingen turbo medan en propeller syns"
    print("turbo: 2/3/4 px per bildruta efter skeppets x, mätaren töms och fylls på "
          "(minst %d lediga cykler i turbo)" % low)


def test_mega(shots=None):
    """F5 i flygfasen: skott rakt fram blir mega-missiler (en sprite, 8
    bilder) som går igenom monster. Snett upp/ned är vanliga skott."""
    c = emu.load(PRG, SYM)
    wait_menu(c)
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    for _ in range(4):                      # F1 x 4: rymdskeppet
        press(c, KEY_F1)
    c.ram[addr(c, 'phase')] = 2             # PH_FLY: sitt i skeppet
    c.ram[addr(c, 'scrollSpeed')] = 2
    for _ in range(60):
        c.ram[addr(c, 'invuln')] = 100
        c.run_frame()
    press(c, KEY_F5)
    assert peek(c, 'megaOn') == 1
    mega0 = addr(c, 'SPR_MEGA0')
    # två monster på rad framför skeppet
    for i in range(8):
        c.ram[addr(c, 'M_TYPE') + i] = 0
    py = peek(c, 'py')
    for i, x in enumerate((150, 200)):
        for name, val in (('M_TYPE', 2), ('M_XLO', x), ('M_XHI', 0), ('M_Y', py + 4),
                          ('M_SPEED', 0), ('M_BASEY', py + 4), ('M_PHASE', 0), ('M_TIMER', 0)):
            c.ram[addr(c, name) + i] = val
    c.ram[addr(c, 'spawnTimer')] = 200
    c.joy = 16
    c.run_frame()
    c.joy = 0
    seen_ptr, killed_first_alive = set(), False
    for f in range(40):
        c.ram[addr(c, 'invuln')] = 100
        c.ram[addr(c, 'M_Y')] = c.ram[addr(c, 'M_Y') + 1] = py + 4   # står still i höjd
        c.run_frame()
        for k in range(8):                  # (multiplexern väljer hårdvarusprite)
            if c.io[0x15] & (1 << k) and mega0 <= c.ram[0x8000 + 0x3f8 + k] < mega0 + 8:
                seen_ptr.add(c.ram[0x8000 + 0x3f8 + k])
        if peek(c, 'M_TYPE') == 4 and peek(c, 'B_ON') and peek(c, 'M_TYPE', 1) != 4:
            killed_first_alive = True           # första dog, missilen lever
        if shots and f == 6:
            c.render(os.path.join(shots, 'mega.png'))
    assert peek(c, 'B_MEGA') == 1 or peek(c, 'B_MEGA', 1) == 1, "skottet blev ingen mega-missil"
    assert peek(c, 'M_TYPE') != 2 and peek(c, 'M_TYPE', 1) != 2, "mega-missilen dödade inte båda monstren"
    assert killed_first_alive, "mega-missilen ska gå igenom första monstret"
    assert len(seen_ptr) >= 6, "mega-missilen animeras inte: %s" % sorted(seen_ptr)
    # snett upp är fortfarande ett vanligt skott
    for _ in range(20):
        c.run_frame()
    c.joy = 16 | 1
    c.run_frame()
    c.joy = 0
    c.run_frame()
    on = [k for k in range(2) if peek(c, 'B_ON', k)]
    assert on and all(peek(c, 'B_MEGA', k) == 0 for k in on), "snett upp ska vara vanligt skott"
    print("mega-missiler: en sprite, %d bilder, går igenom monster" % len(seen_ptr))


def main():
    shots = None
    if '--shots' in sys.argv:
        shots = sys.argv[sys.argv.index('--shots') + 1]
        os.makedirs(shots, exist_ok=True)

    r = subprocess.run([sys.executable, os.path.join(HERE, 'ka_subset.py'),
                        os.path.join(ROOT, 'src', 'main.asm'), '-o', PRG, '--sym', SYM])
    if r.returncode:
        sys.exit("Bygget misslyckades")
    test_memory()
    test_extra_life()
    test_keys()
    test_ship_waits()
    test_floater_shoots(shots)
    test_mega(shots)
    test_turbo(shots)
    test_gate_crate(shots)
    if '--level3' in sys.argv:
        test_level3(shots)
        print("OK")
        return
    if '--extra' in sys.argv:
        print("OK")
        return

    c = emu.load(PRG, SYM)
    wait_menu(c)
    assert peek(c, 'gameState') == 0, "menyn visas inte"
    if shots:
        c.render(os.path.join(shots, 'menu.png'))

    # startskärmens logo: blå/gul flagga i logons rasterlinjer, svart utanför,
    # bokstäverna böljar (egen finscroll per rasterlinje). Korset studsar:
    # vågräta balken mellan topp och golv (ihoptryckt vid golvet), lodräta
    # balken med jämn fart mellan väggarna (ihoptryckt vid väggen)
    wave = c.ram[addr(c, 'waveTab'):addr(c, 'waveTab') + 64]
    sym_spr = addr(c, 'SPR_FLAGBAR4')
    bars = []
    sprite_ptr = []
    row6 = []
    sprite_x = []
    gif = []
    for f in range(1024):
        c.run_frame()
        d021 = [c.line_regs[line][4] & 15 for line in range(55, 87)]
        assert d021[:4] == [0] * 4 and d021[-4:] == [0] * 4, "färgbyte utanför logon: %s" % d021
        inside = d021[4:28]
        assert set(inside) == {6, 7}, "logon ska ha blå och gul: %s" % inside
        top, n = inside.index(7), inside.count(7)
        assert 3 <= n <= 6 and inside[top:top + n] == [7] * n, "vågräta balken ska vara 3-6 rader i ett stycke: %s" % inside
        bars.append((top, n))
        d016 = [c.line_regs[line][1] for line in range(59, 83)]
        assert all(v & 0xf8 == 0 for v in d016), "logon ska vara 38 kolumner: %s" % d016
        xs = [v & 7 for v in d016]
        assert any(all(xs[i] == wave[(p + 3 * i) & 63] for i in range(24)) for p in range(64)),             "bokstäverna följer inte sinusvågen: %s" % xs
        assert c.line_regs[83][1] == 0x08, "menyn under logon ska ha 40 kolumner utan scroll"
        # rulltexten på rad 6 (rasterlinje 99-106) har egen finscroll
        d016 = [c.line_regs[line][1] & 0x1f for line in range(97, 109)]
        assert d016[0] == d016[1] == 0x08 and d016[-1] == 0x08, "fel $d016 runt rulltexten: %s" % d016
        assert len(set(d016[2:10])) == 1 and d016[2] < 8, "rulltextens $d016 ska vara 38 kolumner + finscroll: %s" % d016
        row6.append(bytes(c.ram[addr(c, 'SCREEN_A') + 240: addr(c, 'SCREEN_A') + 280]))
        sprite_x.append(c.io[0] | ((c.io[0x10] & 1) << 8))
        sprite_ptr.append(c.ram[addr(c, 'SCREEN_A') + 0x3f8])
        if shots and f < 300 and f % 2 == 0:
            from PIL import Image
            c.render(os.path.join(shots, '.frame.png'), scale=1)
            gif.append(Image.open(os.path.join(shots, '.frame.png')).crop((32, 24, 352, 104)).convert('P'))
    assert c.io[0x1b] & 1 and c.io[0x17] & 1, "flaggbalken ska vara höjdförstorad och bakom texten"
    assert len(set(row6)) > 20, "rulltexten rör sig inte"
    assert any(b'\x02\x19\x20\x12\x0f\x0e' in r for r in row6), "krediten syns inte i rulltexten"
    assert min(t for t, _ in bars) == 0, "balken studsar inte ända upp"
    floor = [(t, n) for t, n in bars if t + n == 24]
    assert any(n == 3 for _, n in floor), "balken trycks inte ihop mot golvet"
    assert sum(1 for t, n in bars if (t, n) == (21, 3)) >= 7, "för få studsar mot golvet"
    # ihoptryckt är balken 4 px bred, annars 6. Kanten mot väggen ligger
    # kvar, så minst en av kanterna flyttar högst 1 px per bildruta.
    right = [x + (4 if p == sym_spr else 6) for x, p in zip(sprite_x, sprite_ptr)]
    for i in range(len(sprite_x) - 1):
        assert min(abs(sprite_x[i + 1] - sprite_x[i]), abs(right[i + 1] - right[i])) <= 1,             "lodräta balken hoppar vid bildruta %d" % i
    steps = [b - a for a, b in zip(sprite_x, sprite_x[1:])]
    assert max(sprite_x) - min(sprite_x) > 260, "lodräta balken rör sig inte över hela texten"
    # vändningar bara vid väggarna, och där är balken ihoptryckt
    moving = [d for d in steps if d]
    turns = [i for i, (a, b) in enumerate(zip(moving, moving[1:])) if (a > 0) != (b > 0)]
    assert len(turns) >= 3, "lodräta balken studsar inte mellan väggarna"
    squashed = {x for x, p in zip(sprite_x, sprite_ptr) if p == sym_spr}
    assert squashed and all(x in (min(sprite_x), max(sprite_x)) for x in squashed),         "lodräta balken ska bara tryckas ihop vid väggarna: %s" % sorted(squashed)
    print("logo: vågrät balk rad 0-23 (%d golvstudsar), lodrät balk x %d-%d, %d väggstudsar" % (
        sum(1 for b in bars if b == (21, 3)), min(sprite_x), max(sprite_x), len(turns)))
    if shots:
        os.remove(os.path.join(shots, '.frame.png'))
        gif = [im.resize((640, 160)) for im in gif]
        gif[0].save(os.path.join(shots, 'logo.gif'), save_all=True, append_images=gif[1:],
                    duration=40, loop=0)

    # starta
    c.joy = 16
    c.run_frame()
    c.joy = 0
    for _ in range(3):
        c.run_frame()
    assert peek(c, 'gameState') == 1, "spelet startade inte"
    assert c.io[0x1b] == 0 and c.io[0x17] == 0 and c.io[0x1d] == 0, "spritelägen inte återställda"
    assert peek(c, 'logoOn') == 0, "logons raster körs fortfarande"
    c.frame_busy.clear()
    c.sid_writes.clear()

    seen = set()
    taken = set()
    monsters = set()
    for f in range(9000):
        c.joy = bot(c, f)
        c.ram[addr(c, 'lives')] = 3          # oändliga liv under testet
        lvl = peek(c, 'level')
        c.run_frame()
        if f == 0:
            # första varvet i huvudloopen bygger grottan (flera bildrutor);
            # den lediga tiden räknas från bildrutan efter att det är klart
            cave_first = c.frame
        if peek(c, 'level') > lvl:           # nivån klar: ett extraliv
            assert peek(c, 'lives') == 4, "inget extraliv efter nivå %d" % lvl
            print("extraliv efter nivå %d" % lvl)
        ph = peek(c, 'phase')
        st = (peek(c, 'level'), ph, peek(c, 'wave'))
        if st not in seen:
            print("bildruta %5d: nivå %d, fas %d, våg %d" % ((f,) + st))
            seen.add(st)
        for i in range(5):
            monsters.add(peek(c, 'M_TYPE', i))
        # skärmbild när spelaren och ett av de nya monstren syns
        def shown(types):
            for n in range(3, 8):
                x = c.io[n * 2] + (256 if c.io[0x10] & (1 << n) else 0)
                if c.io[0x15] & (1 << n) and 80 < x < 300 and peek(c, 'M_TYPE', n - 3) in types:
                    return True
            return False
        ok = shots and c.io[0x15] & 1 and peek(c, 'pState') == 0 and peek(c, 'waveCol') > 40
        if ok and ph == 0 and 'run' not in taken and shown((5, 6)) and peek(c, 'B_ON', 0):
            c.render(os.path.join(shots, 'run.png'))
            taken.add('run')
        if ok and ph == 2 and 'fly' not in taken and shown((7,)) and peek(c, 'B_ON', 0):
            c.render(os.path.join(shots, 'fly.png'))
            taken.add('fly')
        if peek(c, 'level') == 2 and peek(c, 'wave') == 1:
            break
    phases = {p for _, p, _ in seen}
    assert phases == {0, 1, 2, 3}, "alla faser nåddes inte: %s" % phases
    assert peek(c, 'level') == 2, "nivå 2 nåddes inte"
    assert {1, 2, 5, 6, 7} <= monsters, "alla monstertyper syntes inte: %s" % monsters
    busy = max(c.frame_busy[2:])
    print("mest CPU-tid i en bildruta: %d cykler (%.0f%%)" % (busy, 100.0 * busy / FRAME_CYCLES))
    assert busy < FRAME_CYCLES, "en bildruta tog för lång tid"
    check_frames(c, "grottan med musik", cave_first)
    check_sid(c, "grottan")

    # ge en topplisteplacering och låt spelaren dö
    s = addr(c, 'score')
    c.ram[s:s + 3] = bytes([0x00, 0x47, 0x11])
    c.ram[addr(c, 'lives')] = 1
    c.ram[addr(c, 'invuln')] = 0
    c.joy = 0
    for _ in range(2000):
        c.run_frame()
        if peek(c, 'gameState') == 2:
            break
    assert peek(c, 'gameState') == 2, "game over kom aldrig"
    for _ in range(220):
        c.run_frame()
    assert peek(c, 'hsPos') < 10, "resultatet hamnade inte på topplistan"
    for _ in range(3):                      # tre tryck på fire = "AAA"
        c.joy = 16
        c.run_frame()
        c.joy = 0
        c.run_frame()
    for _ in range(10):
        c.run_frame()
    assert peek(c, 'gameState') == 0, "kom inte tillbaka till menyn"
    pos = peek(c, 'hsPos')
    name = bytes(c.ram[addr(c, 'hsName') + pos * 3: addr(c, 'hsName') + pos * 3 + 3])
    assert name == b'\x01\x01\x01', "namnet sparades inte: %r" % name
    print("topplistan: plats %d, namn AAA" % (pos + 1))

    test_level3(shots)
    print("OK")


if __name__ == '__main__':
    main()
