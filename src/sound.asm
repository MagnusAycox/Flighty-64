// ===================================================================
// Ljudeffekter (SID). Musiken (music_data.asm) använder kanal 1 och 2,
// så alla effekter spelas på kanal 3. En effekt med högre prioritet
// avbryts inte av en med lägre (ett skott klipper inte av ett dödsljud).
// Volym och filter ($d415-$d418) sköts av musiken och rörs inte här.
// Varje effekt: en vågform och ett frekvenssvep under ett antal bildrutor.
// ===================================================================

.const SID = $d400
.const SFX_V = 14               // kanal 3: $d40e-$d414

// Hela SID:en nollställs en gång vid start (före musikens init)
initSid:
    ldx #$18
    lda #0
!loop:
    sta SID,x
    dex
    bpl !loop-
    lda #$08                // pulsbredd 50% på kanal 3
    sta SID+SFX_V+3
    lda #$0f                // full volym (musiken tar över)
    sta SID+$18
    lda #0
    sta SFX_TIMER
    rts

// Effekttabell, 8 byte per effekt:
// prioritet, (oanvänd), vågform, AD, SR, startfrekvens (hi), delta, längd
sfxTab:
    .byte 1, 0, $21, $08, $00, $30, $fc, 8      // SFX_SHOOT
    .byte 2, 0, $11, $06, $00, $0a, $02, 10     // SFX_JUMP
    .byte 3, 0, $81, $08, $00, $28, $fe, 10     // SFX_KILL
    .byte 5, 0, $81, $0b, $00, $10, $ff, 40     // SFX_DEATH
    .byte 4, 0, $11, $09, $00, $10, $03, 30     // SFX_PICKUP
    .byte 1, 0, $41, $04, $00, $20, $00, 3      // SFX_BLIP
    .byte 6, 0, $41, $0a, $00, $14, $05, 28     // SFX_LIFE

// playSfx: A = effektnummer. Bevarar X.
playSfx:
    stx tmp3
    asl
    asl
    asl
    tax
    lda SFX_TIMER           // spelas något viktigare just nu?
    beq !ok+
    lda sfxTab,x
    cmp SFX_PRIO
    bcc !skip+
!ok:
    lda sfxTab,x
    sta SFX_PRIO
    lda sfxTab+5,x
    sta SFX_FREQ
    lda sfxTab+6,x
    sta SFX_DELTA
    lda sfxTab+7,x
    sta SFX_TIMER
    lda sfxTab+2,x
    sta SFX_WAVE
    lda #0
    sta SID+SFX_V+4         // gate av (starta om envelope)
    sta SID+SFX_V+0
    lda sfxTab+3,x
    sta SID+SFX_V+5
    lda sfxTab+4,x
    sta SID+SFX_V+6
    lda sfxTab+5,x
    sta SID+SFX_V+1
    lda sfxTab+2,x
    ora #1                  // gate på
    sta SID+SFX_V+4
!skip:
    ldx tmp3
    rts

// Körs en gång per bildruta
soundUpdate:
    lda SFX_TIMER
    beq !rts+
    dec SFX_TIMER
    lda SFX_FREQ
    clc
    adc SFX_DELTA
    sta SFX_FREQ
    sta SID+SFX_V+1
    lda SFX_TIMER
    bne !rts+
    lda SFX_WAVE            // gate av
    sta SID+SFX_V+4
!rts:
    rts
