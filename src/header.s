/* Cabeçalho iNES: mapper 0, 2 x 16 KB de PRG, 1 x 8 KB de CHR, espelhamento vertical */

.segment "HEADER"
    .byte "NES", $1A
    .byte 2                 /* PRG ROM em unidades de 16 KB */
    .byte 1                 /* CHR ROM em unidades de 8 KB */
    .byte $01               /* Mapper 0, espelhamento vertical */
    .byte $00
    .res 8, $00
