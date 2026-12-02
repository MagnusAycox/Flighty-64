// ===================================================================
// Hinder i flygfasen: roterande propellrar (våg 5 och 6) och balkar
// som glider upp och ned (våg 6). Inget av dem går att skjuta sönder:
// skotten stannar mot dem och skeppet sprängs om det nuddar dem.
//
//  * Generatorn (obColumn, anropas för varje ny kolumn) planar först ut
//    tunneln till hindrets form, lägger sedan hindret och låter tunneln
//    vara plan några kolumner efter.
//  * Propellern är ett block av 6x6 multicolor-tecken (PROP_CH0..+35).
//    Kolumnerna i ringbufferten som har propellern har RING_PROP = 1-6
//    (blockkolumn+1), och drawRingColumn ritar in blockets tecken. Blocket
//    följer alltså med grovscrollen som vanlig grotta, och propellern
//    roterar genom att tecknens bilder ritas om (propRender). Bladet är
//    en enda horisontell bit per pixelrad (propeller_data.asm); bara de
//    byte som ändras skrivs, direkt efter vblank, innan strålen når
//    spelplanen.
//  * Balken är ett monster (T_BAR, två sprites bredvid varandra) som
//    följer grottan och glider mellan tak och golv.
// ===================================================================

.const PROP_CH0   = 128         // propellerns tecken (lånar logons tecken
                                // 128-163, som byggs om när menyn visas)
.const PROP_COLS  = 6
.const PROP_GAP   = 8           // tunnelns öppning vid propellern (rader)
.const BAR_GAP    = 11          // tunnelns öppning vid en balk (rader)
.const BAR_H      = 6           // balkens höjd (pixlar)
.const OB_LEAD    = 3           // platta kolumner före hindret
.const OB_TRAIL   = 4           // och efter
.const OB_COOL    = 36          // kolumner mellan hindren (+ slump 0-15), så
                                // att två propellrar aldrig syns samtidigt
.const OB_MAX_MON = 3           // högst så många monster i hinder-vågorna
.const PROP_RATE  = 4           // bildrutor mellan vinklarna: grovscrollen har
                                // en cykel på 4 bildrutor (2 px/bildruta). Den
                                // kopierar skärmen i två av dem och tar en ny
                                // kolumn i en tredje, så propellern ritas om i
                                // den fjärde

// -------------------------------------------------------------------
// obReset: inga hinder (ny nivå, nytt skepp). Tömmer propellerns tecken.
// -------------------------------------------------------------------
obReset:
    lda #0
    sta obState
    sta obCount
    sta obNext
    sta propOn
    sta propAngle
    lda #8
    sta obCool
    ldx #PROP_COLS*PROP_COLS*8/2   // 2 x 144 byte
    lda #0
!loop:
    sta CHARSET + PROP_CH0*8-1,x
    sta CHARSET + PROP_CH0*8-1 + PROP_COLS*PROP_COLS*8/2,x
    dex
    bne !loop-
    ldx #PROP_SIZE-1
    lda #$ff
!loop:
    sta PROP_OCL,x
    dex
    bpl !loop-
    ldx #PROP_COLS*PROP_COLS-1
    lda #0
!loop:
    sta PROP_MARK,x
    dex
    bpl !loop-
    lda #<propEmpty         // inga tecken att sudda vid första steget
    sta propPrev
    lda #>propEmpty
    sta propPrev+1
    rts

propEmpty: .byte $ff

// -------------------------------------------------------------------
// propInit (en gång vid start, före buildLogoChars): rita alla 32
// vinklar med propRender och spara de tecken som inte är tomma som
// listor i RAM:et under KERNAL ($e000-, KERNAL är avslagen):
//   [tecken 0-35, 8 byte] ... $ff
// -------------------------------------------------------------------
propInit:
    lda #<PROP_LISTS
    sta memDst
    lda #>PROP_LISTS
    sta memDst+1
    lda #0
    sta propAngle
!angle:
    lda propAngle           // tomma tecken (obReset nollar vinkeln)
    pha
    jsr obReset
    pla
    sta propAngle
    jsr propRender
    ldx propAngle
    lda memDst
    sta PROP_LIST_LO,x
    lda memDst+1
    sta PROP_LIST_HI,x
    ldx #0                  // tecken k
!char:
    lda propChLo,x
    sta colPtr
    lda propChHi,x
    sta colPtr+1
    ldy #8                  // något av byte 1-8 (pekaren är adress-1)?
    lda #0
!or:
    ora (colPtr),y
    dey
    bne !or-
    tay
    beq !next+
    ldy #0
    txa
    sta (memDst),y
    ldy #8
!cp:
    lda (colPtr),y
    sta (memDst),y
    dey
    bne !cp-
    lda memDst
    clc
    adc #9
    sta memDst
    bcc !next+
    inc memDst+1
!next:
    inx
    cpx #PROP_COLS*PROP_COLS
    bne !char-
    ldy #0
    lda #$ff
    sta (memDst),y
    inc memDst
    bne !+
    inc memDst+1
!:  inc propAngle
    lda propAngle
    cmp #PROP_FRAMES
    bne !angle-
    jmp obReset

// -------------------------------------------------------------------
// propBlit: visa vinkel propAngle. Tecknen i den nya listan kopieras in;
// tecken som bara fanns i förra listan suddas (ca 2400 cykler).
// -------------------------------------------------------------------
propBlit:
    ldx propAngle
    lda PROP_LIST_LO,x
    sta tdPtr
    lda PROP_LIST_HI,x
    sta tdPtr+1
    ldy #0                  // markera den nya listans tecken
!mark:
    lda (tdPtr),y
    bmi !clear+
    tax
    lda #1
    sta PROP_MARK,x
    tya
    clc
    adc #9
    tay
    bcc !mark-
    inc tdPtr+1             // (listan är längre än 255 byte)
    bne !mark-
!clear:
    ldx propAngle           // pekaren tillbaka till listans början
    lda PROP_LIST_HI,x
    sta tdPtr+1
    lda propPrev            // sudda förra listans tecken som inte är markerade
    sta memSrc
    lda propPrev+1
    sta memSrc+1
!prev:
    ldy #0
    lda (memSrc),y
    bmi !copy+
    tax
    lda PROP_MARK,x
    bne !keep+
    lda propChLo,x
    sta colPtr
    lda propChHi,x
    sta colPtr+1
    lda #0
.for (var i=1; i<9; i++) {
    ldy #i
    sta (colPtr),y
}
!keep:
    lda memSrc
    clc
    adc #9
    sta memSrc
    bcc !prev-
    inc memSrc+1
    bne !prev-
!copy:
    lda tdPtr               // den nya listan blir "förra"
    sta propPrev
    lda tdPtr+1
    sta propPrev+1
!char:
    ldy #0
    lda (tdPtr),y
    bmi !done+
    tax
    lda #0
    sta PROP_MARK,x
    lda propChLo,x
    sta colPtr
    lda propChHi,x
    sta colPtr+1
.for (var i=1; i<9; i++) {
    ldy #i
    lda (tdPtr),y
    sta (colPtr),y
}
    lda tdPtr
    clc
    adc #9
    sta tdPtr
    bcc !char-
    inc tdPtr+1
    bne !char-
!done:
    rts

// Tecken k i blocket: adress-1 (så att byte 1-8 i listan och (colPtr),y
// med y = 1-8 hamnar rätt)
propChLo:
.for (var k=0; k<PROP_COLS*PROP_COLS; k++) {
    .byte <(CHARSET + (PROP_CH0+k)*8 - 1)
}
propChHi:
.for (var k=0; k<PROP_COLS*PROP_COLS; k++) {
    .byte >(CHARSET + (PROP_CH0+k)*8 - 1)
}

// -------------------------------------------------------------------
// obBegin: anropas av segFly när ett nytt tunnelsegment ska väljas.
// C=1 om ett hinder börjar (tunnelns mål är då satta).
// -------------------------------------------------------------------
obBegin:
    lda wave
    cmp #OB_WAVE
    bcc !no+
    lda obState
    ora obCool
    bne !no+
    lda wave                // våg 5: propellrar, våg 6: varannan balk
    cmp #OB_WAVE
    bne !+
    lda #0
    beq !set+
!:  lda obNext
    eor #1
    sta obNext
!set:
    sta obType
    bne !bar+
    jsr rnd                 // propeller: öppning PROP_GAP rader
    and #7
    clc
    adc #4
    sta gCeilT              // tak 4-11 rader
    lda #PLAY_ROWS-PROP_GAP
    sec
    sbc gCeilT
    sta gFloorT
    jmp !go+
!bar:
    jsr rnd                 // balk: öppning BAR_GAP rader
    and #7
    clc
    adc #3
    sta gCeilT              // tak 3-10 rader
    lda #PLAY_ROWS-BAR_GAP
    sec
    sbc gCeilT
    sta gFloorT
!go:
    lda #1
    sta obState
    lda #0
    sta obCount
    lda #255                // inga nya segment medan hindret pågår
    sta gSeg
    sec
    rts
!no:
    clc
    rts

// -------------------------------------------------------------------
// obColumn: anropas för varje ny kolumn (genColumn, före lagringen).
// Sätter obMark = RING_PROP för kolumnen. Bevarar X.
// -------------------------------------------------------------------
obColumn:
    lda obState
    bne !active+
    lda obCool
    beq !+
    dec obCool
!:  rts
!active:
    cmp #1
    bne !s2+
    lda gCeil               // 1: tunneln glider mot hindrets form
    cmp gCeilT
    bne !rts+
    lda gFloor
    cmp gFloorT
    bne !rts+
    inc obCount
    lda obCount
    cmp #OB_LEAD
    bcc !rts+
    lda #2
    sta obState
    lda #0
    sta obCount
!rts:
    rts
!s2:
    cmp #2
    bne !s3+
    lda obCount             // 2: själva hindret
    bne !+
    jsr obPlace
!:  lda obType
    bne !+
    lda obCount             // propellerns blockkolumn i ringen
    clc
    adc #1
    sta obMark
!:  inc obCount
    lda obCount
    cmp #PROP_COLS
    bcc !rts-
    lda #3
    sta obState
    lda #0
    sta obCount
    rts
!s3:
    inc obCount             // 3: plant en bit efter hindret
    lda obCount
    cmp #OB_TRAIL
    bcc !rts-
    lda #0
    sta obState
    lda #1                  // nytt slumpat segment i nästa kolumn
    sta gSeg
    jsr rnd
    and #15
    clc
    adc #OB_COOL
    sta obCool
    rts

// Första kolumnen i hindret (genPtr): propellern eller balken
obPlace:
    lda obType
    bne !bar+
    lda genPtr
    and #63
    sta propRing
    lda gCeil
    clc
    adc #(PROP_GAP-PROP_COLS)/2
    sta propTop
    lda wave                // våg 5: ett steg (5,6 grader) per gång, våg 6: två
    cmp #OB_WAVE
    bne !+
    lda #1
    bne !set+
!:  lda #2
!set:
    sta propStep
    lda #PROP_RATE
    sta propTimer
    lda #1
    sta propOn
    rts
!bar:
    jmp barSpawn

// -------------------------------------------------------------------
// propPos: blockets vänsterkant i sprite-x -> propLeftX. C=1 om blocket
// inte syns (har scrollat ut åt vänster). Bevarar X och Y.
// -------------------------------------------------------------------
propPos:
    lda propRing            // skärmkolumn = (propRing - ringBase) & 63
    sec
    sbc ringBase
    and #63
    cmp #41
    bcc !vis+
    cmp #64-PROP_COLS       // 58-63 = -6..-1: delvis utanför vänsterkanten
    bcs !vis+
    sec
    rts
!vis:
    sta tmp0
    lda #0
    sta propLeftX+1
    lda tmp0
    asl
    asl
    asl
    rol propLeftX+1
    clc
    adc #24
    bcc !+
    inc propLeftX+1
!:  clc
    adc fine
    bcc !+
    inc propLeftX+1
!:  sta propLeftX
    lda tmp0                // kolumn 58-63 = -6..-1: -512
    cmp #64-PROP_COLS
    bcc !+
    lda propLeftX+1
    sec
    sbc #2
    sta propLeftX+1
!:  clc
    rts

// -------------------------------------------------------------------
// propUpdate: varje bildruta direkt efter applyFrame (i vblank)
// -------------------------------------------------------------------
propUpdate:
    lda propOn
    bne !+
    rts
!:  jsr propPos
    bcc !+
    lda #0                  // propellern har scrollat ut
    sta propOn
    rts
!:  lda propTimer         // var 4:e bildruta, i den lättaste bildrutan i
    beq !+                  // grovscrollens cykel: den kopierar inte skärmen
    dec propTimer           // och går inte vidare till en ny kolumn (fine
    bne !rts+               // 3 -> 1, se PROP_RATE)
!:  lda needCopy
    bne !rts+
    lda fine
    cmp scrollSpeed
    bcc !rts+               // worldStep tar en ny kolumn i den här bildrutan
    lda #PROP_RATE
    sta propTimer
    lda propAngle
    clc
    adc propStep
    and #PROP_FRAMES-1
    sta propAngle
    jmp propBlit
!rts:
    rts

// propRender: rita propellern i vinkel propAngle ur spannen. För varje
// pixelrad suddas förra bildens byte och den nya biten ritas:
//   första byten LM[x0&3], sista RM[x1&3], däremellan $ff (färg %11)
// Det tar för lång tid för att göras under spelet (ca 7000 cykler), så det
// görs bara vid start, när propInit bygger teckenlistorna.
propRender:
    ldx propAngle
    lda propX0Lo,x
    sta tdPtr
    lda propX0Hi,x
    sta tdPtr+1
    ldx #0
!row:
    lda propRowLo,x
    sta colPtr
    lda propRowHi,x
    sta colPtr+1
    ldy PROP_OCL,x          // sudda förra biten
    bmi !new+
    lda #0
!erase:
    sta (colPtr),y
    tya
    cmp PROP_OCR,x
    beq !new+
    clc
    adc #8
    tay
    lda #0
    beq !erase-
!new:
    txa
    tay
    lda (tdPtr),y           // x0
    cmp #$ff
    bne !+
    sta PROP_OCL,x          // tom rad
    jmp !next+
!:  sta tmp0
    tya
    clc
    adc #PROP_SIZE
    tay
    lda (tdPtr),y           // x1
    sta tmp1
    and #3
    tay
    lda propRM,y
    sta tmp3
    lda tmp1
    and #$fc                // sista byten * 8
    asl
    sta PROP_OCR,x
    lda tmp0
    and #3
    tay
    lda propLM,y
    sta tmp2
    lda tmp0
    and #$fc                // första byten * 8
    asl
    sta PROP_OCL,x
    tay
    cmp PROP_OCR,x
    bne !wide+
    lda tmp2                // en enda byte
    and tmp3
    sta (colPtr),y
    jmp !next+
!wide:
    lda tmp2
    sta (colPtr),y
!mid:
    tya
    clc
    adc #8
    tay
    cmp PROP_OCR,x
    beq !last+
    lda #$ff
    sta (colPtr),y
    bne !mid-
!last:
    lda tmp3
    sta (colPtr),y
!next:
    inx
    cpx #PROP_SIZE
    beq !+
    jmp !row-
!:  rts

// Multicolor-pixlar k-3 resp. 0-k i en byte (färg %11)
propLM: .byte $ff, $3f, $0f, $03
propRM: .byte $c0, $f0, $fc, $ff

// Adress till pixelrad r i blocket (kolumn 0): tecken PROP_CH0 + (r/8)*6
propRowLo:
.for (var r=0; r<PROP_SIZE; r++) {
    .byte <(CHARSET + PROP_CH0*8 + (r>>3)*PROP_COLS*8 + (r&7))
}
propRowHi:
.for (var r=0; r<PROP_SIZE; r++) {
    .byte >(CHARSET + PROP_CH0*8 + (r>>3)*PROP_COLS*8 + (r&7))
}

// -------------------------------------------------------------------
// propHit: krockar boxen phL..phR (16 bitar), phT..phB (sprite-x/y) med
// propellerns blad (som det ser ut nu)? C=1 om den gör det. Bevarar X.
// -------------------------------------------------------------------
propHit:
    lda propOn
    bne !+
    clc
    rts
!out:
    ldx phSaveX
    clc
    rts
!:  stx phSaveX
    jsr propPos
    bcs !out-
    lda phR                 // högerkant relativt blocket
    sec
    sbc propLeftX
    sta tmp0
    lda phR+1
    sbc propLeftX+1
    bmi !out-                // helt till vänster om blocket
    beq !+
    lda #255
    sta tmp0
!:  lda tmp0
    cmp #PROP_SIZE
    bcc !+
    lda #PROP_SIZE-1
!:  lsr
    sta tmp1                // mR (multicolor-pixel)
    lda phL                 // vänsterkant relativt blocket
    sec
    sbc propLeftX
    sta tmp0
    lda phL+1
    sbc propLeftX+1
    bmi !l0+
    bne !out-                // helt till höger om blocket
    lda tmp0
    cmp #PROP_SIZE
    bcs !out-
    lsr
    jmp !lset+
!l0:
    lda #0
!lset:
    sta tmp2                // mL
    lda propTop             // blockets överkant i sprite-y
    asl
    asl
    asl
    clc
    adc #PLAY_Y0
    sta tmp3
    lda phB
    sec
    sbc tmp3
    bcc !out-                // ovanför blocket
    cmp #PROP_SIZE
    bcc !+
    lda #PROP_SIZE-1
!:  sta tmp4                // sista raden
    lda phT
    sec
    sbc tmp3
    bcs !+
    lda #0
!:  cmp #PROP_SIZE
    bcs !out-                // nedanför blocket
    tay                     // första raden
    ldx propAngle
    lda propX0Lo,x
    sta memSrc
    lda propX0Hi,x
    sta memSrc+1
!row:
    lda (memSrc),y          // x0 (eller $ff)
    cmp #$ff
    beq !next+
    cmp tmp1                // x0 <= mR?
    beq !+
    bcs !next+
!:  sty tmp5
    tya
    clc
    adc #PROP_SIZE
    tay
    lda (memSrc),y          // x1 >= mL?
    ldy tmp5
    cmp tmp2
    bcs !hit+
!next:
    cpy tmp4
    beq !no+
    iny
    jmp !row-
!hit:
    ldx phSaveX
    sec
    rts
!no:
    ldx phSaveX
    clc
    rts

// Skeppet mot propellern: C=1 om det krockar
shipHitsProp:
    lda px
    clc
    adc #S_LEFT
    sta phL
    lda #0
    sta phL+1
    lda px
    clc
    adc #S_RIGHT
    sta phR
    lda #0
    adc #0
    sta phR+1
    lda py
    clc
    adc #S_TOP
    sta phT
    lda py
    clc
    adc #S_BOT
    sta phB
    jmp propHit

// Skott X mot propellern: C=1 om det träffar. Bevarar X.
bulletHitsProp:
    lda propOn
    bne !+
    clc
    rts
!:  lda B_XLO,x
    clc
    adc #BOX_BULLET_L
    sta phL
    lda B_XHI,x
    adc #0
    sta phL+1
    lda B_XLO,x
    clc
    adc #BOX_BULLET_R
    sta phR
    lda B_XHI,x
    adc #0
    sta phR+1
    lda B_Y,x
    clc
    adc #BOX_BULLET_T
    sta phT
    lda B_Y,x
    clc
    adc #BOX_BULLET_B
    sta phB
    jmp propHit

// -------------------------------------------------------------------
// Balken: ett monster (T_BAR) som startas av generatorn i hindrets
// första kolumn (genPtr). Gränserna kommer från den plana tunneln:
// M_BASEY = översta y, M_TIMER = understa y, M_VY = 0 nedåt / 1 uppåt,
// M_PHASE = fart (pixlar per bildruta). Bevarar X.
// -------------------------------------------------------------------
barSpawn:
    stx obSaveX
    jsr findSlot
    bcc !done+
    lda #T_BAR
    sta M_TYPE,x
    lda #0
    sta M_SPEED,x
    sta tmp1
    lda genPtr              // x = 24 + fine + 8 * skärmkolumn
    sec
    sbc ringBase
    and #63
    asl
    asl
    asl
    rol tmp1
    clc
    adc #24
    bcc !+
    inc tmp1
!:  clc
    adc fine
    bcc !+
    inc tmp1
!:  sta M_XLO,x
    lda tmp1
    sta M_XHI,x
    lda gCeil               // överst: takets underkant
    asl
    asl
    asl
    clc
    adc #PLAY_Y0+1
    sta M_BASEY,x
    lda gFloor              // underst: golvets överkant - balken
    asl
    asl
    asl
    sta tmp0
    lda #PLAY_Y1-BAR_H-1
    sec
    sbc tmp0
    sta M_TIMER,x
    jsr rnd                 // startar någonstans i övre halvan
    and #31
    clc
    adc M_BASEY,x
    sta M_Y,x
    jsr rnd
    and #1
    sta M_VY,x
    lda #1                  // nivå 1-3: 1 pixel per bildruta, sedan 2
    ldy level
    cpy #4
    bcc !+
    lda #2
!:  sta M_PHASE,x
!done:
    ldx obSaveX
    rts

barMove:
    lda M_VY,x
    bne !up+
    lda M_Y,x
    clc
    adc M_PHASE,x
    cmp M_TIMER,x
    bcc !set+
    lda #1                  // nere: vänd
    sta M_VY,x
    lda M_TIMER,x
    jmp !set+
!up:
    lda M_Y,x
    sec
    sbc M_PHASE,x
    cmp M_BASEY,x
    bcs !set+
    lda #0                  // uppe: vänd
    sta M_VY,x
    lda M_BASEY,x
!set:
    sta M_Y,x
    rts

// pushBar: balken som två sprites (vsTX/vsTXH/vsTY = monstrets plats).
// Halvor som ligger utanför vänsterkanten (negativt x) hoppas över.
pushBar:
    lda #COL_YELLOW
    sta vsTC
    lda #SPR_BAR_L
    sta vsTP
    lda vsTXH
    bmi !right+
    jsr vsPush
!right:
    lda vsTX
    clc
    adc #24
    sta vsTX
    lda vsTXH
    adc #0
    sta vsTXH
    bmi !done+
    lda #SPR_BAR_R
    sta vsTP
    jmp vsPush
!done:
    rts
