/* Tela de configuração */

config_draw:
    jsr line_clear
    PRINT 4, str_title
    lda #2
    jsr line_out

    jsr line_clear
    PRINT 4, s_pid
    PRINT 11, s_arrival
    PRINT 20, s_burst
    lda #9
    jsr line_out

    jsr line_clear
    PRINT 2, str_help1
    lda #22
    jsr line_out
    jsr line_clear
    PRINT 2, str_help2
    lda #23
    jsr line_out
    jsr line_clear
    PRINT 2, str_help3
    lda #24
    jsr line_out
    jsr line_clear
    PRINT 2, str_help4
    lda #25
    jsr line_out
    jsr line_clear
    PRINT 2, str_help5
    lda #26
    jsr line_out

    lda #0
    sta draw_i
:   lda draw_i
    jsr config_slot
    inc draw_i
    lda draw_i
    cmp #CONFIG_SLOTS
    bne :-
    rts

/* Desenha a fatia A da tela de configuração */
config_slot:
    sta cur_slot
    asl
    tax
    lda config_slot_table+1,x
    pha
    lda config_slot_table,x
    pha
    rts

config_slot_table:
    .addr cs_nproc-1, cs_quantum-1, cs_speed-1
    .addr cs_proc-1, cs_proc-1, cs_proc-1, cs_proc-1, cs_proc-1, cs_proc-1
    .addr cs_preset-1

/* Marca o cursor na coluna 13 se a fatia atual estiver selecionada */
cs_cursor:
    lda cursor
    cmp cur_slot
    bne :+
    lda #'>'
    sta linebuf+13
:   rts

cs_nproc:
    jsr line_clear
    PRINT 2, str_processes
    lda nproc
    ldy #15
    jsr put_dec2
    jsr cs_cursor
    lda #5
    jmp line_out

cs_quantum:
    jsr line_clear
    PRINT 2, str_quantum
    lda quantum
    ldy #15
    jsr put_dec2
    jsr cs_cursor
    lda #6
    jmp line_out

cs_speed:
    jsr line_clear
    PRINT 2, str_speed
    ldx speed_idx
    lda speed_table,x
    ldy #15
    jsr put_dec2
    PRINT 18, str_frames
    jsr cs_cursor
    lda #7
    jmp line_out

cs_proc:
    jsr line_clear
    lda cur_slot
    sec
    sbc #3
    sta pid
    cmp nproc
    bcs @out
    ldy #4
    jsr put_pid
    ldx pid
    lda pcb_arrival,x
    ldy #14
    jsr put_dec2
    ldx pid
    lda pcb_burst,x
    ldy #22
    jsr put_dec2
    lda cursor
    cmp cur_slot
    bne @out
    ldx #12
    lda field
    beq :+
    ldx #20
:   lda #'>'
    sta linebuf,x
@out:
    lda pid
    clc
    adc #10
    jmp line_out

cs_preset:
    jsr line_clear
    PRINT 2, str_preset
    jsr cs_cursor
    lda preset_idx
    asl
    tax
    lda preset_names,x
    sta sptr
    lda preset_names+1,x
    sta sptr+1
    ldy #15
    jsr put_str
    lda #18
    jmp line_out
