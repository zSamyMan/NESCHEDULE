/* Leitura do controle 1. pressed guarda os botões que acabaram de ser apertados */

input_read:
    lda buttons
    sta buttons_old
    lda #1
    sta JOY1
    sta buttons             /* Bit sentinela: sai do byte após 8 leituras */
    lda #0
    sta JOY1
:   lda JOY1
    lsr
    rol buttons
    bcc :-
    lda buttons_old
    eor #$FF
    and buttons
    sta pressed
    rts
