// GENERERAD FIL - ändra tools/make_propeller.py och kör om den.
// Propellern: start och slut (multicolor-pixel 0-23) per pixelrad,
// 32 vinklar på ett halvt varv. $ff = tom rad.

.const PROP_FRAMES = 32
.const PROP_SIZE   = 48          // pixlar (rader)

propX0Lo: .byte <propX0_0, <propX0_1, <propX0_2, <propX0_3, <propX0_4, <propX0_5, <propX0_6, <propX0_7, <propX0_8, <propX0_9, <propX0_10, <propX0_11, <propX0_12, <propX0_13, <propX0_14, <propX0_15, <propX0_16, <propX0_17, <propX0_18, <propX0_19, <propX0_20, <propX0_21, <propX0_22, <propX0_23, <propX0_24, <propX0_25, <propX0_26, <propX0_27, <propX0_28, <propX0_29, <propX0_30, <propX0_31
propX0Hi: .byte >propX0_0, >propX0_1, >propX0_2, >propX0_3, >propX0_4, >propX0_5, >propX0_6, >propX0_7, >propX0_8, >propX0_9, >propX0_10, >propX0_11, >propX0_12, >propX0_13, >propX0_14, >propX0_15, >propX0_16, >propX0_17, >propX0_18, >propX0_19, >propX0_20, >propX0_21, >propX0_22, >propX0_23, >propX0_24, >propX0_25, >propX0_26, >propX0_27, >propX0_28, >propX0_29, >propX0_30, >propX0_31

propX0_0:    // vinkel 0.0 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $09, $05, $02, $00, $00, $00, $00, $02, $05, $09, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $0e, $12, $15, $17, $17, $17, $17, $15, $12, $0e, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_1:    // vinkel 5.6 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $0a, $08, $06, $04, $02, $00, $01, $01, $01, $03, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $14, $16, $16, $16, $17, $15, $13, $11, $0f, $0d, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_2:    // vinkel 11.2 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $0d, $0a, $09, $07, $06, $05, $03, $02, $01, $01, $01, $01, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $16, $16, $16, $16, $15, $14, $12, $11, $10, $0e, $0d, $0a, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_3:    // vinkel 16.9 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $16
    .byte $13, $0f, $0c, $0a, $09, $08, $07, $06, $05, $04, $03, $02, $01, $01, $01, $01
    .byte $01, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $16
    .byte $16, $16, $16, $16, $15, $14, $13, $12, $11, $10, $0f, $0e, $0d, $0b, $08, $04
    .byte $01, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_4:    // vinkel 22.5 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $14, $12
    .byte $10, $0e, $0c, $0a, $0a, $09, $08, $07, $06, $06, $05, $04, $03, $02, $01, $01
    .byte $01, $02, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $15, $16
    .byte $16, $16, $15, $14, $13, $12, $11, $11, $10, $0f, $0e, $0d, $0d, $0b, $09, $07
    .byte $05, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_5:    // vinkel 28.1 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $14, $13, $11, $10
    .byte $0e, $0d, $0c, $0a, $0a, $09, $08, $08, $07, $06, $06, $05, $04, $04, $03, $02
    .byte $02, $01, $02, $02, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $15, $15, $16, $15
    .byte $15, $14, $13, $13, $12, $11, $11, $10, $0f, $0f, $0e, $0d, $0d, $0b, $0a, $09
    .byte $07, $06, $04, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_6:    // vinkel 33.8 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $14, $13, $12, $11, $10, $0f
    .byte $0e, $0d, $0b, $0a, $0a, $09, $09, $08, $08, $07, $07, $06, $06, $05, $04, $04
    .byte $03, $03, $02, $02, $02, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $14, $15, $15, $15, $14, $14
    .byte $13, $13, $12, $11, $11, $10, $10, $0f, $0f, $0e, $0e, $0d, $0d, $0c, $0a, $09
    .byte $08, $07, $06, $05, $04, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_7:    // vinkel 39.4 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $14, $13, $12, $11, $10, $10, $0f, $0e
    .byte $0d, $0c, $0b, $0a, $0a, $09, $09, $09, $08, $08, $07, $07, $06, $06, $05, $05
    .byte $05, $04, $04, $03, $03, $03, $03, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $14, $14, $14, $14, $14, $13, $13, $12
    .byte $12, $12, $11, $11, $10, $10, $0f, $0f, $0e, $0e, $0e, $0d, $0d, $0c, $0b, $0a
    .byte $09, $08, $07, $07, $06, $05, $04, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_8:    // vinkel 45.0 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $13, $13, $12, $11, $11, $10, $0f, $0f, $0e, $0d
    .byte $0d, $0c, $0b, $0a, $0a, $0a, $09, $09, $08, $08, $08, $07, $07, $07, $06, $06
    .byte $05, $05, $05, $04, $04, $04, $03, $03, $04, $04, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $13, $13, $14, $14, $13, $13, $13, $12, $12, $12
    .byte $11, $11, $10, $10, $10, $0f, $0f, $0f, $0e, $0e, $0d, $0d, $0d, $0c, $0b, $0a
    .byte $0a, $09, $08, $08, $07, $06, $06, $05, $04, $04, $ff, $ff, $ff, $ff, $ff, $ff
propX0_9:    // vinkel 50.6 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $12, $12, $11, $11, $10, $0f, $0f, $0e, $0e, $0d, $0d
    .byte $0c, $0c, $0b, $0a, $0a, $0a, $09, $09, $09, $08, $08, $08, $08, $07, $07, $07
    .byte $06, $06, $06, $05, $05, $05, $05, $04, $04, $05, $05, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $12, $12, $13, $13, $12, $12, $12, $12, $11, $11, $11
    .byte $10, $10, $10, $0f, $0f, $0f, $0f, $0e, $0e, $0e, $0d, $0d, $0d, $0c, $0b, $0b
    .byte $0a, $0a, $09, $09, $08, $08, $07, $06, $06, $05, $05, $ff, $ff, $ff, $ff, $ff
propX0_10:    // vinkel 56.2 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $11, $11, $10, $10, $0f, $0f, $0e, $0e, $0e, $0d, $0d, $0c
    .byte $0c, $0b, $0b, $0a, $0a, $0a, $09, $09, $09, $09, $08, $08, $08, $08, $07, $07
    .byte $07, $07, $07, $06, $06, $06, $06, $05, $05, $05, $05, $06, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $11, $12, $12, $12, $12, $11, $11, $11, $11, $10, $10, $10
    .byte $10, $10, $0f, $0f, $0f, $0f, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0c, $0c, $0b
    .byte $0b, $0a, $0a, $09, $09, $09, $08, $08, $07, $07, $06, $06, $ff, $ff, $ff, $ff
propX0_11:    // vinkel 61.9 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $10, $10, $10, $0f, $0f, $0e, $0e, $0e, $0d, $0d, $0d, $0c, $0c
    .byte $0b, $0b, $0b, $0a, $0a, $0a, $09, $09, $09, $09, $09, $08, $08, $08, $08, $08
    .byte $08, $07, $07, $07, $07, $07, $07, $06, $06, $06, $06, $06, $07, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $10, $11, $11, $11, $11, $11, $10, $10, $10, $10, $10, $10, $0f
    .byte $0f, $0f, $0f, $0f, $0f, $0e, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0c, $0c, $0c
    .byte $0b, $0b, $0a, $0a, $0a, $09, $09, $09, $08, $08, $07, $07, $07, $ff, $ff, $ff
propX0_12:    // vinkel 67.5 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $0f, $0f, $0f, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0c, $0c, $0c, $0b
    .byte $0b, $0b, $0a, $0a, $0a, $0a, $09, $09, $09, $09, $09, $09, $09, $09, $08, $08
    .byte $08, $08, $08, $08, $08, $08, $07, $07, $07, $07, $07, $07, $07, $08, $ff, $ff
    .byte $ff, $ff, $0f, $10, $10, $10, $10, $10, $10, $10, $0f, $0f, $0f, $0f, $0f, $0f
    .byte $0f, $0f, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0d, $0c, $0c
    .byte $0c, $0b, $0b, $0b, $0a, $0a, $0a, $09, $09, $09, $09, $08, $08, $08, $ff, $ff
propX0_13:    // vinkel 73.1 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0d, $0c, $0c, $0c, $0c, $0b, $0b, $0b
    .byte $0b, $0b, $0a, $0a, $0a, $0a, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09
    .byte $09, $09, $08, $08, $08, $08, $08, $08, $08, $08, $08, $08, $08, $08, $09, $ff
    .byte $ff, $0e, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0e, $0e
    .byte $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0d, $0c, $0c
    .byte $0c, $0c, $0c, $0b, $0b, $0b, $0b, $0a, $0a, $0a, $0a, $09, $09, $09, $09, $ff
propX0_14:    // vinkel 78.8 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $0d, $0d, $0d, $0d, $0c, $0c, $0c, $0c, $0c, $0c, $0b, $0b, $0b, $0b, $0b
    .byte $0a, $0a, $0a, $0a, $0a, $0a, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09
    .byte $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $0a, $ff
    .byte $ff, $0d, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e
    .byte $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0d, $0d, $0d
    .byte $0c, $0c, $0c, $0c, $0c, $0b, $0b, $0b, $0b, $0b, $0b, $0a, $0a, $0a, $0a, $ff
propX0_15:    // vinkel 84.4 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $0c, $0c, $0c, $0c, $0c, $0b, $0b, $0b, $0b, $0b, $0b, $0b, $0b, $0a, $0a
    .byte $0a, $0a, $0a, $0a, $0a, $0a, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09
    .byte $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $ff
    .byte $ff, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d
    .byte $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0d, $0d, $0d
    .byte $0d, $0d, $0c, $0c, $0c, $0c, $0c, $0c, $0c, $0c, $0b, $0b, $0b, $0b, $0b, $ff
propX0_16:    // vinkel 90.0 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $0b, $0b, $0b, $0b, $0b, $0b, $0b, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a
    .byte $0a, $0a, $0a, $0a, $0a, $09, $09, $09, $09, $09, $09, $0a, $0a, $0a, $0a, $0a
    .byte $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0b, $0b, $0b, $0b, $0b, $0b, $0b, $ff
    .byte $ff, $0c, $0c, $0c, $0c, $0c, $0c, $0c, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d
    .byte $0d, $0d, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0e, $0e, $0d, $0d, $0d, $0d, $0d
    .byte $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0c, $0c, $0c, $0c, $0c, $0c, $0c, $ff
propX0_17:    // vinkel 95.6 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a, $0a
    .byte $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $0a, $0a, $0a, $0a, $0a, $0a
    .byte $0a, $0a, $0b, $0b, $0b, $0b, $0b, $0b, $0b, $0b, $0c, $0c, $0c, $0c, $0c, $ff
    .byte $ff, $0b, $0b, $0b, $0b, $0b, $0c, $0c, $0c, $0c, $0c, $0c, $0c, $0c, $0d, $0d
    .byte $0d, $0d, $0d, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e
    .byte $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $0d, $ff
propX0_18:    // vinkel 101.2 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $0a, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $09
    .byte $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $0a, $0a, $0a, $0a, $0a, $0a
    .byte $0b, $0b, $0b, $0b, $0b, $0c, $0c, $0c, $0c, $0c, $0c, $0d, $0d, $0d, $0d, $ff
    .byte $ff, $0a, $0a, $0a, $0a, $0b, $0b, $0b, $0b, $0b, $0b, $0c, $0c, $0c, $0c, $0c
    .byte $0d, $0d, $0d, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e
    .byte $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0d, $ff
propX0_19:    // vinkel 106.9 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $09, $08, $08, $08, $08, $08, $08, $08, $08, $08, $08, $08, $08, $09, $09
    .byte $09, $09, $09, $09, $09, $09, $09, $09, $09, $09, $0a, $0a, $0a, $0a, $0b, $0b
    .byte $0b, $0b, $0b, $0c, $0c, $0c, $0c, $0d, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $ff
    .byte $ff, $09, $09, $09, $09, $0a, $0a, $0a, $0a, $0b, $0b, $0b, $0b, $0c, $0c, $0c
    .byte $0c, $0c, $0d, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e
    .byte $0e, $0e, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0f, $0e, $ff
propX0_20:    // vinkel 112.5 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $08, $07, $07, $07, $07, $07, $07, $07, $08, $08, $08, $08, $08, $08
    .byte $08, $08, $09, $09, $09, $09, $09, $09, $09, $09, $0a, $0a, $0a, $0a, $0b, $0b
    .byte $0b, $0c, $0c, $0c, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0f, $0f, $0f, $ff, $ff
    .byte $ff, $ff, $08, $08, $08, $09, $09, $09, $09, $0a, $0a, $0a, $0b, $0b, $0b, $0c
    .byte $0c, $0c, $0d, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0e, $0f, $0f
    .byte $0f, $0f, $0f, $0f, $0f, $0f, $10, $10, $10, $10, $10, $10, $10, $0f, $ff, $ff
propX0_21:    // vinkel 118.1 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $07, $06, $06, $06, $06, $06, $07, $07, $07, $07, $07, $07, $08
    .byte $08, $08, $08, $08, $08, $09, $09, $09, $09, $09, $0a, $0a, $0a, $0b, $0b, $0b
    .byte $0c, $0c, $0d, $0d, $0d, $0e, $0e, $0e, $0f, $0f, $10, $10, $10, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $07, $07, $07, $08, $08, $09, $09, $09, $0a, $0a, $0a, $0b, $0b
    .byte $0c, $0c, $0c, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0e, $0f, $0f, $0f, $0f, $0f
    .byte $0f, $10, $10, $10, $10, $10, $10, $11, $11, $11, $11, $11, $10, $ff, $ff, $ff
propX0_22:    // vinkel 123.8 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $06, $05, $05, $05, $05, $06, $06, $06, $06, $07, $07, $07
    .byte $07, $07, $08, $08, $08, $08, $09, $09, $09, $09, $0a, $0a, $0a, $0b, $0b, $0c
    .byte $0c, $0d, $0d, $0e, $0e, $0e, $0f, $0f, $10, $10, $11, $11, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $06, $06, $07, $07, $08, $08, $09, $09, $09, $0a, $0a, $0b
    .byte $0b, $0c, $0c, $0d, $0d, $0d, $0e, $0e, $0e, $0e, $0f, $0f, $0f, $0f, $10, $10
    .byte $10, $10, $10, $11, $11, $11, $11, $12, $12, $12, $12, $11, $ff, $ff, $ff, $ff
propX0_23:    // vinkel 129.4 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $05, $05, $04, $04, $05, $05, $05, $05, $06, $06, $06
    .byte $07, $07, $07, $08, $08, $08, $08, $09, $09, $09, $0a, $0a, $0a, $0b, $0c, $0c
    .byte $0d, $0d, $0e, $0e, $0f, $0f, $10, $11, $11, $12, $12, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $05, $05, $06, $06, $07, $08, $08, $09, $09, $0a, $0a
    .byte $0b, $0b, $0c, $0d, $0d, $0d, $0e, $0e, $0e, $0f, $0f, $0f, $0f, $10, $10, $10
    .byte $11, $11, $11, $12, $12, $12, $12, $13, $13, $12, $12, $ff, $ff, $ff, $ff, $ff
propX0_24:    // vinkel 135.0 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $04, $04, $03, $03, $04, $04, $04, $05, $05, $05
    .byte $06, $06, $07, $07, $07, $08, $08, $08, $09, $09, $0a, $0a, $0a, $0b, $0c, $0d
    .byte $0d, $0e, $0f, $0f, $10, $11, $11, $12, $13, $13, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $04, $04, $05, $06, $06, $07, $08, $08, $09, $0a
    .byte $0a, $0b, $0c, $0d, $0d, $0d, $0e, $0e, $0f, $0f, $0f, $10, $10, $10, $11, $11
    .byte $12, $12, $12, $13, $13, $13, $14, $14, $13, $13, $ff, $ff, $ff, $ff, $ff, $ff
propX0_25:    // vinkel 140.6 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $03, $03, $03, $03, $03, $04, $04, $05
    .byte $05, $05, $06, $06, $07, $07, $08, $08, $09, $09, $09, $0a, $0a, $0b, $0c, $0d
    .byte $0e, $0f, $10, $10, $11, $12, $13, $14, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $03, $04, $05, $06, $07, $07, $08, $09
    .byte $0a, $0b, $0c, $0d, $0d, $0e, $0e, $0e, $0f, $0f, $10, $10, $11, $11, $12, $12
    .byte $12, $13, $13, $14, $14, $14, $14, $14, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_26:    // vinkel 146.2 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $03, $02, $02, $02, $03, $03
    .byte $04, $04, $05, $06, $06, $07, $07, $08, $08, $09, $09, $0a, $0a, $0b, $0d, $0e
    .byte $0f, $10, $11, $12, $13, $14, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $03, $04, $05, $06, $07, $08
    .byte $09, $0a, $0c, $0d, $0d, $0e, $0e, $0f, $0f, $10, $10, $11, $11, $12, $13, $13
    .byte $14, $14, $15, $15, $15, $14, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_27:    // vinkel 151.9 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $02, $02, $01, $02
    .byte $02, $03, $04, $04, $05, $06, $06, $07, $08, $08, $09, $0a, $0a, $0c, $0d, $0e
    .byte $10, $11, $13, $14, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $03, $04, $06, $07
    .byte $09, $0a, $0b, $0d, $0d, $0e, $0f, $0f, $10, $11, $11, $12, $13, $13, $14, $15
    .byte $15, $16, $15, $15, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_28:    // vinkel 157.5 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $02, $01
    .byte $01, $01, $02, $03, $04, $05, $06, $06, $07, $08, $09, $0a, $0a, $0c, $0e, $10
    .byte $12, $14, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $03, $05
    .byte $07, $09, $0b, $0d, $0d, $0e, $0f, $10, $11, $11, $12, $13, $14, $15, $16, $16
    .byte $16, $15, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_29:    // vinkel 163.1 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $01
    .byte $01, $01, $01, $01, $02, $03, $04, $05, $06, $07, $08, $09, $0a, $0c, $0f, $13
    .byte $16, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $01
    .byte $04, $08, $0b, $0d, $0e, $0f, $10, $11, $12, $13, $14, $15, $16, $16, $16, $16
    .byte $16, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_30:    // vinkel 168.8 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $01, $01, $01, $01, $02, $03, $05, $06, $07, $09, $0a, $0d, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $0a, $0d, $0e, $10, $11, $12, $14, $15, $16, $16, $16, $16, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
propX0_31:    // vinkel 174.4 grader, sedan slutet (X1) 48 byte längre fram
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $03, $01, $01, $01, $00, $02, $04, $06, $08, $0a, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $0d, $0f, $11, $13, $15, $17, $16, $16, $16, $14, $ff, $ff, $ff
    .byte $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
