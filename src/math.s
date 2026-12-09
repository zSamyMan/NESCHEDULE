/* Aritmética de 16 bits */

/* num = num / divisor e resto em A. Altera X */
div16_8:
    lda #0
    ldx #16
@loop:
    asl num
    rol num+1
    rol a
    bcs @subtract
    cmp divisor
    bcc @next
@subtract:
    sbc divisor
    inc num
@next:
    dex
    bne @loop
    rts

/* num = num * 10 */
mul10:
    lda num
    sta tmp
    lda num+1
    sta tmp2
    asl num
    rol num+1
    asl num
    rol num+1
    clc
    lda num
    adc tmp
    sta num
    lda num+1
    adc tmp2
    sta num+1
    asl num
    rol num+1
    rts

/* Avança o LFSR de Galois de 16 bits (polinômio $B400) e devolve o byte baixo em A */
rng_next:
    lsr rng+1
    ror rng
    bcc :+
    lda rng+1
    eor #$B4
    sta rng+1
:   lda rng
    rts

/* Byte pseudoaleatório com 8 bits novos. Preserva X */
rng_byte:
    ldy #8
:   jsr rng_next
    dey
    bne :-
    rts
