// ===================================================================
// Mighty Flighty - konstanter, minneslayout och variabler
// ===================================================================
//
// Minneskarta:
//   $0801-$7fff  BASIC-start, programkod och grafikdata (källa); musiken
//                ligger sist i programfilen och får gå förbi $8000
//   VIC-bank 2 ($8000-$bfff):
//   $8000-$83ff  Skärm A (dubbelbuffring)
//   $8400-$87ff  Skärm B (dubbelbuffring)
//   $8800-$8fff  Teckenset (tecken 0-63 kopieras från ROM, 64+ egna)
//   $9000-$9fff  (VIC ser tecken-ROM här - används inte för grafik)
//   $a000-$afff  Sprites (kopieras dit vid start)
//   $bfff        "Tomgångsbyte" som VIC visar mellan rader (= 0)
//   $c000-$cbff  Variabler/tabeller som inte behöver laddas
//   $e000-$edff  Propellerns teckenlistor (RAM under KERNAL, byggs vid start)
//   $ee00-$fc23  Musiken (RAM under KERNAL, kopieras dit vid start)
//
// BASIC- och KERNAL-ROM slås av ($01 = $35), så hela zero page är vår.
// ===================================================================

.const VIC_BANK   = $8000
.const SCREEN_A   = $8000
.const SCREEN_B   = $8400
.const CHARSET    = $8800
.const SPRITES    = $a000
.const IDLE_BYTE  = $bfff
.const COLORRAM   = $d800
.const SCREEN_B_OFS_HI = $04      // >(SCREEN_B - SCREEN_A)
.const COLOR_OFS_HI    = $58      // >(COLORRAM - SCREEN_A)

.const D018_A     = $02           // skärm +$0000, tecken +$0800 (i bank 2)
.const D018_B     = $12           // skärm +$0400, tecken +$0800
.const D016_MENU  = $08           // 40 kolumner, multicolor av (text i alla färger)
.const D016_HUD   = $00           // 38 kolumner, multicolor av, ingen scroll
.const D016_GAME  = $10           // 38 kolumner, multicolor på (+ finscroll)

// Spelfält
.const PLAY_TOP   = 2             // första teckenraden i grottan
.const PLAY_ROWS  = 23            // antal rader i grottan (rad 2-24)
.const PLAY_Y0    = 66            // sprite-y för grottans överkant (50+8*2)
.const PLAY_Y1    = 250           // sprite-y för grottans underkant
.const PIT_Y      = $ff           // "golv" i en grop

// Raster-IRQ
.const IRQ_LINE_BOTTOM = 251
.const IRQ_LINE_TOP    = 63
.const IRQ_LINE_LOGO   = 55       // startskärmen: före logon på rad 1-3
.const IRQ_LINE_TD     = 61       // nivå 3: före den vertikala finscrollen

// Spel-tillstånd
.const ST_MENU     = 0
.const ST_PLAY     = 1
.const ST_GAMEOVER = 2

// Faser
.const PH_RUN      = 0            // gubben springer
.const PH_LANDING  = 1            // rymdskeppet väntar på marken
.const SHIP_STOP_X = 200          // där skeppet stannar (och grottan med det)
.const PH_FLY      = 2            // vi flyger rymdskeppet
.const PH_DOCK     = 3            // skeppet landar, nästa nivå börjar

// Varje fas består av 4 vågor med olika sorters monster. Flygfasen har
// två till: våg 5 med roterande propellrar, våg 6 med propellrar och
// balkar som glider upp och ned (obstacles.asm).
.const WAVE_LEN    = 160          // kolumner per våg (ca 13 sekunder)
.const NUM_WAVES   = 4
.const NUM_FLY_WAVES = 6
.const OB_WAVE     = 4            // första vågen (räknat från 0) med hinder

// Joystick-bitar (efter eor #$ff)
.const JOY_UP    = $01
.const JOY_DOWN  = $02
.const JOY_LEFT  = $04
.const JOY_RIGHT = $08
.const JOY_FIRE  = $10

// Färger
.const COL_BLACK      = 0
.const COL_WHITE      = 1
.const COL_RED        = 2
.const COL_CYAN       = 3
.const COL_PURPLE     = 4
.const COL_GREEN      = 5
.const COL_BLUE       = 6
.const COL_YELLOW     = 7
.const COL_ORANGE     = 8
.const COL_BROWN      = 9
.const COL_LIGHT_RED  = 10
.const COL_DARK_GREY  = 11
.const COL_GREY       = 12
.const COL_LIGHT_GREEN= 13
.const COL_LIGHT_BLUE = 14
.const COL_LIGHT_GREY = 15

.const CAVE_CR_RUN = 8 + COL_GREEN    // färg-RAM i grottan (multicolor-bit + färg)
.const CAVE_CR_FLY = 8 + COL_CYAN

// Spelare
.const P_LEFT     = 6             // kroppens box relativt spritens x/y
.const P_RIGHT    = 17
.const P_TOP      = 2
.const P_H        = 21            // fötterna ligger på y+21
.const P_MIN_X    = 18            // tryckt längre åt vänster = krossad
.const P_MAX_X    = 190
.const GRAVITY    = $38           // 8.8 fixtal, ca 0.22 px/frame^2
.const JUMP_HI    = $fb           // hopphastighet -4.25 px/frame
.const JUMP_LO    = $c0
.const MAX_FALL   = 5

// Skeppet
.const S_LEFT     = BOX_SHIP_L + 2
.const S_RIGHT    = BOX_SHIP_R - 1
.const S_TOP      = BOX_SHIP_T + 1
.const S_BOT      = BOX_SHIP_B
.const S_MIN_Y    = PLAY_Y0 - 4
.const S_MAX_Y    = PLAY_Y1 - 16

// Objekt
.const NUM_MON    = 5             // monster-slottar (sprite 3-7)
.const NUM_BUL    = 2             // skott (sprite 1-2)

.const T_NONE     = 0
.const T_WALKER   = 1             // går på marken
.const T_FLYER    = 2             // fladdermus, flyger i sinusvåg
.const T_SHIP     = 3             // rymdskeppet som står på marken
.const T_BOOM     = 4             // explosion
.const T_FLOATER  = 5             // svävar en bit ovanför marken
.const T_HOPPER   = 6             // hoppar fram längs marken
.const T_SEEKER   = 7             // flygande mina som söker sig mot skeppet
.const T_BAR      = 8             // balk som glider upp och ned (går inte att skjuta)
.const FELL_IN_PIT = $ff          // M_PHASE för gående/hoppare som ramlat ned i en grop
.const NUM_TYPES  = 9

// Skottriktningar (index i shotXXX-tabellerna)
.const SHOT_RIGHT    = 0
.const SHOT_LEFT     = 1
.const SHOT_UP       = 2
.const SHOT_UPRIGHT  = 3
.const SHOT_UPLEFT   = 4
.const SHOT_FLY      = 5
.const SHOT_FLYUP    = 6
.const SHOT_FLYDOWN  = 7

// Ljudeffekter
.const SFX_SHOOT  = 0
.const SFX_JUMP   = 1
.const SFX_KILL   = 2
.const SFX_DEATH  = 3
.const SFX_PICKUP = 4
.const SFX_BLIP   = 5
.const SFX_LIFE   = 6

// Extraliv: första vid 1000 poäng, sedan 5000 och därefter var 5000:e.
// BCD, i tusental/hundratal (mittersta poängbyten).
.const EXTRA_FIRST  = $10         // 1000
.const EXTRA_SECOND = $50         // 5000
.const EXTRA_STEP   = $50         // +5000
.const MAX_LIVES    = 9           // HUD:en visar en siffra

// -------------------------------------------------------------------
// Nivå 3: banan ovanifrån (topdown.asm)
// -------------------------------------------------------------------
.const TD_TOP_LINE  = 67          // rasterlinjen där rad 2 börjar när tdFine = 0
                                  // (HUD:ens rad 1 slutar på linje 66, se tdRasterTop)
.const TD_D016      = $18         // 40 kolumner, multicolor, ingen sidscroll
.const TD_CR        = 8 + COL_BLACK   // färg-RAM: multicolor, svart
.const TD_SCROLL_Y  = 136         // högre upp än så scrollar banan i stället
.const TD_SHOTSTOP_FIRST = 196    // skott stannar mot sandsäckar, muren och porten
.const TD_SHOTSTOP_END   = 240    // (tecken 196-239; träd och taggtråd släpper förbi)
.const TD_MIN_X     = 24
.const TD_MAX_X     = 320
.const TD_MAX_Y     = 222
.const TD_LAND_Y    = 180         // där fallskärmen landar
.const TD_WAVE_ROWS = 96          // teckenrader per våg (768 pixlar)
.const TD_INTRO_MT  = 7           // blockrader öppen mark vid landningsplatsen
.const TDS_INTRO    = 0           // fallskärmshoppet
.const TDS_LAND     = 1           // landat, fallskärmen faller ihop
.const TDS_PLAY     = 2
.const TDS_GATE     = 3           // muren är framme: spräng porten
.const TDS_CLEAR    = 4           // porten sprängd

// -------------------------------------------------------------------
// Zero page
// -------------------------------------------------------------------
.const textPtr     = $02          // 2 byte
.const scrPtr      = $04          // 2 byte
.const scrPtrB     = $06          // 2 byte
.const colPtr2     = $08          // 2 byte
.const colPtr      = $0a          // 2 byte
.const tmp0        = $0c
.const tmp1        = $0d
.const tmp2        = $0e
.const tmp3        = $0f
.const frameFlag   = $10
.const irqStage    = $11
.const gameState   = $12
.const phase       = $13
.const fine        = $14
.const scrollSpeed = $15
.const ringBase    = $16
.const needCopy    = $17
.const dispBuf     = $18
.const nextD016    = $19
.const nextD018    = $1a
.const hudD016     = $1b
.const joy         = $1c
.const joyPrev     = $1d
.const joyNew      = $1e
.const rngLo       = $1f
.const rngHi       = $20
.const px          = $21
.const py          = $22
.const pyLo        = $23
.const vyLo        = $24
.const vyHi        = $25
.const onGround    = $26
.const pState      = $27
.const deathTimer  = $28
.const invuln      = $29
.const lives       = $2a
.const score       = $2b          // 3 byte BCD, mest signifikant först
.const level       = $2e          // nivå 1-99
.const wave        = $2f          // våg 0-3 i aktuell fas
.const pendingSwap = $30
.const pendingD018 = $31
.const pendingD016 = $32
.const newColIdx   = $33
.const genPtr      = $34
.const gCeil       = $35
.const gFloor      = $36
.const gSeg        = $37
.const gPit        = $38
.const gPitCool    = $39
.const spawnTimer  = $3a
.const waveCol     = $3b          // kolumner in i vågen
.const landDelay   = $3c
.const shipExists  = $3d
.const frameCount  = $3e
.const cxLo        = $3f
.const cxHi        = $40
.const floorTop    = $41
.const ceilBot     = $42
.const dcCeil      = $43
.const dcFloor     = $44
.const dcSeed      = $45
.const dcFtop      = $46
.const ovL         = $47          // 2 byte
.const ovR         = $49          // 2 byte
.const ovW         = $4b
.const ovLY        = $4c
.const ovRY        = $4d
.const ovWY        = $4e
.const goTimer     = $4f
.const hsPos       = $50
.const hsLast      = $51
.const nameCursor  = $52
.const nameBuf     = $53          // 3 byte (index i bokstavstabellen)
.const repeatTimer = $56
.const printColor  = $57
.const menuTimer   = $58
.const clearColor  = $59
.const tmp4        = $5a
.const tmp5        = $5b
.const fireCool    = $5c
.const sprEnable   = $5d
.const sprMsb      = $5e
.const rndCnt      = $5f
.const genFMin     = $60
.const genFMax     = $61
.const genCMin     = $62
.const genCMax     = $63
.const genGap      = $64          // max ceil+floor (=PLAY_ROWS - minsta öppning)
.const gCeilT      = $65          // flygfasen: mål för taket
.const gFloorT     = $66          // flygfasen: mål för golvet
.const facing      = $67          // 0 = höger, 1 = vänster
.const hudMsgTimer = $88
.const maxMon      = $89          // max antal monster samtidigt
.const memSrc      = $8a          // 2 byte
.const memDst      = $8c          // 2 byte
.const memLen      = $8e          // 2 byte
.const irqTopLine  = $90          // rasterlinje för det övre avbrottet
.const logoOn      = $91          // 1 = startskärmens logo-raster körs
.const wavePhase   = $92          // bokstävernas sinusvåg
.const flagXLo     = $93          // lodräta balkens x (vänsterkant), 16 bitar
.const flagXHi     = $94
.const flagDir     = $95          // 0 = åt höger, 1 = åt vänster
.const flagSquash  = $96          // > 0: ihoptryckt mot väggen
.const bouncePhase = $97          // bildruta i studsserien (bounceTop/bounceH)
.const scrollFine  = $98          // rulltextens finscroll 0-7
.const scrollPtr   = $99          // 2 byte: nästa tecken i rulltexten
.const scrollD016  = $9b          // $d016 för rulltextens rad
.const tdOn        = $9c          // 1 = nivå 3 (banan ovanifrån) körs
.const tdFine      = $9d          // vertikal finscroll 0-7
.const tdWrow      = $9e          // världsrad som visas på skärmrad 2
.const tdGenRow    = $9f          // nästa världsrad som ska genereras
.const tdNewRow    = $a0          // världsrad som ritas överst i dolda bufferten
.const tdHalf      = $a1          // 0 = nästa rad är blockens nedre halva
.const tdPath      = $a2          // den garanterade stigens mitt (blockkolumn)
.const tdState     = $a3          // TDS_xxx
.const tdTimer     = $a4
.const pendingD011 = $a5
.const nextD011    = $a6          // $d011 för spelplanen (skrivs av IRQ)
.const tdRows      = $a7          // rader in i vågen
.const sprMC       = $a8          // skuggregister för $d01c
.const sprXexp     = $a9          // $d01d
.const sprYexp     = $aa          // $d017
.const sprPrio     = $ab          // $d01b
.const debugLevel  = $ac          // test: starta på denna nivå (0 = nivå 1)
.const pxHi        = $ad          // nivå 3: spelarens x är 16 bitar
.const tdGren      = $ae          // antal granater
.const tdDens      = $af          // hur tätt hindren står (0-255)
.const tdIntroRows = $b0          // blockrader kvar av öppen mark
.const tdPtr       = $b1          // 2 byte
// multiplexern (mux.asm)
.const vsN         = $b3          // antal virtuella sprites denna bildruta
.const mpN         = $b4          // schemalagda (bortom de 8 första)
.const maN         = $b5          // ... aktiva i avbrotten
.const maI         = $b6
.const bufTop      = $b7          // 2 byte: världsrad på skärmrad 2 i buffert A/B
.const mxSaveX     = $b9
.const mxKey       = $ba
.const mxKeyY      = $bb
.const mxJ         = $bc
.const mxHw        = $bd
.const vsTX        = $be          // vsPush: x (lo)
.const vsTXH       = $bf          //         x (hi)
.const vsTY        = $c0
.const vsTP        = $c1
.const vsTC        = $c2
.const vsTM        = $c3
// nivå 3: granater, fiender, port (tdobjects.asm)
.const pgOn        = $c4          // spelarens granat i luften
.const pgXL        = $c5
.const pgXH        = $c6
.const pgY         = $c7
.const pgT         = $c8
.const egOn        = $c9          // fiendens granat i luften
.const egXL        = $ca
.const egXH        = $cb
.const egY         = $cc
.const egTXL       = $cd          // mål
.const egTXH       = $ce
.const egTY        = $cf
.const egT         = $d0
.const tdSpawnT    = $d1
.const tdGateRow   = $d2          // världsrad för murens nederkant
.const tdGateGen   = $d3          // 0 = ingen mur än, 1-5 = muren byggs, 6 = klar
.const tdGateHP    = $d4
.const tdCrateCool = $d5
.const tdWireCool  = $d6
.const tdCrateT    = $d7
.const maxE        = $d8
.const tdGateY     = $d9          // sprite-y för portens nederkant
.const throwCool   = $da
.const tdLastRow   = $db          // tdCharAt: världsrad och kolumn för senaste tecknet
.const tdLastCol   = $dc
.const tsRow       = $dd          // tdSetChar: världsrad och kolumn
.const tsCol       = $de
.const tbAX        = $df          // 2 byte: boxtest (tdBoxHit)
.const tbAY        = $e1
.const tbAW        = $e2
.const tbAH        = $e3
.const tbBX        = $e4          // 2 byte
.const tbBY        = $e6
.const tbBW        = $e7
.const tbBH        = $e8
.const tdTX        = $e9          // provposition för soldat (tdEnemyTry)
.const tdTXH       = $ea
.const tdTY        = $eb
.const tmp6        = $ec
.const tmp7        = $ed
.const keyPrev     = $ee          // F-tangenterna förra bildrutan (bit 3-6)
.const megaOn      = $ef          // F5: mega-missiler i flygfasen
.const mxUsed      = $f0          // multiplexern: antal hårdvarusprites i bruk
.const muxOn       = $f1          // 1 = multiplexern används (grottan och nivå 3)
.const turboMeter  = $f2          // turbomätaren i flygfasen (0-255)
.const turboLock   = $f3          // 1 = mätaren tömd: ingen turbo förrän den fyllts på

// Turbo i flygfasen: farten beror på var skeppet är (x). Turbo tömmer
// mätaren, vanlig fart fyller på den.
.const TURBO_X1     = 100         // x från vilken grottan går 3 px/bildruta
.const TURBO_X2     = 150         // x från vilken den går 4 px/bildruta
.const TURBO_UNLOCK = 64          // tom mätare: turbo igen först här
.const TURBO_CH0    = 73          // mätarens tecken (73-81: 0-8 pixlar fyllda)

// Mega-missilens träffyta relativt skottets x/y (skottets y är den stora
// missilens mitt; de små cirklar 7 pixlar upp och ned)
.const MEGA_L = 4
.const MEGA_R = 19
.const MEGA_H = 17               // höjd: från 8 över till 9 under
.const MEGA_B = 9
.const MEGA_SPR_Y = 10            // spritens y = skottets y - 10
.const LOGO_LINES  = $c180        // 27 byte: $d021 per rasterlinje, linje 58-84
.const LOGO_D016   = $c1a0        // 27 byte: $d016 per rasterlinje, linje 58-84
.const sprX        = $68          // 8 byte
.const sprY        = $70          // 8 byte
.const sprPtr      = $78          // 8 byte
.const sprCol      = $80          // 8 byte

// -------------------------------------------------------------------
// Tabeller i RAM (initieras av koden)
// -------------------------------------------------------------------
.const RING_CEIL   = $c000        // 64 kolumner: antal takrader
.const RING_FLOOR  = $c040        // 64 kolumner: antal golvrader (0 = grop)
.const RING_CEILY  = $c080        // takets underkant i sprite-y
.const RING_FLOORY = $c0c0        // golvets överkant i sprite-y ($ff = grop)

.const M_TYPE      = $c100
.const M_XLO       = $c108
.const M_XHI       = $c110
.const M_Y         = $c118
.const M_SPEED     = $c120
.const M_BASEY     = $c128
.const M_PHASE     = $c130
.const M_TIMER     = $c138

.const B_ON        = $c140
.const B_XLO       = $c142
.const B_XHI       = $c144
.const B_Y         = $c146
.const B_DX        = $c148
.const B_DY        = $c14a
.const B_MEGA      = $c14c        // 1 = mega-missil (F5, flygfasen, rakt fram)
.const M_VY        = $c160        // hoppande monster: hastighet (px*4)
.const NUM_CEB     = 3            // monsterskott i grottan (svävarna i flygfasen)
.const CEB_ON      = $c168
.const CEB_X       = $c16b
.const CEB_Y       = $c16e

.const TD_META     = $c1c0        // 20 byte: blockraden som genereras
.const MAP_RING    = $c200        // 64 rader x 40 tecken: banan (ringbuffert)

.const SFX_TIMER   = $c150        // ljudeffekten på kanal 3 (musiken har 1-2)
.const SFX_FREQ    = $c151
.const SFX_DELTA   = $c152
.const SFX_WAVE    = $c153
.const SFX_PRIO    = $c154
.const EXTRA_NEXT  = $c155        // 3 byte BCD: poäng för nästa extraliv

// Hinder i flygfasen (obstacles.asm)
.const obState     = $c171        // 0 inget, 1 tunneln planas ut, 2 hindret, 3 efter
.const obCount     = $c172        // kolumner i nuvarande läge
.const obCool      = $c173        // kolumner till nästa hinder
.const obType      = $c174        // 0 propeller, 1 balk
.const obNext      = $c175        // våg 6: växlar mellan propeller och balk
.const obMark      = $c176        // RING_PROP för kolumnen som genereras
.const obSaveX     = $c177
.const propOn      = $c178        // 1 = en propeller finns (ritas och krockar)
.const propRing    = $c179        // ringkolumnen där blocket börjar
.const propTop     = $c17a        // blockets översta rad i grottan (0 = rad 2)
.const propAngle   = $c17b        // 0-31: vinkel (halvt varv)
.const propTimer   = $c17c        // bildrutor till nästa vinkel
.const propStep    = $c17d        // vinklar per steg (1 eller 2)
.const propLeftX   = $c17e        // 2 byte: blockets vänsterkant i sprite-x
.const phL         = $c158        // 2 byte: box för propHit (sprite-x/y)
.const phR         = $c15a        // 2 byte
.const phT         = $c15c
.const phB         = $c15d
.const phSaveX     = $c15e
.const RING_PROP   = $cd90        // 64 kolumner: 0 eller propellerns blockkolumn+1
.const PROP_OCL    = $ce00        // 48 rader: förra bildens första byte (*8), $ff = tom
.const PROP_OCR    = $ce30        // 48 rader: förra bildens sista byte (*8)
.const PROP_MARK   = $ce60        // 36 tecken: 1 = finns i den nya listan (propBlit)
.const propPrev    = $ce90        // 2 byte: förra vinkelns teckenlista
.const PROP_LIST_LO = $e000       // 32 vinklar: teckenlistornas adresser (byggs av
.const PROP_LIST_HI = $e020       // propInit i RAM:et under KERNAL, som är avslagen)
.const PROP_LISTS  = $e040        // listorna, ca 3,5 kB

// -------------------------------------------------------------------
// Konstanter som hör till musiken och hindren men används i filer som
// importeras före dem. KickAssembler kräver att en .const är definierad
// innan den används, så de måste stå här.
// -------------------------------------------------------------------
.const PROP_CH0   = 128           // propellerns tecken (lånar logons tecken
                                  // 128-163, som byggs om när menyn visas)
.const PROP_COLS  = 6             // propellern är 6x6 tecken
.const OB_MAX_MON = 3             // högst så många monster i hinder-vågorna

.const MUSIC_SONG_GAME = 0        // låten under spelet
.const MUSIC_SONG_MENU = 1        // låten på menyn
// Värdena nedan skrivs av tools/sid2asm.py - ändra dem inte för hand.
.const MUSIC_LOAD = $ee00         // hit kopieras musiken vid start
.const MUSIC_SIZE = $0e24         // byte
.const MUSIC_INIT = $ee00         // A = låtnummer (0 = första)
.const MUSIC_PLAY = $ee03         // en gång per bildruta
.const MUSIC_SHADOW = $c1e0       // 21 byte: stämmornas register
.const MUSIC_VOICES = $c1f5       // 14 = stämma 1-2 till SID:en, 21 = alla tre
