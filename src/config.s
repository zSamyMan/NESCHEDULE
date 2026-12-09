/*
    Tela de configuração: tratamento do controle e cenários pré-definidos.
    Linhas do cursor: 0 processos, 1 quantum, 2 velocidade, 3 a 8 processos P1 a P6.
*/

config_frame:
    lda pressed
    bne :+
    rts
:   and #BTN_START
    beq :+
    jmp start_run
:   lda pressed
    and #BTN_SELECT
    beq :+
    inc preset_idx
    lda preset_idx
    cmp #NUM_PRESETS
    bcc @load
    lda #0
    sta preset_idx
@load:
    jmp load_preset
:   lda pressed
    and #BTN_UP
    beq :+
    lda cursor
    beq :+
    dec cursor
:   lda pressed
    and #BTN_DOWN
    beq :+
    jsr cursor_max
    cmp cursor
    beq :+
    bcc :+
    inc cursor
:   lda pressed
    and #BTN_LEFT
    beq :+
    lda #0
    sta field
:   lda pressed
    and #BTN_RIGHT
    beq :+
    lda #1
    sta field
:   lda pressed
    and #BTN_A
    beq :+
    lda #1
    jsr cfg_change
:   lda pressed
    and #BTN_B
    beq :+
    lda #$FF
    jsr cfg_change
:   rts

/* Última linha válida do cursor */
cursor_max:
    lda nproc
    clc
    adc #2
    rts

/* Soma A (1 ou -1) ao campo sob o cursor, respeitando os limites */
cfg_change:
    sta tmp
    lda cursor
    bne @quantum
    lda #1
    sta tmp2
    lda #MAX_PROC
    sta tmp3
    lda nproc
    jsr clamp_add
    sta nproc
    jsr cursor_max          /* Menos processos pode deixar o cursor fora da lista */
    cmp cursor
    bcs :+
    sta cursor
:   rts
@quantum:
    cmp #1
    bne @speed
    lda #1
    sta tmp2
    lda #MAX_QUANTUM
    sta tmp3
    lda quantum
    jsr clamp_add
    sta quantum
    rts
@speed:
    cmp #2
    bne @process
    lda #0
    sta tmp2
    lda #NUM_SPEEDS-1
    sta tmp3
    lda speed_idx
    jsr clamp_add
    sta speed_idx
    rts
@process:
    sec
    sbc #3
    tax
    lda field
    bne @burst
    lda #0
    sta tmp2
    lda #MAX_ARRIVAL
    sta tmp3
    lda pcb_arrival,x
    jsr clamp_add
    sta pcb_arrival,x
    rts
@burst:
    lda #1
    sta tmp2
    lda #MAX_BURST
    sta tmp3
    lda pcb_burst,x
    jsr clamp_add
    sta pcb_burst,x
    rts

/* A + tmp limitado ao intervalo [tmp2, tmp3]. Preserva X */
clamp_add:
    clc
    adc tmp
    bmi @min                /* Passou de 0 para baixo */
    cmp tmp2
    bcc @min
    cmp tmp3
    beq @ok
    bcs @max
@ok:
    rts
@min:
    lda tmp2
    rts
@max:
    lda tmp3
    rts

/* Carrega o cenário preset_idx */
load_preset:
    ldx preset_idx
    lda preset_nproc,x
    sta nproc
    lda preset_quantum,x
    sta quantum
    lda preset_offset,x
    tay
    ldx #0
@loop:
    lda preset_arrival,y
    sta pcb_arrival,x
    lda preset_burst,y
    sta pcb_burst,x
    iny
    inx
    cpx #MAX_PROC
    bne @loop
    lda #0
    sta cursor
    sta field
    rts
