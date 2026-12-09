/*
    Tela de resultados, desenhada uma única vez ao final da simulação.
    Turnaround = fim - chegada
    Espera = turnaround - burst
    Resposta = primeiro despacho - chegada
*/

results_draw:
    jsr line_clear
    PRINT 4, str_results_title
    lda #2
    jsr line_out

    jsr line_clear
    PRINT 1, s_pid
    PRINT 5, s_arr
    PRINT 9, s_bst
    PRINT 13, s_fin
    PRINT 17, s_tat
    PRINT 21, s_wait
    PRINT 26, s_resp
    lda #4
    jsr line_out

    lda #0
    sta sum_tat
    sta sum_tat+1
    sta sum_wait
    sta sum_wait+1
    sta sum_resp
    sta sum_resp+1
    sta pid

@proc_loop:
    jsr line_clear
    lda pid
    ldy #1
    jsr put_pid
    ldx pid
    lda pcb_arrival,x
    ldy #5
    jsr put_dec3
    lda pcb_burst,x
    ldy #9
    jsr put_dec3
    lda pcb_finish,x
    ldy #13
    jsr put_dec3

    lda pcb_finish,x        /* Turnaround */
    sec
    sbc pcb_arrival,x
    sta tmp3
    ldy #17
    jsr put_dec3
    lda tmp3
    clc
    adc sum_tat
    sta sum_tat
    bcc :+
    inc sum_tat+1
:
    lda tmp3                /* Espera */
    sec
    sbc pcb_burst,x
    sta tmp3
    ldy #22
    jsr put_dec3
    lda tmp3
    clc
    adc sum_wait
    sta sum_wait
    bcc :+
    inc sum_wait+1
:
    lda pcb_start,x         /* Resposta */
    sec
    sbc pcb_arrival,x
    sta tmp3
    ldy #27
    jsr put_dec3
    lda tmp3
    clc
    adc sum_resp
    sta sum_resp
    bcc :+
    inc sum_resp+1
:
    lda pid
    clc
    adc #5
    jsr line_out
    inc pid
    lda pid
    cmp nproc
    bcc @proc_loop

    /* Médias */
    jsr line_clear
    PRINT 1, str_avg_tat
    lda sum_tat
    sta num
    lda sum_tat+1
    sta num+1
    ldy #18
    jsr put_avg
    lda #12
    jsr line_out

    jsr line_clear
    PRINT 1, str_avg_wait
    lda sum_wait
    sta num
    lda sum_wait+1
    sta num+1
    ldy #18
    jsr put_avg
    lda #13
    jsr line_out

    jsr line_clear
    PRINT 1, str_avg_resp
    lda sum_resp
    sta num
    lda sum_resp+1
    sta num+1
    ldy #18
    jsr put_avg
    lda #14
    jsr line_out

    /* Totais */
    jsr line_clear
    PRINT 1, str_ctx
    lda switches
    ldy #18
    jsr put_dec3
    lda #16
    jsr line_out

    jsr line_clear
    PRINT 1, str_total
    lda tick
    ldy #18
    jsr put_dec3
    lda #17
    jsr line_out

    jsr line_clear
    PRINT 1, str_quantum
    lda quantum
    ldy #18
    jsr put_dec3
    lda fault_any
    beq :+
    PRINT 23, str_faults
:   lda #18
    jsr line_out

    /* Gráfico de Gantt completo, 28 ticks por linha */
    jsr line_clear
    PRINT 1, str_gantt
    lda #20
    jsr line_out

    lda #0
    sta qi
    lda #21
    sta row
@gantt_row:
    lda qi
    cmp tick
    bcs @gantt_end
    jsr line_clear
    lda qi
    ldy #0
    jsr put_dec3
    ldy #3
    ldx qi
@gantt_cell:
    cpx tick
    bcs :+
    lda gantt,x
    jsr gantt_tile
    sta linebuf,y
    inx
    iny
    cpy #3+GANTT_COLS
    bne @gantt_cell
:   stx qi
    lda row
    jsr line_out
    inc row
    lda row
    cmp #26
    bcc @gantt_row
@gantt_end:

    jsr line_clear
    PRINT 1, str_res_help
    lda #27
    jmp line_out

/*
    Escreve na coluna Y a média num / nproc com uma casa decimal,
    arredondada: (num * 10 + nproc / 2) / nproc
*/
put_avg:
    sty rcol
    jsr mul10
    lda nproc
    lsr
    clc
    adc num
    sta num
    bcc :+
    inc num+1
:   lda nproc
    sta divisor
    jsr div16_8
    lda #10
    sta divisor
    jsr div16_8
    pha                     /* Casa decimal */
    lda num
    ldy rcol
    jsr put_dec3
    lda #'.'
    sta linebuf,y
    iny
    pla
    ora #'0'
    sta linebuf,y
    rts
