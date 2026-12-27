# Mighty Flighty

Ett grottspel för Commodore 64, skrivet i 6502-assembler för
[KickAssembler](http://theweb.dk/KickAssembler/).

Du springer genom en grotta som scrollar åt vänster. Marken och taket går
upp och ner, det finns trappsteg att hoppa upp för och gropar att hoppa över,
och monster kommer från höger: gående, svävande och hoppande. Skjut dem
framåt, bakåt, uppåt eller snett uppåt, eller hoppa över dem. Efter en stund
står ett rymdskepp och väntar på marken. Spring in i det, så flyger du vidare
genom en slingrande grotta där monstren både springer på marken och flyger i
luften. Efter flygturen landar skeppet och nästa nivå börjar, med fler monster.

Var tredje nivå är annorlunda: du hoppar ut med **fallskärm** och kämpar dig
fram över en bana som ses **ovanifrån** (se [nivå 3](#nivå-3-banan-ovanifrån)).

![Startskärmens logo](docs/logo.gif)

![Huvudmenyn](docs/menu.png)
![Springfasen](docs/run.png)
![Flygfasen](docs/fly.png)

*(Skärmbilderna kommer från testmiljön i `tools/emu.py`, som använder ett
ersättningstypsnitt i stället för C64:ans tecken-ROM. På en riktig C64 eller i
VICE ser texten ut som vanligt.)*

---

## Så spelar du

Använd en joystick i **port 2**.

### Huvudmenyn

Överst står **SOFTWARE OF SWEDEN** i stora bokstäver. Bokstäverna böljar i
sidled: varje rasterlinje är förskjuten lite olika, så textens vänsterkant
bildar en sinuskurva som vandrar uppåt. Genom bokstäverna syns en svensk
flagga vars gula kors rör sig som en studsande basketboll sedd från sidan.
Den vågräta balken faller och studsar mot golvet i allt lägre studsar,
trycks ihop i varje nedslag och får sedan en ny knuff, som när man
dribblar. Den lodräta balken går med jämn fart i sidled och studsar
tvärt mot textens kanter, som mot en vägg, och trycks ihop där.

Under spelets titel rullar en text från höger till vänster. Den börjar med
upphovsmännen, **BY RON, WHITE KNIGHT, BEAST & WOLK**, och fortsätter med en hälsning
om att spelet gjordes för att fira SOS 40-årsjubileum. Texten står i
`scrollText` i `src/menu.asm`.

Menyn visar de **10 bästa resultaten** (namn och poäng). Det senast
inskrivna resultatet visas i gult. Starta en omgång med **FIRE**.

### Nivåer och vågor

Varje **nivå** består av en springfas och en flygfas. Springfasen har **4 vågor**
och flygfasen **6 vågor** (de två sista med hinder), som var och en är ungefär
13 sekunder lång. I varje våg kommer en ny blandning av monster.
Vågens nummer visas en stund på översta raden och står sedan i HUD:en som
`LV 01-2` (nivå 1, våg 2).

**Antalet monster som kan vara ute samtidigt ökar** med våg och nivå:

| Nivå | Våg 1-2 | Våg 3-4 |
|------|---------|---------|
| 1    | 2       | 3       |
| 2    | 3       | 4       |
| 3    | 4       | 5       |
| 4+   | 5       | 5       |

Monstren kommer också tätare på senare vågor och nivåer, och från nivå 3 blir
tunneln i flygfasen smalare. I flygfasens våg 5 och 6 (hindren) kan lika många
monster vara ute som nivåns nummer, men högst 3.

### Fas 1: springa (ca 50 sekunder)

| Joystick        | Funktion                                    |
|-----------------|---------------------------------------------|
| Upp             | Hoppa (släpp tidigt för ett lägre hopp)     |
| Höger / vänster | Spring fortare eller bromsa, vänd gubben    |
| Fire            | Skjut (håll in för att skjuta automatiskt)  |

Skotten går alltid vågrätt, åt det håll gubben tittar (höger eller
vänster). Skjuter du mitt i ett hopp går skottet vågrätt från den höjd
gubben är på just då.

* Du kan inte springa rakt upp för ett trappsteg. Du måste hoppa.
* Om en vägg skjuter dig ut över vänsterkanten blir du krossad.
* Ramlar du ned i en grop (med piggar i botten) förlorar du ett liv.
* Monster som går eller hoppar ned i en grop faller rakt ned på piggarna och
  försvinner.
* Rör du ett monster förlorar du ett liv.

| Våg | Monster                                                      |
|-----|--------------------------------------------------------------|
| 1   | Gående (gröna)                                               |
| 2   | Svävande (blå) + några gående                                |
| 3   | Hoppande (orange) + gående och svävande                      |
| 4   | Alla sorter blandat                                          |

Svävarna håller sig en bit ovanför marken och guppar. De låga skjuter du
rakt fram. De höga kan du gå under, men hoppar du in i dem dör du. Hoppa
och skjut när du är i höjd med dem.

### Fas 2: rymdskeppet (ca 80 sekunder)

Efter springfasen planar marken ut och ett **rymdskepp** står och väntar.
Grottan stannar när skeppet har kommit in på skärmen, och står still tills
du springer in i skeppet för att kliva ombord (+100 poäng).

| Joystick   | Funktion                                    |
|------------|---------------------------------------------|
| Alla håll  | Styr skeppet                                |
| Fire       | Skjut rakt fram                             |
| Fire + upp | Skjut snett uppåt                           |
| Fire + ned | Skjut snett nedåt                           |

* Grottan slingrar sig upp och ner. Nuddar du taket eller golvet exploderar
  skeppet.
* **Turbo:** ju längre fram skeppet flyger, desto fortare går det. I den
  bakre delen av skärmen går grottan 2 pixlar per bildruta, från mitten 3 och
  längst fram 4 (dubbelt så fort). Turbon tömmer mätaren uppe till höger
  (TURBO). Vanlig fart fyller på den igen. Är den tom (röd) går det i vanlig
  fart tills den fyllts på en fjärdedel. Medan en propeller syns finns ingen
  turbo. Snabbare flygning betyder fler poäng per sekund för sträckan, men
  mindre tid att reagera.

| Våg | Monster                                                      |
|-----|--------------------------------------------------------------|
| 1   | Flygande fladdermöss (lila)                                  |
| 2   | Fladdermöss + gående på marken                               |
| 3   | Sökminor (röda) som glider mot skeppets höjd + svävare. **Svävarna skjuter** mot skeppet |
| 4   | Alla sorter blandat, även hoppare. Svävarna skjuter          |
| 5   | **Roterande propellrar** + fladdermöss                       |
| 6   | Propellrar och **balkar som glider upp och ned** + fladdermöss och sökminor |

Svävarnas skott flyger åt vänster och styr långsamt mot skeppets höjd, så
de går att flyga undan. De skjuter oftare på senare nivåer.

**Hindren i våg 5 och 6** går inte att skjuta sönder: skotten stannar mot dem
och skeppet exploderar om det nuddar dem. Tunneln planar ut runt varje hinder.

* **Propellern** står mitt i en tunnel som är 8 rader hög och har ett blad
  rakt genom navet, så det finns inte plats att smita förbi ovanför eller
  under. Vänta in läget och flyg igenom när bladet är på väg bort från dig.
  Joystick vänster håller skeppet stilla mot grottan medan du väntar. I våg 5
  tar ett halvt varv 2,6 sekunder, i våg 6 1,3 sekunder.
* **Balken** (gul och röd, 48 pixlar bred) glider upp och ned mellan tak och
  golv i en 11 rader hög tunnel. Flyg förbi på den sida den är på väg bort
  från. Från nivå 4 glider den dubbelt så fort.

### Landning och nästa nivå

Efter flygfasens sjätte våg visas "PREPARE TO LAND". Under tiden marken
planar ut kan du flyga fritt utan att krocka med grottan. Sedan landar
autopiloten skeppet, du kliver ut och nästa nivå börjar.

### Nivå 3: banan ovanifrån

![Fallskärmshoppet i VICE](docs/niva3/vice_fallskarm.png)
![Banan ovanifrån i VICE](docs/niva3/vice_vag3.png)
![Porten i VICE](docs/niva3/vice_port.png)
![Multiplexern i VICE: 12 sprites](docs/niva3/vice_mux.png)

Nivå 3, 6, 9 och så vidare är en egen sorts nivå som ses ovanifrån.

* **Fallskärmshopp:** efter flygfasen på nivån innan visas "PREPARE TO JUMP".
  Sedan sjunker du ned med fallskärm mot landningsplatsen. Joysticken
  höger/vänster styr lite i sidled, och skuggan på marken visar var du landar.
* **På marken** styr du gubben åt alla åtta håll. Träd och sandsäckar stoppar
  dig. Banan rullar nedåt när du går uppåt i övre halvan av skärmen
  (ovanför `TD_SCROLL_Y`, y = 136), och den går aldrig bakåt. Det finns alltid en väg igenom.
* **Skjuta:** upp, vänster, höger eller snett upp åt vänster/höger, beroende
  på joysticken. Utan riktning går skottet uppåt.
* **Granat:** håll in fire och dra joysticken **nedåt**. Granaten kastas
  rakt uppåt, flyger i en båge (skuggan visar var den är) och smäller en bit
  framför dig. Alla soldater nära smällen dör. Antalet granater står uppe
  till höger (GRENADE).
* **Lådor** (öppna trälådor med gröna granater) ligger på marken från våg 2.
  Gå på en låda så får du 4 granater (högst 9).
* **Soldaterna** kommer uppifrån, går en bit nedåt, stannar och skjuter och
  går sedan vidare. De går runt träd och sandsäckar.

| Våg | Vad som händer                                               |
|-----|--------------------------------------------------------------|
| 1   | Soldaterna skjuter rakt nedåt                                |
| 2   | De skjuter också snett nedåt mot dig. Lådor med granater     |
| 3   | De kastar också handgranater mot där du står                 |
| 4   | Taggtråd: hela rader med taggtråd och bara en öppning. Rör du tråden dör du |

Efter våg 4 kommer en **mur med en port**. Banan slutar rulla och det står
"BLOW UP THE GATE!". Soldaterna kommer ut genom porten. Kasta granater mot
porten: tre träffar spränger den. Har du inga granater dyker en ny låda upp
efter några sekunder. När porten sprängs dör alla soldater, du får bonus och
nästa nivå börjar efter "STAGE CLEAR".

Så här såg planen ut (mockups med spelets grafik):

![Mockups av nivå 3](docs/niva3/oversikt.png)

### Tangenter (för att prova och testa)

| Tangent | Vad som händer                                                  |
|---------|-----------------------------------------------------------------|
| F1      | Hoppa till nästa våg                                            |
| F3      | Hoppa till nästa nivå (utan extraliv)                           |
| F5      | Mega-missiler av/på (flygfasen)                                 |
| F7      | 4 granater till, högst 9 (nivå 3)                               |

**Mega-missiler:** med F5 påslaget blir skotten rakt fram i flygfasen
mega-missiler: en stor missil med två små som cirklar runt den. De går
igenom monstren och dödar alla de träffar. Skotten snett upp och snett ned
är vanliga skott. Varje mega-missil är en enda sprite med 8 bilder som
byts via spritepekaren varannan bildruta.

### Poäng och liv

| Händelse                    | Poäng |
|-----------------------------|-------|
| Varje tecken-kolumn du tar dig fram | 1 |
| Gående monster              | 20    |
| Svävande monster            | 30    |
| Hoppande monster            | 30    |
| Fladdermus                  | 40    |
| Sökmina                     | 50    |
| Kliva in i rymdskeppet      | 100   |
| Nivå 3: varje rad du tar dig fram | 1 |
| Nivå 3: soldat              | 100   |
| Nivå 3: spränga porten      | 500 + 100 per granat kvar |

Du har **3 liv**. Du får **extraliv**:

* vid 1 000 poäng, vid 5 000 och sedan var 5 000:e poäng (10 000, 15 000 ...).
  Då hörs ett stigande ljud och "EXTRA LIFE!" visas. Gränserna är
  konstanter i `src/const.asm` (`EXTRA_FIRST`, `EXTRA_SECOND`, `EXTRA_STEP`).
* för varje klarad nivå (när skeppet landar, när du hoppar ut med
  fallskärm och efter "STAGE CLEAR").

Det blir ungefär 1,5-2 extraliv per nivå. Du kan ha högst 9 liv.

När du dör blinkar du en stund och kan då inte skadas av
monster (i flygfasen inte heller av grottväggarna). När liven är slut kommer
"GAME OVER". Räcker poängen till topplistan skriver du in tre tecken:
**upp/ned** byter tecken och **fire** går till nästa.

---

## Bygga och köra

Du behöver:

* Java (8 eller senare)
* [KickAssembler](http://theweb.dk/KickAssembler/) (`KickAss.jar`, version 5.x)
* En C64-emulator, till exempel [VICE](https://vice-emu.sourceforge.io/) (`x64sc`),
  eller en riktig C64

```sh
# Bygg (lägg KickAss.jar i projektmappen eller ange sökvägen)
KICKASS=/sökväg/till/KickAss.jar ./build.sh

# Bygg och starta i VICE
KICKASS=/sökväg/till/KickAss.jar ./build.sh run
```

Eller direkt:

```sh
java -jar KickAss.jar src/main.asm -o build/flighty64.prg
x64sc -autostart build/flighty64.prg
```

Programmet startar med en BASIC-rad (`10 SYS 6727`), så på en riktig C64 räcker
`LOAD"MIGHTY FLIGHTY",8,1` (eller `LOAD"*",8,1`) följt av `RUN`. På disken
(`.d64`) heter programmet `MIGHTY FLIGHTY`; filerna i `build/` heter fortfarande
`flighty64.*`.

Spelet är gjort för PAL-maskiner (50 Hz).

### Jämn rulltext och scrollning i VICE

En PAL-C64 ritar 50 bilder per sekund. På en skärm med 60 Hz måste VICE
visa var femte bild två gånger, och då ser rulltexten och grottan hackiga
ut, fast spelet flyttar dem exakt lika långt varje bildruta. Två sätt att
få det jämnt:

* **Ställ skärmen på 50 Hz** (i Windows skärminställningar, om skärmen
  klarar det) och kör VICE med vsync: `x64sc -VICIIvsync -autostart ...`.
  Varje bild visas då exakt en gång, i rätt takt.
* **Kör VICE i 60 bilder per sekund:** `x64sc -speed -60 -VICIIvsync
  -autostart build/flighty64.prg`. Rörelsen blir helt jämn på en 60 Hz-skärm,
  men allt går 20 % fortare (även ljudet).

---

## Projektstruktur

```
src/
  main.asm        Start, initiering, huvudloop och spelstart
  const.asm       Konstanter, minneskarta, zero page-variabler
  irq.asm         Raster-IRQ och skrivning av skuggregister till VIC
  screen.asm      Text, HUD och den dubbelbuffrade scrollningen
  cave.asm        Grottgeneratorn, ringbufferten och scrollsteget
  player.asm      Gubben (springa/hoppa), rymdskeppet, skott, död
  enemies.asm     Monster, skott, kollisioner, sprite-uppbyggnad
  sound.asm       Ljudeffekter på SID:ens kanal 3
  music_data.asm  (genererad) musiken, från music/*.sid
  menu.asm        Huvudmeny med topplista, "GAME OVER"
  logo.asm        Startskärmens logo med studsande svensk flagga
  topdown.asm     Nivå 3: banan ovanifrån, fallskärmshoppet, vertikal scroll
  tdobjects.asm   Nivå 3: soldater, skott, granater, lådor, taggtråd och porten
  mux.asm         Sprite-multiplexer (upp till 16 sprites, grottan och nivå 3)
  highscore.asm   Topplistan och namninmatning
  obstacles.asm   Flygfasens hinder: roterande propellrar och glidande balkar
  propeller_data.asm (genererad) propellerns blad per vinkel och pixelrad
  gfx_const.asm   (genererad) spritepekare, teckenkoder, kollisionsboxar
  gfx_data.asm    (genererad) tecken- och spritedata
tools/
  make_gfx.py     Ritar om grafiken från ASCII-konst -> gfx_*.asm
  make_propeller.py Räknar fram propellern -> propeller_data.asm (--sim: hur svår den är)
  gfx_level3.py   Grafiken för nivå 3 (delas av make_gfx.py och mockup-skriptet)
  mockup_level3.py Mockups av nivå 3 -> docs/niva3/
  ka_subset.py    Liten assembler för den KickAss-syntax spelet använder (test)
  emu.py          Minimal C64-testmiljö (py65) för provkörning och skärmbilder
  smoke_test.py   Automatiskt test: meny -> nivå 1 (alla vågor) -> nivå 2 -> game over -> topplista,
                  sedan nivå 3 (hopp, multiplexer, alla vågor, porten, nivå 4). --level3 kör bara nivå 3
  vice_test.py    Samma genomspelning i riktiga VICE via den binära monitorn
  vice_video.py   Botarna spelar i VICE och skriptet spelar in en video (MP4) med bild och ljud
  get_openroms.sh Hämtar fria C64-ROM:ar (MEGA65 Open ROMs) för VICE-testet
  sid2asm.py      Gör om en SID-fil till src/music_data.asm (--shadow: skuggregister, --reloc: flytta låten)
  sidreloc.py     Flyttar en SID-låt till en annan adress och kontrollerar att den låter likadant
music/
  mighty_flighty.sid  Musiken av Wolk//SoS//NOFX (GoatTracker 2): spellåten och menylåten
build.sh          Bygger med KickAssembler
```

### Ändra grafiken

All grafik ritas som ASCII-konst i `tools/make_gfx.py`:

```sh
python3 tools/make_gfx.py
```

Kommandot skriver om `src/gfx_const.asm` och `src/gfx_data.asm`. Kollisionsboxarna
räknas ut automatiskt från bilderna.

---

## Hur det fungerar

### Minneskarta

| Adress        | Innehåll                                                   |
|---------------|------------------------------------------------------------|
| `$0801-$080c` | BASIC-rad (`SYS`)                                          |
| `$080d-$7fff` | Programkod och grafikdata (källa). Musiken ligger sist i programfilen och får sträcka sig förbi `$8000` (den kopieras bort först av allt) |
| `$8000-$83ff` | Skärm A (VIC-bank 2)                                       |
| `$8400-$87ff` | Skärm B                                                    |
| `$8800-$8fff` | Teckenset: 0-63 från ROM, 64-72 grottan, 88-119 och 192-239 nivå 3 |
| `$8c00-$8de7` | Logotecknen (teckenkod 128-188, byggs vid start)           |
| `$9000-$9fff` | (VIC ser tecken-ROM här, används inte för grafik)          |
| `$a000-$aa7f` | Sprites (kopieras hit vid start)                           |
| `$bfff`       | Byte som VIC visar mellan rader ("tomgång"), alltid 0      |
| `$c000-$c1ff` | Ringbuffert för grottan, monster, skott, ljud, logons färger (körtid) |
| `$c200-$cbff` | Nivå 3: banan, 64 rader x 40 tecken (ringbuffert)          |
| `$cc00-$ccff` | Nivå 3: multiplexerns tabeller                             |
| `$cd00-$cd8f` | Nivå 3: soldater, fiendeskott, explosioner                 |
| `$e000-$edff` | Propellrarnas teckenlistor (RAM under KERNAL, byggs vid start) |
| `$ee00-$fc23` | Musiken: GoatTracker-spelaren och de två låtarna (RAM under KERNAL, kopieras dit vid start; zero page `$fd-$fe`) |

Grafiken ligger i VIC-bank 2 (`$dd00`). Programfilen blir då sammanhängande
utan tomrum, och koden har plats ända upp till `$7fff`. `smoke_test.py`
kontrollerar att kod och grafik slutar under `$8000`, att musiken inte skrivs
över vid starten och att propellrarnas listor inte når in i den. BASIC- och KERNAL-ROM
stängs av (`$01 = $35`), så spelet har hela zero page och egna
avbrottsvektorer på `$fffa-$ffff`.

### Mjuk scrollning med dubbelbuffring

* Grottan scrollas 2 pixlar per bildruta med `$d016` (finscroll, 38 kolumner).
* När finscrollen slår runt byts skärmbuffert (A ⇄ B) via `$d018`.
* Den dolda bufferten förbereds under de två följande bildrutorna: den synliga
  skärmen kopieras ett tecken åt vänster med en avrullad loop (övre halvan i
  ena bildrutan, nedre i nästa), och sedan ritas den nya kolumnen längst till
  höger.
* All logik räknar med världens läge för *nästa* bildruta. Skuggregister för
  sprites och scroll skrivs till VIC direkt efter vblank-avbrottet, så att
  sprites och bakgrund alltid flyttar sig i takt.

### Raster-avbrott

* **Linje 251** (under spelfältet): HUD-raden får ingen scroll och ingen
  multicolor. Huvudloopen får signalen att en ny bildruta börjar.
* **Linje 63** (i den tomma rad 1): byt till rätt skärmbuffert och sätt
  grottans finscroll. HUD:en står därför still medan grottan scrollar.
* På startskärmen ligger det övre avbrottet på **linje 55** i stället och kör
  logons rasterloop (se nedan).
* På nivå 3 ligger det på **linje 61**, se nedan.

### Musik och ljud

* Musiken är "Mighty Flighty" av Wolk//SoS//NOFX, gjord i GoatTracker 2.
  SID-filen har två låtar: **låt 1 spelas under spelet** (på kanal 1 och 2)
  och **låt 2 på menyn** (på alla tre kanalerna). Den ligger i
  `music/mighty_flighty.sid` och görs om till `src/music_data.asm` med
  `tools/sid2asm.py music/mighty_flighty.sid src/music_data.asm --shadow $c1e0 --reloc $ee00`.
* **Musiken är flyttad** från `$1000`, där den exporterades, till RAM:et
  under KERNAL (`$ee00`). Det gör `tools/sidreloc.py` (anropas av
  `sid2asm.py --reloc`): spelaren körs i en 6502-emulator, och för varje byte
  i register, minne och stack hålls reda på varifrån den lästes. När en
  adress in i låten används (operanden i en instruktion, även en som
  spelaren skrivit själv, pekaren vid `(zp),Y`, `JMP ()` och `RTS`) markeras
  byten som blev adressens höga del. Låten flyttas ett jämnt antal sidor, så
  bara de 218 höga adressbyten ändras. Sedan körs den flyttade låten bredvid
  originalet, och varje skrivning till SID:en jämförs bildruta för bildruta
  (20 000 bildrutor per låt, ca 6,5 minuter). Skiljer sig något, eller går
  en adress inte att spåra, avbryts flytten.
* Låten ligger sist i programfilen (`musicData`) och kopieras till `$ee00`
  först av allt vid start (`copyMusic`), innan teckensetet och grafiken
  kopieras in. Därför får den sträcka sig in i grafikens område vid
  laddningen, och bara kod och grafik behöver rymmas under `$8000`.
* Spelaren skriver till alla tre kanalernas register varje bildruta, även i
  låt 1 som inte spelar något på kanal 3. Därför styr `sid2asm.py` om
  spelarens sju `STA $d400-$d406,X` till skuggregister (`$c1e0`, 21 byte),
  och `musicOut` (som ligger bland den vanliga koden) kopierar dem till SID:en efter
  varje `MUSIC_PLAY`: kanal 1-2 under spelet, kanal 1-3 på menyn. Volym och
  filter skrivs direkt. Byter man låt (`musicMenu`/`musicGame`) nollställs
  skuggregistren och kanal 3.
* Musiken spelas från raster-avbrottet på linje 251, en gång per bildruta,
  både i menyn och i spelet. Den tar i snitt 518 och som mest 761 cykler
  (ca 8-12 rasterlinjer). Eftersom den ligger i avbrottet håller takten
  även när huvudloopen gör något tungt, till exempel när en ny nivå byggs.
* Under spelet har musiken kanal 1 och 2 och styr volym och filter. Alla
  ljudeffekter spelas därför på kanal 3. En effekt avbryts bara av en med
  samma eller högre prioritet (extraliv > död > upplockning > träff > hopp >
  skott).
* `smoke_test.py` kontrollerar att spelet bara skriver till kanal 3, att
  musiken aldrig rör kanal 3 och att det finns ledig tid kvar i varje
  bildruta.

### Nivå 3: vertikal scroll

* Banan byggs av block om 2x2 tecken (träd, sandsäckar, gräs ...) som läggs
  rad för rad i en ringbuffert med 64 teckenrader (`$c200`). En slumpad stig,
  fem block bred, hålls alltid fri från hinder.
* Finscrollen är `$d011` (yscroll 0-7), grovscrollen samma dubbelbuffring
  som i grottan: den synliga skärmen kopieras en rad nedåt till den dolda,
  och den nya raden ritas överst.
* HUD-raden står still. Den visas med yscroll 3 och 25 rader. Avbrottet på
  linje 61 väntar till linje 63 och sätter då spelplanens `$d011` (24 rader,
  yscroll = finscrollen). Nästa badline kommer därför först där spelplanen
  ska börja. När yscroll är 7 skulle det matcha själva linje 63, så då
  väntar avbrottet en linje till (annars kan VIC starta en badline mitt på
  linjen). 24-radsläget döljer den halva rad som scrollar in längst ned.
* Bakgrundsfärgen (gräs) slås på i vänsterkanten på samma linje, och HUD:en
  visas i 40 kolumner så att ramen inte ändrar bredd vid övergången.
* Fallskärmen är fyra vita hires-sprites (48x42 pixlar) och gubben i selen
  tre hires-sprites med en färg var på samma koordinater (svart, ljusröd,
  cyan). Tillsammans med skuggan används alla åtta sprites.
* Allt på marken (soldater, skott, granater, explosioner) har
  skärmkoordinater och flyttas en pixel nedåt varje gång banan scrollar.
  Hindren och taggtråden läses direkt ur ringbufferten, och när en låda
  plockas upp eller porten skadas skrivs nya block både i ringbufferten och
  i de två skärmbuffertarna.

### Sprite-multiplexer

På nivå 3 blir spelaren, 5 soldater, 4 fiendeskott, spelarens skott, två
granater med skuggor och explosioner fler än åtta sprites, och i grottan tar
rymdskeppet två. Varje bildruta läggs alla i en lista med "virtuella"
sprites (högst 16):

* Listan sorteras uppifrån och ned (insättningssortering, oftast redan nästan
  sorterad).
* De åtta översta skrivs till VIC i vblank som vanligt.
* Därefter får varje sprite den lägsta hårdvarusprite som är ledig igen
  (minst 24 linjer under den förra i samma hårdvarusprite). Ett
  raster-avbrott på linjen efter att den förra spriten har ritats klart
  skriver om x, y, pekare (i båda skärmbuffertarna), färg, multicolor- och
  x-bit. Finns ingen ledig visas spriten inte den bildrutan.
* En sprite som läggs in före en annan med samma y får alltid lägre nummer
  och ritas därför ovanpå. Så hamnar skeppets hires-detaljer över kroppen.
* Schemat byggs i huvudloopen och kopieras i vblank till tabellerna som
  avbrotten läser, så att avbrotten aldrig ser ett halvfärdigt schema.

### Startskärmens logo

* **Bokstäverna** byggs när programmet startar, från C64:ans egna ROM-tecken.
  Varje pixel blir 2×3 pixlar, så en bokstav blir 16×24 pixlar (2×3 tecken).
  Tecknen är **inverterade**: förgrunden är svart runt bokstaven, och själva
  bokstaven är ett hål där bakgrundsfärgen `$d021` syns.
* **Vågen i sidled:** raster-avbrottet på linje 55 kör en loop över
  rasterlinjerna 58-84. För varje linje skriver den `$d016` (finscroll 0-7
  pixlar ur `waveTab`) och `$d021` (blått eller gult). Fasen ökar 3 steg
  per linje och 1 steg per bildruta, så vågen vandrar. Logoraderna visas i
  38-kolumnsläge, så kanten som avslöjas när en linje flyttas döljs.
* **Tidpunkten** (uppmätt i VICE): på vanliga linjer skrivs `$d016` först,
  senast cykel 12. Ändras finscrollen medan bilden ritas blir det lösa
  pixlar i bakgrundsfärgen. `$d021` kommer strax efter; bakgrunden syns
  ändå inte förrän i bokstäverna. På en badline (första linjen i varje
  teckenrad) står CPU:n still från första läsningen efter cykel 12 till
  cykel 55. Badlinens värden skrivs därför i högerkanten på linjen före
  (fönstret är smalt: efter bildfönstret men före cykel 12, annars får hela
  badlinen förra linjens färg), och värdena för linjen efter badlinen
  skrivs i badlinens högerkant, direkt efter stoppet.
* **Den vågräta gula balken:** vilka linjer som är gula läses ur
  `bounceTop` (översta raden) och `bounceH` (tjockleken), en bildruta i
  taget. Tabellerna räknas ut i `tools/make_gfx.py`: fyra parabelstudsar
  (konstant tyngdkraft) med höjden 19, 13, 8 och 4 rader, där tiden i
  luften växer med roten ur höjden. I golvkontakten är balken 3 och sedan
  4 rader tjock (ihoptryckt), nära golvet där farten är hög 6 rader
  (utsträckt), annars 5. Serien är 139 bildrutor (ca 2,8 s) och börjar om.
* **Den lodräta gula balken** är sprite 0, höjdförstorad och placerad
  *bakom* förgrunden (`$d01b`). Den syns därför bara genom bokstavshålen.
  Den går 1 pixel per bildruta och vänder tvärt vid textens kanter. Vid
  väggen står den still i 3 bildrutor som en smalare sprite (4 pixlar i
  stället för 6, `SPR_FLAGBAR4`) med kanten kvar mot väggen.
* **Rulltexten** på rad 6 har egen finscroll: samma rasterloop sätter `$d016`
  för rasterlinje 99-106 och återställer den på linje 107. Båda är badlines,
  så värdena skrivs i högerkanten på linjen före (`d016AtLineEnd`). Raden
  visas i 38-kolumnsläge, så tecknen glider in och ut under ramen.
* Tillsammans blir rörelserna en bollbana: bågar mellan golvet och
  väggarna. Ett varv fram och tillbaka tar ca 11 sekunder.

### Grottgeneratorn

Varje kolumn beskrivs av antal takrader och golvrader. De senaste 64 kolumnerna
ligger i en ringbuffert tillsammans med färdiguträknade pixelhöjder, så att
kollisioner mot berget bara är en tabelluppslagning.

* **Springfasen:** segment på 3-10 kolumner med trappsteg (1-2 rader), ändringar
  i taket och gropar som är 3-4 kolumner breda. Öppningen är alltid minst 10 rader.
* **Landningen** (före och efter flygfasen): marken planar ut till en jämn yta.
* **Flygfasen:** generatorn väljer nya mål för tak och golv och glider mot dem
  ett steg varannan kolumn. Det ger en slingrande tunnel som är 7-11 rader hög.
* **Hindren** (flygfasens våg 5-6, `obstacles.asm`): generatorn sätter målen
  till hindrets form (8 rader för propellern, 11 för balken), väntar tills
  tunneln är där, låter den vara plan 3 kolumner, lägger hindret (6 kolumner)
  och sedan 4 plana kolumner till. Mellan två hinder går det minst 36
  kolumner, så två propellrar syns aldrig samtidigt.

### Propellern

* Propellern är ett block av 6x6 multicolor-tecken (48x48 pixlar). Tecknen
  lånas från logon (128-163), som byggs om när menyn visas.
* Kolumnerna i grottans ringbuffert har en byte till (`RING_PROP`) som säger
  vilken av blockets kolumner som ligger där. `drawRingColumn` ritar in
  blockets tecken ovanpå grottan, så propellern följer med grovscrollen och
  finscrollen precis som berget.
* Bladet smalnar av från navet ut mot spetsarna. Formen är konvex, så varje
  pixelrad är en enda horisontell bit. `tools/make_propeller.py` räknar ut
  start och slut för varje rad i 32 vinklar på ett halvt varv
  (`propeller_data.asm`, 3 kB).
* Propellern roterar genom att tecknens bilder byts. Att rita bladet ur
  spannen tar ca 7000 cykler, för mycket mitt i spelet. Därför ritas alla
  32 vinklar en gång när spelet startar, och de tecken som inte är tomma
  (12 i snitt, högst 14) sparas som listor i RAM:et under KERNAL
  (`$e000`, KERNAL är avslagen). Ett steg kopierar den nya vinkelns tecken
  och suddar de 1-2 tecken som blev tomma, ca 2400 cykler.
* Det görs direkt efter vblank, innan strålen når spelplanen, så bilden
  aldrig rivs, och var 4:e bildruta i den lättaste bildrutan i
  grovscrollens cykel (den som varken kopierar skärmen eller tar en ny
  kolumn). I våg 6 går propellern två vinklar per steg. Uppmätt i VICE tar
  huvudloopen som mest 252 av 312 rasterlinjer på nivå 5 med en propeller
  på skärmen.
* Krockar räknas mot bladet som det ser ut i just den vinkeln: för varje
  pixelrad som skeppets (eller skottets) box täcker jämförs boxen med
  radens bit.

Slumptalen kommer från en 16-bitars Galois-LFSR. Menyn drar slumptal varje
bildruta, så varje omgång blir olika beroende på när man trycker fire.

### Fysik och kollisioner

* Gubbens höjdled räknas i 8.8-fixtal (gravitation ≈ 0,22 px/bildruta²,
  hopphastighet −4,25 px/bildruta), vilket räcker för att hoppa ca 5 tecken högt.
* Kollision mot berget görs mot golv- och takhöjden i kolumnerna under
  gubbens vänstra och högra kant.
* Kollisioner mellan sprites (skott, monster, spelare, skepp) är
  boxkollisioner i 16-bitars x-led. Hårdvarukollisionerna används inte.
* Skotten har en egen hastighet i x och y (`B_DX`/`B_DY`). Riktningen väljs
  ur en tabell med åtta riktningar (`shotDX`/`shotDY` i `player.asm`).
* Varje monstertyp har en egen rörelse- och startrutin som anropas via
  hopptabeller (`moveTab`/`spawnTab`). Vilka typer som kommer i en våg står i
  `spawnTypes` i `enemies.asm`.

### Sprites

Alla sprites (i grottan och på nivå 3) fördelas av multiplexern, se
[Sprite-multiplexer](#sprite-multiplexer). I grottan är allt multicolor
med de delade färgerna vit och ljusröd, utom rymdskeppets detaljer:
skeppet är en multicolor-sprite (cyan kropp, vit cockpit, ljusröd rand och
låga) med en svart hires-sprite ovanpå med panellinjer, cockpitens ram och
nitar.

På nivå 3 är de delade färgerna svart och ljusröd i stället: figurerna ritas
snett uppifrån med svart kontur, gevär och kängor, hud i ljusrött och
uniformen i spritens egen färg (spelaren cyan, soldaterna bruna). Skottet och
explosionen har egna versioner där. Hindren känns av vid fötterna, så
huvudet kan gå in framför ett träd eller en sandsäck som står bakom.

--------|--------------------------------|
| 0      | Gubben / rymdskeppet (startskärmen: flaggans lodräta balk) |
| 1-2    | Spelarens skott                |
| 3-7    | Monster (max 5), rymdskeppet på marken, explosioner |

På nivå 3 fördelas sprites av multiplexern (se ovan).

Alla sprites är multicolor (delade färger: vit och ljusröd).

På nivå 3 är de delade färgerna svart och ljusröd i stället: figurerna ritas
snett uppifrån med svart kontur, gevär och kängor, hud i ljusrött och
uniformen i spritens egen färg (spelaren cyan, soldaterna bruna). Skottet och
explosionen har egna versioner där. Hindren känns av vid fötterna, så
huvudet kan gå in framför ett träd eller en sandsäck som står bakom.

---

## Testa utan C64/VICE

I `tools/` finns en liten testmiljö som kan bygga och köra spelet utan
KickAssembler och VICE (kräver Python 3, `py65` och `Pillow`):

```sh
pip install py65 pillow
python3 tools/smoke_test.py
```

`ka_subset.py` förstår bara den delmängd av KickAssembler-syntaxen som spelet
använder, och `emu.py` emulerar bara det spelet behöver (CPU, raster-IRQ,
joystick, teckenläge och sprites). Det ersätter inte ett test i VICE eller på
riktig hårdvara.

## Testa i VICE automatiskt

`tools/vice_test.py` kör spelet i riktiga VICE (`x64sc`, cykelexakt) och styr
det via VICE:s binära monitor. Skriptet stannar emulatorn en gång per
bildruta, läser spelets minne, styr gubben med samma enkla "bot" som
`smoke_test.py` och sparar skärmbilder direkt från VIC-II. Det spelar hela
vägen: menyn, alla vågor, rymdskeppet, flygfasen, landningen och nivå 2.
Sedan hoppar det till slutet av nivå 2 och spelar nivå 3 (fallskärmen och
banan ovanifrån, med en bot som söker väg runt hindren) fram till nivå 4.
Det fungerar utan skärm; finns ingen startas en virtuell skärm (Xvfb).

```sh
sudo apt install vice xvfb      # eller motsvarande
pip install pillow
tools/get_openroms.sh           # fria ersättnings-ROM:ar (se nedan)
python3 tools/vice_test.py --roms build/openroms
# skärmbilder hamnar i build/vice/
```

VICE behöver C64:ans ROM:ar (KERNAL, BASIC, teckengenerator). Originalen är
upphovsrättsskyddade och saknas i t.ex. Ubuntus VICE-paket. `get_openroms.sh`
hämtar därför [MEGA65 Open ROMs](https://github.com/MEGA65/open-roms), som är
fria (LGPL-3). Spelet stänger av KERNAL och BASIC direkt, så det enda som
märks är att typsnittet (även logons bokstäver) ser lite annorlunda ut. Har
du en vanlig VICE-installation med originalens ROM:ar kan du peka på dem i
stället (se hjälptexten i skriptet).

### Spela in en video

`tools/vice_video.py` låter botarna spela i VICE och spelar in en video med
bild och ljud: menyn, nivå 1, en stund av nivå 2, hoppet till nivå 3 (banan
ovanifrån) och början av nivå 4. Liven fylls på hela tiden. Spelet körs i
normal fart med ljud, så man ser och hör det medan det spelas in.

* Bilden hämtas ur VIC-II:s bildbuffert en gång per bildruta via den binära
  monitorn (VICE kan bara starta sin egen videoinspelning från menyn).
* Ljudet spelas in av VICE självt (`-soundrecdev wav`) och läggs på i
  efterhand. Det hamnar i takt med bilden inom en bildruta.
* `readJoy` patchas i RAM så att joysticken läses från en byte som skriptet
  skriver i, i stället för från `$dc00`.

```powershell
python tools/vice_video.py --vice C:/GTK3VICE-3.10-win64/bin/x64sc.exe
# blir build/video/flighty64.mp4 (1152x816, 3 gånger förstorat)
```

Kräver VICE 3.5 eller senare, ffmpeg och Pillow. Hur länge varje del pågår
ställs in med `--menu-sec`, `--cave-sec`, `--level2-sec`, `--level3-sec` och
`--level4-sec`.
`--obstacles` hoppar i stället direkt till flygfasens våg 5 och 6 på nivå 1
(propellrarna och balkarna). Där planerar boten: den provar olika höjder och
väntetider, följer bladet och balkarna några sekunder framåt och väljer en
väg förbi.

## Begränsningar

* Topplistan sparas inte på disk. Den finns kvar tills datorn stängs av eller
  återställs.
* Bara joystick i port 2 stöds.
