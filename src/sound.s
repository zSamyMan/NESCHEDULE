/*
    Bipe de troca de contexto no canal Pulse 1.
    Duty de 50 por cento, volume constante e length counter curto.
    Cada processo tem um tom próprio.
*/

sound_init:
    lda #$01
    sta APU_STATUS          /* Habilita apenas o Pulse 1 */
    lda #$30
    sta SQ1_VOL             /* Volume zero */
    lda #$08
    sta SQ1_SWEEP           /* Sweep desligado */
    rts

/* Toca o tom do processo X. Preserva X */
beep:
    lda #$98                /* Duty 50, length counter ativo, volume constante 8 */
    sta SQ1_VOL
    lda beep_period,x
    sta SQ1_LO
    lda #$00                /* Índice de duração 0 (10 meios frames), período alto 0 */
    sta SQ1_HI
    rts

/* Períodos para C5, E5, G5, C6, E6, G6 */
beep_period:
    .byte 213, 169, 142, 106, 84, 70
