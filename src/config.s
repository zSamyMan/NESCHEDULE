/*
    Tela de configuração: tratamento do controle e cenários pré-definidos.
    Linhas do cursor: 0 processos, 1 quantum, 2 velocidade, 3 a 8 processos P1 a P6,
    9 cenário. As linhas de processos além de nproc são puladas.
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
    jsr cursor_up
:   lda pressed
    and #BTN_DOWN
    beq :+
    jsr cursor_down
:   lda pressed
    and #BTN_LEFT
    beq :+
    lda #0
    jsr horizontal
:   lda pressed
    and #BTN_RIGHT
    beq :+
    lda #1
    jsr horizontal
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

/* Última linha de processo visível */
cursor_max:
    lda nproc
    clc
    adc #2
    rts

cursor_up:
    lda cursor
    beq @done
    cmp #CURSOR_PRESET
    bne :+
    jsr cursor_max          /* Do cenário para o último processo */
    sta cursor
    rts
:   dec cursor
@done:
    rts

cursor_down:
    lda cursor
    cmp #CURSOR_PRESET
    beq @done
    jsr cursor_max
    cmp cursor
    bne :+
    lda #CURSOR_PRESET      /* Do último processo para o cenário */
    sta cursor
    rts
:   inc cursor
@done:
    rts

/* Esquerda (A = 0) ou direita (A = 1). Troca o campo, ou o cenário na linha PRESET */
horizontal:
    ldx cursor
    cpx #CURSOR_PRESET
    beq :+
    sta field
    rts
:   cmp #0
    bne @next
    dec preset_idx
    bpl @load
    lda #NUM_PRESETS-1
    sta preset_idx
    jmp load_preset
@next:
    inc preset_idx
    lda preset_idx
    cmp #NUM_PRESETS
    bcc @load
    lda #0
    sta preset_idx
@load:
    jmp load_preset

/* Mantém o cursor numa linha existente depois que nproc diminui */
fix_cursor:
    lda cursor
    cmp #CURSOR_PRESET
    beq :+
    jsr cursor_max
    cmp cursor
    bcs :+
    sta cursor
:   rts

/* Soma A (1 ou -1) ao campo sob o cursor, respeitando os limites */
cfg_change:
    sta tmp
    lda cursor
    cmp #CURSOR_PRESET
    bne :+
    lda tmp                 /* Na linha PRESET, A recarrega o cenário e B não faz nada */
    bmi @done
    jmp load_preset
:   lda cursor
    bne @quantum
    lda #1
    sta tmp2
    lda #MAX_PROC
    sta tmp3
    lda nproc
    jsr clamp_add
    sta nproc
    jmp fix_cursor          /* Menos processos pode deixar o cursor fora da lista */
@done:
    rts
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
    cpx #PRESET_RANDOM
    bne :+
    jmp randomize
:   lda preset_nproc,x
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
    jmp fix_cursor

/*
    Sorteia chegada (0 a 15) e burst (1 a 15) dos 6 processos.
    Número de processos e quantum ficam como estão.
*/
randomize:
    ldx #0
@loop:
    jsr rng_byte
    and #RANDOM_MAX_ARRIVAL
    sta pcb_arrival,x
@burst:
    jsr rng_byte
    and #$0F
    beq @burst              /* Burst zero é inválido: sorteia de novo */
    sta pcb_burst,x
    inx
    cpx #MAX_PROC
    bne @loop
    rts
