/* Tela de execução */

run_draw:
    jsr line_clear
    PRINT 4, str_title
    lda #2
    jsr line_out

    jsr line_clear
    PRINT 1, s_pid
    PRINT 5, s_arr
    PRINT 9, s_bst
    PRINT 13, s_rem
    PRINT 17, s_wt
    PRINT 20, s_state
    PRINT 27, s_cnt
    lda #7
    jsr line_out

    jsr line_clear
    PRINT 1, str_queue
    lda #15
    jsr line_out

    jsr line_clear
    PRINT 1, str_gantt
    lda #18
    jsr line_out

    jsr line_clear
    PRINT 1, str_run_help
    lda #27
    jsr line_out

    lda #0
    sta draw_i
:   lda draw_i
    jsr run_slot
    inc draw_i
    lda draw_i
    cmp #RUN_SLOTS
    bne :-
    rts

/* Desenha a fatia A da tela de execução */
run_slot:
    sta cur_slot
    asl
    tax
    lda run_slot_table+1,x
    pha
    lda run_slot_table,x
    pha
    rts

run_slot_table:
    .addr rs_header-1, rs_cpu-1
    .addr rs_proc-1, rs_proc-1, rs_proc-1, rs_proc-1, rs_proc-1, rs_proc-1
    .addr rs_queue-1, rs_gantt-1, rs_ruler-1, rs_status-1

/* Linha 4: tick, quantum e quantum restante */
rs_header:
    jsr line_clear
    PRINT 1, str_tick
    lda tick
    ldy #6
    jsr put_dec3
    PRINT 11, str_quantum
    lda quantum
    ldy #19
    jsr put_dec2
    PRINT 23, str_left
    lda current
    cmp #IDLE_PID
    beq :+
    lda q_left
    ldy #28
    jsr put_dec2
:   lda #4
    jmp line_out

/* Linha 5: processo na CPU e trocas de contexto */
rs_cpu:
    jsr line_clear
    PRINT 1, str_cpu
    lda current
    cmp #IDLE_PID
    bne :+
    PRINT 5, str_idle
    jmp @switches
:   ldy #5
    jsr put_pid
@switches:
    PRINT 14, str_switches
    lda switches
    ldy #23
    jsr put_dec3
    lda #5
    jmp line_out

/* Linhas 8 a 13: uma por processo */
rs_proc:
    jsr line_clear
    lda cur_slot
    sec
    sbc #2
    sta pid
    cmp nproc
    bcs @out
    ldy #1
    jsr put_pid
    ldx pid
    lda pcb_arrival,x
    ldy #5
    jsr put_dec3
    lda pcb_burst,x
    ldy #9
    jsr put_dec3
    lda pcb_remain,x
    ldy #13
    jsr put_dec3
    lda pcb_wait,x
    ldy #16
    jsr put_dec3
    lda pcb_fault,x
    beq :+
    lda #ST_FAULT
    bne @state
:   lda pcb_state,x
@state:
    asl
    tax
    lda state_names,x
    sta sptr
    lda state_names+1,x
    sta sptr+1
    ldy #20
    jsr put_str
    ldx pid
    lda pcb_cnt_hi,x
    ldy #26
    jsr put_hex2
    lda pcb_cnt_lo,x
    jsr put_hex2
@out:
    lda pid
    clc
    adc #8
    jmp line_out

/* Linha 16: fila de prontos, da cabeça para a cauda */
rs_queue:
    jsr line_clear
    lda q_count
    bne :+
    PRINT 1, str_empty
    jmp @out
:   sta qn
    lda q_head
    sta qi
    ldy #1
@loop:
    lda #'['
    sta linebuf,y
    iny
    ldx qi
    lda ready_queue,x
    jsr put_pid
    lda #']'
    sta linebuf,y
    iny
    inx
    cpx #MAX_PROC
    bne :+
    ldx #0
:   stx qi
    dec qn
    bne @loop
@out:
    lda #16
    jmp line_out

/* Primeiro tick visível no gráfico de Gantt */
calc_gbase:
    lda tick
    sec
    sbc #GANTT_COLS
    bcs :+
    lda #0
:   sta gbase
    rts

/* Linha 19: últimos 28 ticks do gráfico de Gantt */
rs_gantt:
    jsr line_clear
    jsr calc_gbase
    ldx gbase
    ldy #2
@loop:
    cpx tick
    bcs @out
    lda gantt,x
    jsr gantt_tile
    sta linebuf,y
    iny
    inx
    cpy #2+GANTT_COLS
    bne @loop
@out:
    lda #19
    jmp line_out

/* Linha 20: régua com o número do tick a cada 5 colunas */
rs_ruler:
    jsr line_clear
    jsr calc_gbase
    lda gbase
:   cmp #5
    bcc :+
    sbc #5
    jmp :-
:   sta qn                  /* gbase mod 5 */
    lda gbase
    sta qi
    lda #2
    sta rcol
@loop:
    lda qi
    cmp tick
    beq :+
    bcs @out
:   lda qn
    bne @skip
    lda qi
    ldy rcol
    jsr put_dec_left
@skip:
    inc qi
    inc qn
    lda qn
    cmp #5
    bne :+
    lda #0
    sta qn
:   inc rcol
    lda rcol
    cmp #2+GANTT_COLS
    bne @loop
@out:
    lda #20
    jmp line_out

/* Linha 25: modo atual e falhas detectadas */
rs_status:
    jsr line_clear
    lda mode
    cmp #MODE_PAUSE
    bne :+
    PRINT 1, str_paused
    jmp @faults
:   cmp #MODE_STEP
    bne :+
    PRINT 1, str_step
    jmp @faults
:   PRINT 1, str_running
@faults:
    lda fault_any
    beq @out
    PRINT 20, str_faults
    lda fault_any
    ldy #27
    jsr put_dec3
@out:
    lda #25
    jmp line_out
