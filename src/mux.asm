// ===================================================================
// Sprite-multiplexer för nivå 3
//
//  Spelet lägger upp till 16 "virtuella" sprites i VS_-tabellerna varje
//  bildruta (vsPush). tdMuxPrepare sorterar dem uppifrån och ned:
//    * de 8 översta skrivs till VIC i vblank (via skuggregistren, som
//      vanligt i applyFrame)
//    * resten återanvänder hårdvarusprite (k & 7) längre ned på skärmen:
//      ett raster-avbrott på linjen efter att den förra spriten i samma
//      hårdvarusprite har ritats klart skriver om x, y, pekare, färg,
//      multicolor- och x-bit. Spriten måste ligga minst 24 linjer under
//      den förra i samma hårdvarusprite, annars visas den inte denna
//      bildruta.
//  Schemat byggs i huvudloopen (mp_) och kopieras till de aktiva
//  tabellerna (ma_) i vblank, så avbrotten aldrig läser halvfärdiga data.
// ===================================================================

.const VS_MAX     = 16
.const VS_Y       = $cc00
.const VS_XL      = $cc10
.const VS_XH      = $cc20
.const VS_P       = $cc30
.const VS_C       = $cc40
.const VS_M       = $cc50         // 1 = multicolor
.const VS_ORD     = $cc60         // sorterad ordning (index)
.const MP_LINE    = $cc70         // schema (byggs i huvudloopen), 8 platser
.const MP_HW      = $cc78
.const MP_X       = $cc80
.const MP_XH      = $cc88
.const MP_Y       = $cc90
.const MP_P       = $cc98
.const MP_C       = $cca0
.const MP_M       = $cca8
.const MA_LINE    = $ccb0         // schema som avbrotten läser
.const MA_HW      = $ccb8
.const MA_X       = $ccc0
.const MA_XH      = $ccc8
.const MA_Y       = $ccd0
.const MA_P       = $ccd8
.const MA_C       = $cce0
.const MA_M       = $cce8
.const HW_FREE    = $ccf0         // per hårdvarusprite: y där den är ledig igen
.const MUX_MIN_LINE = TD_TOP_LINE+2
.const VS_SY      = $cd80         // y sorterad (följer VS_ORD)

// vsPush: lägg till en virtuell sprite.
// In: vsTX/vsTXH (x), vsTY (y), vsTP (pekare), vsTC (färg), vsTM (1 = multicolor)
// Bevarar X och Y.
vsPush:
    stx mxSaveX
    ldx vsN
    cpx #VS_MAX
    bcs !full+
    lda vsTY
    sta VS_Y,x
    sta VS_SY,x
    txa
    sta VS_ORD,x
    lda vsTX
    sta VS_XL,x
    lda vsTXH
    sta VS_XH,x
    lda vsTP
    sta VS_P,x
    lda vsTC
    sta VS_C,x
    lda vsTM
    sta VS_M,x
    inc vsN
!full:
    ldx mxSaveX
    rts

// -------------------------------------------------------------------
// tdMuxPrepare: sortera och bygg skuggregister + schema
// -------------------------------------------------------------------
muxPrepare:
tdMuxPrepare:
    ldx #1                  // insättningssortering på y (stabil), direkt
!outer:                     // på (VS_SY, VS_ORD) som vsPush fyllt i
    cpx vsN
    bcs !sorted+
    lda VS_SY,x
    cmp VS_SY-1,x           // redan i ordning? (vanligast)
    bcs !next+
    sta mxKeyY
    adc #1                  // (C=0) y+1: flytta de som är > y
    sta mxJ
    lda VS_ORD,x
    sta mxKey
    txa
    tay
!inner:
    lda VS_SY-1,y
    cmp mxJ
    bcc !place+
    sta VS_SY,y
    lda VS_ORD-1,y
    sta VS_ORD,y
    dey
    bne !inner-
!place:
    lda mxKeyY
    sta VS_SY,y
    lda mxKey
    sta VS_ORD,y
!next:
    inx
    bne !outer-
!sorted:

    // Fördela hårdvarusprites uppifrån och ned: varje virtuell sprite får
    // den lägsta oanvända hårdvaruspriten, och när alla åtta används den
    // lägsta som är ledig igen (HW_FREE <= y). Första gången
    // en hårdvarusprite används skrivs den via skuggregistren i vblank,
    // sedan av ett raster-avbrott på linjen efter att den förra spriten i
    // den har ritats klart. En sprite som läggs in före en annan med samma
    // y får alltså alltid lägre nummer, och ritas ovanpå (t.ex. skeppets
    // hires-detaljer ovanpå kroppen).
    lda #0
    sta sprEnable
    sta sprMsb
    sta sprMC
    sta mpN
    sta mxUsed              // (HW_FREE läses bara när alla 8 är satta)
    tax
!loop:
    cpx vsN
    bcc !+
    rts
!:  lda VS_SY,x
    sta mxKeyY
    ldy mxUsed              // först: lägsta oanvända (de tas i ordning)
    cpy #8
    bcs !all+
    inc mxUsed
    jmp !first+
!all:
    ldy #0                  // alla används: lägsta som är ledig igen
!find:
    lda HW_FREE,y
    cmp mxKeyY
    bcc !reuse+
    beq !reuse+
    iny
    cpy #8
    bne !find-
    jmp !next+              // ingen ledig: visas inte denna bildruta

!first:
    stx mxJ
    lda VS_ORD,x
    tax
    lda VS_XL,x
    sta sprX,y
    lda VS_Y,x
    sta sprY,y
    lda VS_P,x
    sta sprPtr,y
    lda VS_C,x
    sta sprCol,y
    lda bitTab,y
    ora sprEnable
    sta sprEnable
    lda VS_XH,x
    beq !+
    lda bitTab,y
    ora sprMsb
    sta sprMsb
!:  lda VS_M,x
    beq !mark+
    lda bitTab,y
    ora sprMC
    sta sprMC
    jmp !mark+

!reuse:
    sty mxHw
    stx mxJ
    sec                     // byt på linjen efter att förra spriten ritats klart
    sbc #2
    cmp #MUX_MIN_LINE
    bcs !+
    lda #MUX_MIN_LINE
!:  ldy mpN
    cpy #8
    bcs !full+
    sta MP_LINE,y
    lda mxHw
    sta MP_HW,y
    lda VS_ORD,x
    tax
    lda VS_XL,x
    sta MP_X,y
    lda VS_XH,x
    sta MP_XH,y
    lda VS_Y,x
    sta MP_Y,y
    lda VS_P,x
    sta MP_P,y
    lda VS_C,x
    sta MP_C,y
    lda VS_M,x
    sta MP_M,y
    inc mpN
    ldy mxHw
!mark:
    ldx mxJ
    lda mxKeyY              // ledig igen 24 linjer längre ned (men inte om
    cmp #212                // nästa sprite ändå skulle hamna under bilden)
    bcc !+
    lda #$ff
    bne !st+
!:  adc #24
!st:
    sta HW_FREE,y
!next:
    inx
    jmp !loop-
!full:
    ldx mxJ
    jmp !next-

// -------------------------------------------------------------------
// I vblank (applyFrame): schemat blir aktivt
// -------------------------------------------------------------------
tdMuxActivate:
    ldx mpN
    stx maN
    lda #0
    sta maI
    dex
    bmi !done+
!loop:
    lda MP_LINE,x
    sta MA_LINE,x
    lda MP_HW,x
    sta MA_HW,x
    lda MP_X,x
    sta MA_X,x
    lda MP_XH,x
    sta MA_XH,x
    lda MP_Y,x
    sta MA_Y,x
    lda MP_P,x
    sta MA_P,x
    lda MP_C,x
    sta MA_C,x
    lda MP_M,x
    sta MA_M,x
    dex
    bpl !loop-
!done:
    rts

// -------------------------------------------------------------------
// Raster-avbrotten. muxStart anropas från irqTop (linje 63/64),
// muxIrq när irqStage = 2. Båda avslutar med att sätta nästa avbrott.
// -------------------------------------------------------------------
muxStart:
    lda maN
    beq !bottom+
    lda #2
    sta irqStage
    jmp muxNext

muxIrq:
    ldx maI
    lda MA_HW,x
    tay
    lda MA_P,x
    sta SCREEN_A+$3f8,y
    sta SCREEN_B+$3f8,y
    lda MA_C,x
    sta $d027,y
    lda MA_XH,x             // x-bit 8
    beq !+
    lda bitTab,y
    ora $d010
    bne !set+
!:  lda bitTab,y
    eor #$ff
    and $d010
!set:
    sta $d010
    lda MA_M,x              // multicolor
    beq !+
    lda bitTab,y
    ora $d01c
    bne !set+
!:  lda bitTab,y
    eor #$ff
    and $d01c
!set:
    sta $d01c
    tya
    asl
    tay
    lda MA_X,x
    sta $d000,y
    lda MA_Y,x
    sta $d001,y
    inc maI

muxNext:
    ldx maI
    cpx maN
    bcs !bottom+
    lda MA_LINE,x           // har linjen redan kommit? då direkt
    sec
    sbc #2
    cmp $d012
    bcc muxIrq
    beq muxIrq
    lda MA_LINE,x
    sta $d012
    rts
!bottom:
    lda #IRQ_LINE_BOTTOM
    sta $d012
    lda #0
    sta irqStage
    rts
