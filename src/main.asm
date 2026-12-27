// ===================================================================
//  MIGHTY FLIGHTY
//  Ett grottspel för Commodore 64 skrivet i KickAssembler.
//
//  Bygg:  ./build.sh   (eller: java -jar KickAss.jar src/main.asm)
//  Kör:   x64sc -autostart build/flighty64.prg
// ===================================================================

#import "gfx_const.asm"
#import "const.asm"

BasicUpstart2(start)

// -------------------------------------------------------------------
// Programstart
// -------------------------------------------------------------------
start:
    sei
    cld
    ldx #$ff
    txs
    lda #$35                // RAM överallt utom I/O
    sta $01
    jsr copyMusic           // först: musiken kan ligga där grafiken ska in

    lda #$7f                // stäng av CIA-avbrott
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d

    lda #<nmi               // RESTORE ska inte göra något
    sta $fffa
    lda #>nmi
    sta $fffb
    lda #<irq
    sta $fffe
    lda #>irq
    sta $ffff

    lda #$0b                // skärmen av under init
    sta $d011
    lda $dd00               // VIC-bank 2 ($8000-$bfff)
    and #$fc
    ora #$01
    sta $dd00
    lda #0                  // VIC visar denna byte mellan rader (tomgång)
    sta IDLE_BYTE

    jsr copyCharRom
    jsr propInit            // propellerns teckenlistor (lånar logons tecken)
    jsr buildLogoChars
    jsr copyGfx
    jsr buildTurboChars
    jsr initSid
    jsr initVic
    lda #MUSIC_SONG_MENU    // musiken (spelas från raster-avbrottet)
    ldx #21                 // (avbrotten är inte igång än)
    jsr musicSet

    lda #$00                // båda joystickportarna som ingångar
    sta $dc02
    sta $dc03

    lda #$a5                // startvärde för slumptalen
    sta rngLo
    lda #$3c
    sta rngHi
    lda #$ff
    sta hsLast
    lda #0
    sta frameFlag
    sta joy
    sta irqStage
    sta logoOn
    lda #IRQ_LINE_TOP
    sta irqTopLine

    lda #D016_MENU
    sta hudD016
    sta nextD016
    lda #D018_A
    sta nextD018
    sta $d018

    lda #IRQ_LINE_BOTTOM    // raster-IRQ
    sta $d012
    lda #$1b                // skärm på, 25 rader, bit 8 av raster = 0
    sta $d011
    lda #$01
    sta $d01a
    lda #$ff
    sta $d019
    cli

// -------------------------------------------------------------------
// Huvudmeny
// -------------------------------------------------------------------
mainMenu:
    jsr showMenu
menuLoop:
    jsr waitFrame
    jsr soundUpdate
    jsr readJoy
    jsr rnd              // slumptalen beror på hur länge man väntar
    jsr menuAnimate
    lda joyNew
    and #JOY_FIRE
    beq menuLoop

    jsr startGame

// -------------------------------------------------------------------
// Spelets huvudloop - en varv per bildruta (50 Hz)
// -------------------------------------------------------------------
gameLoop:
    jsr waitFrame
    jsr applyFrame          // sprites + scrollregister (i vblank)
    jsr propUpdate          // propellern ritas om innan strålen når den
    jsr cheatKeys           // F1/F3/F5/F7 (se nedan)
    lda tdOn                // nivå 3 har en egen loop (topdown.asm)
    beq !+
    jmp tdFrame
!:  jsr copyStep            // förbered den dolda skärmbufferten
    jsr soundUpdate
    jsr readJoy
    lda gameState
    cmp #ST_GAMEOVER
    beq gameOverTick

    jsr turboUpdate         // flygfasen: farten efter skeppets x
    jsr worldStep           // scrolla världen
    jsr playerUpdate
    jsr bulletsUpdate
    jsr monstersUpdate
    jsr spawnUpdate
    jsr collisions
    jsr buildSprites
    jsr hudUpdate
    jmp gameLoop

gameOverTick:
    lda goTimer
    cmp #120                // efter en stund kan man trycka fire
    bcs !wait+
    lda joyNew
    and #JOY_FIRE
    bne !done+
!wait:
    dec goTimer
    bne gameLoop
!done:
    jsr hsCheck
    lda hsPos
    bmi !menu+
    jsr enterName
!menu:
    jmp mainMenu

// -------------------------------------------------------------------
// Vänta på nästa bildruta (sätts av raster-IRQ längst ned)
// -------------------------------------------------------------------
waitFrame:
waitLoop:
    lda frameFlag
    beq waitLoop
    lda #0
    sta frameFlag
    inc frameCount
    rts

// -------------------------------------------------------------------
// Läs joystick i port 2. joy = nedtryckta, joyNew = nya denna frame
// -------------------------------------------------------------------
readJoy:
    lda joy
    sta joyPrev
    lda $dc00
    eor #$ff
    and #$1f
    sta joy
    eor joyPrev
    and joy
    sta joyNew
    rts

// -------------------------------------------------------------------
// Tangenterna F1-F7 under spelet (för att prova och testa):
//   F1 nästa våg, F3 nästa nivå, F5 mega-missiler av/på (flygfasen),
//   F7 fler granater (nivå 3)
// F-tangenterna ligger i tangentbordsmatrisens rad 0 ($dc00 = $fe):
// F7 = bit 3, F1 = bit 4, F3 = bit 5, F5 = bit 6 i $dc01.
// -------------------------------------------------------------------
.const KEY_F7 = $08
.const KEY_F1 = $10
.const KEY_F3 = $20
.const KEY_F5 = $40

cheatKeys:
    lda gameState
    cmp #ST_PLAY
    bne !rts+
    lda #$ff                // port A utgång: välj rad 0
    sta $dc02
    lda #$fe
    sta $dc00
    lda $dc01
    eor #$ff
    and #KEY_F1+KEY_F3+KEY_F5+KEY_F7
    tax
    lda #$ff                // tillbaka: port A ingång (joystick 2)
    sta $dc00
    lda #0
    sta $dc02
    txa
    tay
    eor keyPrev             // bara nya tryck
    sty keyPrev
    and keyPrev
    beq !rts+
    tax
    and #KEY_F3
    beq !+
    pla                     // F3: nästa nivå (lämnar den här bildrutan)
    pla
    jmp cheatNextLevel
!:  txa
    and #KEY_F1
    beq !+
    jsr cheatNextWave
!:  txa
    and #KEY_F5
    beq !+
    lda megaOn
    eor #1
    sta megaOn
    stx tmp4
    lda #SFX_BLIP
    jsr playSfx
    lda #<msgMegaOff
    ldx #>msgMegaOff
    ldy megaOn
    beq !off+
    lda #<msgMegaOn
    ldx #>msgMegaOn
!off:
    jsr showMsg
    ldx tmp4
!:  txa
    and #KEY_F7
    beq !rts+
    lda tdOn
    beq !rts+
    lda tdGren              // som en låda: +4, högst 9
    clc
    adc #4
    cmp #10
    bcc !+
    lda #9
!:  sta tdGren
    lda #SFX_PICKUP
    jmp playSfx
!rts:
    rts

// F1: avsluta vågen nu
cheatNextWave:
    lda tdOn
    beq !cave+
    lda tdState
    cmp #TDS_PLAY
    bne !rts+
    lda #TD_WAVE_ROWS-1     // nästa rad som passeras byter våg
    sta tdRows
    jmp tdRowPassed
!cave:
    lda phase
    cmp #PH_RUN
    beq !+
    cmp #PH_FLY
    bne !rts+
!:  jmp caveWaveEnd
!rts:
    rts

// F3: nästa nivå direkt (utan extraliv)
cheatNextLevel:
    lda level
    cmp #99
    bcs !+
    inc level
!:  jsr startLevel
    jmp gameLoop


// -------------------------------------------------------------------
// 8-bitars slumptal (16-bitars xorshift). Bevarar X och Y.
// -------------------------------------------------------------------
rnd:                        // xorshift16 (7, 9, 8), ca 35 cykler
    lda rngHi
    lsr
    lda rngLo
    ror
    eor rngHi
    sta rngHi
    ror
    eor rngLo
    sta rngLo
    eor rngHi
    sta rngHi
    rts

// -------------------------------------------------------------------
// Kopiera tecken 0-63 (versaler, siffror, tecken) från tecken-ROM
// -------------------------------------------------------------------
copyCharRom:
    lda #$33                // tecken-ROM synligt på $d000
    sta $01
    ldx #0
!loop:
    lda $d000,x
    sta CHARSET,x
    lda $d100,x
    sta CHARSET+$100,x
    inx
    bne !loop-
    lda #$35
    sta $01
    rts

// -------------------------------------------------------------------
// Kopiera egna tecken och sprites till VIC-bank 2
// -------------------------------------------------------------------
copyGfx:
    lda #<gfxChars
    sta memSrc
    lda #>gfxChars
    sta memSrc+1
    lda #<(CHARSET + 64*8)
    sta memDst
    lda #>(CHARSET + 64*8)
    sta memDst+1
    lda #<GFX_CHARS_LEN
    sta memLen
    lda #>GFX_CHARS_LEN
    sta memLen+1
    jsr memCopy
    lda #<gfxTdChars1       // nivå 3: banans tecken
    sta memSrc
    lda #>gfxTdChars1
    sta memSrc+1
    lda #<(CHARSET + TD_CHARS1_FIRST*8)
    sta memDst
    lda #>(CHARSET + TD_CHARS1_FIRST*8)
    sta memDst+1
    lda #<TD_CHARS1_LEN
    sta memLen
    lda #>TD_CHARS1_LEN
    sta memLen+1
    jsr memCopy
    lda #<gfxTdChars2
    sta memSrc
    lda #>gfxTdChars2
    sta memSrc+1
    lda #<(CHARSET + TD_CHARS2_FIRST*8)
    sta memDst
    lda #>(CHARSET + TD_CHARS2_FIRST*8)
    sta memDst+1
    lda #<TD_CHARS2_LEN
    sta memLen
    lda #>TD_CHARS2_LEN
    sta memLen+1
    jsr memCopy
    lda #<gfxSprites
    sta memSrc
    lda #>gfxSprites
    sta memSrc+1
    lda #<SPRITES
    sta memDst
    lda #>SPRITES
    sta memDst+1
    lda #<GFX_SPRITES_LEN
    sta memLen
    lda #>GFX_SPRITES_LEN
    sta memLen+1
    // fall igenom

// memCopy: kopiera memLen byte från (memSrc) till (memDst)
memCopy:
    ldy #0
!loop:
    lda memLen
    ora memLen+1
    beq !done+
    lda (memSrc),y
    sta (memDst),y
    inc memSrc
    bne !+
    inc memSrc+1
!:  inc memDst
    bne !+
    inc memDst+1
!:  lda memLen
    bne !+
    dec memLen+1
!:  dec memLen
    jmp !loop-
!done:
    rts

// -------------------------------------------------------------------
// Grundinställningar för VIC
// -------------------------------------------------------------------
initVic:
    lda #COL_BLACK
    sta $d020
    sta $d021
    jsr setRunColors
    lda #$ff                // alla sprites multicolor
    sta $d01c
    lda #0
    sta $d015
    sta $d017
    sta $d01d
    sta $d01b               // sprites framför grafiken
    // (faller igenom)

// Spritarnas delade färger: vit och ljusröd (nivå 3 använder svart i
// stället för vit, se tdStart)
setSprShared:
    lda #COL_WHITE
    sta $d025
    lda #COL_LIGHT_RED
    sta $d026
    rts

setRunColors:
    lda #COL_BROWN
    sta $d022
    lda #COL_DARK_GREY
    sta $d023
    rts

setFlyColors:
    lda #COL_BLUE
    sta $d022
    lda #COL_DARK_GREY
    sta $d023
    rts

// -------------------------------------------------------------------
// Starta en ny omgång
// -------------------------------------------------------------------
startGame:
    jsr logoStop
    jsr musicGame           // spellåten, kanal 3 till effekterna
    lda #0
    sta score
    sta score+1
    sta score+2
    lda #ST_PLAY
    sta gameState
    lda #3
    sta lives
    lda #0                  // första extralivet
    sta megaOn
    sta EXTRA_NEXT
    sta EXTRA_NEXT+2
    lda #EXTRA_FIRST
    sta EXTRA_NEXT+1
    lda debugLevel          // (testerna kan starta på en senare nivå)
    bne !+
    lda #1
!:  sta level
    // fall igenom

// Starta nivån i 'level': var tredje nivå är banan ovanifrån
startLevel:
    lda level
    jsr isTdLevel
    bne beginCave
    jmp tdStart

// isTdLevel: A = nivå. Z=1 om nivån är en nivå ovanifrån (3, 6, 9 ...)
isTdLevel:
    sec
!loop:
    sbc #3
    beq !done+
    bcs !loop-
!done:
    rts

// Grottnivå: springfas + flygfas
beginCave:
    jsr setSprShared
    lda #0
    sta tdOn
    sta vsN
    sta mpN
    sta maN
    lda #1                  // sprites via multiplexern
    sta muxOn
    lda #0
    sta $d015
    sta sprEnable
    sta sprXexp
    sta sprYexp
    sta sprPrio
    sta pxHi
    sta wave
    sta waveCol
    sta facing
    sta ringBase
    sta dispBuf
    sta needCopy
    sta pendingSwap
    sta genPtr
    sta pState
    sta vyLo
    sta vyHi
    sta pyLo
    sta landDelay
    sta shipExists
    sta fireCool
    sta B_ON
    sta B_ON+1
    sta CEB_ON
    sta CEB_ON+1
    sta CEB_ON+2
    ldx #NUM_MON-1
!loop:
    sta M_TYPE,x
    dex
    bpl !loop-
    jsr obReset             // inga propellrar eller balkar

    lda #$ff
    sta sprMC
    lda #IRQ_LINE_TOP
    sta irqTopLine
    lda #PH_RUN
    sta phase
    lda #2
    sta scrollSpeed
    lda #$ff                // full turbomätare
    sta turboMeter
    lda #0
    sta turboLock
    lda #7
    sta fine
    lda #120
    sta spawnTimer
    lda #90
    sta invuln

    jsr setRunColors
    lda #CAVE_CR_RUN
    jsr clearGameScreens
    jsr initGenerator

    // generera 41 kolumner och rita de 40 första på skärm A
    ldx #41
!gen:
    jsr genColumn
    dex
    bne !gen-
    ldx #0
!draw:
    txa
    clc
    adc #<(SCREEN_A + PLAY_TOP*40)
    sta colPtr
    lda #>(SCREEN_A + PLAY_TOP*40)
    adc #0
    sta colPtr+1
    txa
    tay
    stx tmp3
    jsr drawRingColumn
    ldx tmp3
    inx
    cpx #40
    bne !draw-

    // skärm B = skärm A förskjuten ett tecken + kolumn 40
    lda #40
    sta newColIdx
    lda #2
    sta needCopy
    jsr copyFinish

    jsr setMaxMon
    jsr showWaveMsg

    lda #60
    sta px
    jsr probeColumns
    lda floorTop
    sec
    sbc #P_H
    sta py
    lda #1
    sta onGround

    lda #D016_HUD
    sta hudD016
    lda fine
    ora #D016_GAME
    sta pendingD016
    lda #D018_A
    sta pendingD018
    jsr buildSprites
    rts

#import "irq.asm"
#import "screen.asm"
#import "cave.asm"
#import "player.asm"
#import "enemies.asm"
#import "sound.asm"
#import "menu.asm"
#import "logo.asm"
#import "highscore.asm"
#import "topdown.asm"
#import "tdobjects.asm"
#import "mux.asm"
#import "propeller_data.asm"
#import "obstacles.asm"

// Grafikdata (genererad av tools/make_gfx.py)
#import "gfx_data.asm"

// -------------------------------------------------------------------
// copyMusic: musiken till MUSIC_LOAD (RAM under KERNAL, som är avslagen)
// -------------------------------------------------------------------
copyMusic:
    lda #<musicData
    sta memSrc
    lda #>musicData
    sta memSrc+1
    lda #<MUSIC_LOAD
    sta memDst
    lda #>MUSIC_LOAD
    sta memDst+1
    lda #<MUSIC_SIZE
    sta memLen
    lda #>MUSIC_SIZE
    sta memLen+1
    jmp memCopy

// Musiken (GoatTracker-export, flyttad till MUSIC_LOAD under KERNAL av
// tools/sid2asm.py --reloc). Den ligger sist i programmet och kopieras dit
// först av allt vid start, så den får sträcka sig in i grafikens område
// ($8000-): allt före musicData måste ligga under $8000.
#import "music_data.asm"
