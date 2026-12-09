/*
    Escalonador Round Robin.
    Convenção: processos que chegam no mesmo tick em que outro é
    preemptado entram na fila antes do preemptado.
*/

/* Insere o processo X no fim da fila de prontos. Preserva X */
enqueue:
    ldy q_tail
    txa
    sta ready_queue,y
    iny
    cpy #MAX_PROC
    bne :+
    ldy #0
:   sty q_tail
    inc q_count
    rts

/* Retira o primeiro processo da fila de prontos e o devolve em X */
dequeue:
    ldy q_head
    ldx ready_queue,y
    iny
    cpy #MAX_PROC
    bne :+
    ldy #0
:   sty q_head
    dec q_count
    rts

/* Move para READY todo processo NEW cuja chegada é o tick atual, em ordem de PID */
admit_arrivals:
    ldx #0
@loop:
    cpx nproc
    bcs @done
    lda pcb_state,x
    cmp #ST_NEW
    bne @next
    lda pcb_arrival,x
    cmp tick
    bne @next
    lda #ST_READY
    sta pcb_state,x
    jsr enqueue
@next:
    inx
    jmp @loop
@done:
    rts

/*
    Escolhe quem ocupa a CPU caso ela esteja livre e registra a troca de contexto.
    Uma troca é contada, com bipe, sempre que um processo diferente do anterior
    assume a CPU. Entrar no IDLE não conta.
*/
dispatch:
    lda current
    cmp #IDLE_PID
    bne @check_switch
    lda q_count
    beq @check_done

    jsr dequeue
    stx current
    lda #ST_RUN
    sta pcb_state,x
    lda quantum
    sta q_left
    lda pcb_start,x
    cmp #$FF
    bne @check_switch
    lda tick
    sta pcb_start,x
    jmp @check_switch

@check_done:
    lda done_count
    cmp nproc
    bne @check_switch
    lda #MODE_DONE
    sta mode
    lda #SCREEN_RESULTS
    sta screen_req
    rts

@check_switch:
    lda current
    cmp prev_ctx
    beq @done
    cmp #IDLE_PID
    beq @done
    inc switches
    tax
    jsr beep
@done:
    rts

/* Um tick do relógio do escalonador */
schedule_tick:
    lda current
    sta prev_ctx

    /* 1. Cobra uma unidade de tempo de quem estava executando */
    ldy tick
    ldx current
    txa
    sta gantt,y
    cpx #IDLE_PID
    beq @wait
    dec pcb_remain,x
    dec q_left

    /* 2. Processos prontos acumulam espera */
@wait:
    ldx #0
@wait_loop:
    cpx nproc
    bcs @advance
    lda pcb_state,x
    cmp #ST_READY
    bne :+
    inc pcb_wait,x
:   inx
    jmp @wait_loop

    /* 3 e 4. Avança o relógio e admite as chegadas */
@advance:
    inc tick
    jsr admit_arrivals

    /* 5. Término ou fim do quantum */
    ldx current
    cpx #IDLE_PID
    beq @dispatch
    lda pcb_remain,x
    bne @not_finished
    lda #ST_DONE
    sta pcb_state,x
    lda tick
    sta pcb_finish,x
    inc done_count
    lda #IDLE_PID
    sta current
    jmp @dispatch
@not_finished:
    lda q_left
    bne @dispatch
    lda q_count
    beq @reload
    lda #ST_READY           /* Preempção: volta para o fim da fila */
    sta pcb_state,x
    jsr enqueue
    lda #IDLE_PID
    sta current
    jmp @dispatch
@reload:
    lda quantum             /* Fila vazia: continua com novo quantum */
    sta q_left

    /* 6 e 7. Despacho */
@dispatch:
    jmp dispatch
