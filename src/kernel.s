/*
    Kernel: handler da NMI, troca de contexto e máquina de modos.

    A NMI do vblank é a interrupção de timer do sistema.
    Toda NMI salva o contexto de quem estava na CPU, executa o kernel
    na pilha própria e restaura o contexto escolhido.
*/

nmi:
    /* O hardware já empilhou PC e P. Completa o contexto com A, X e Y */
    pha
    txa
    pha
    tya
    pha

    /* Reentrância: o kernel ainda não terminou o frame anterior */
    lda in_kernel
    bne @reenter
    lda #1
    sta in_kernel

    /* Salva o SP no PCB de quem foi interrompido */
    tsx
    txa
    ldx run_ctx
    sta pcb_sp,x

    /* Troca para a pilha do kernel */
    ldx #KERNEL_SP
    txs

    jsr ppu_flush           /* Precisa ocorrer dentro do vblank */
    jsr input_read
    jsr rng_next            /* A semente depende de quando o usuário aperta os botões */
    jsr kernel_frame

    /* Só há processo na CPU em RUN e STEP. Nos outros modos roda o IDLE */
    ldx current
    lda mode
    cmp #MODE_RUN
    beq @dispatch
    cmp #MODE_STEP
    beq @dispatch
    ldx #IDLE_PID
@dispatch:
    stx run_ctx
    lda pcb_sp,x
    tax
    txs                     /* A partir daqui a pilha é a do processo escolhido */

    lda #0
    sta in_kernel

@reenter:
    pla
    tay
    pla
    tax
    pla
    rti

/*
    Monta na fatia de pilha do processo X um frame idêntico ao de uma interrupção,
    para que o primeiro despacho use o mesmo caminho de restauração.
    Ordem a partir do topo: PCH, PCL, P, A, X, Y.
*/
build_context:
    ldy slice_top,x
    lda #>worker
    sta $0100,y
    dey
    lda #<worker
    sta $0100,y
    dey
    lda #$20                /* P inicial */
    sta $0100,y
    dey
    lda #0                  /* A */
    sta $0100,y
    dey
    txa                     /* X carrega o PID */
    sta $0100,y
    dey
    txa                     /* Y */
    sta $0100,y
    dey
    tya
    sta pcb_sp,x
    rts

/* Executa a lógica do modo atual e depois atualiza a tela */
kernel_frame:
    lda mode
    cmp #MODE_CONFIG
    bne :+
    jsr config_frame
    jmp @ui
:   cmp #MODE_PAUSE
    bne :+
    jsr pause_frame
    jmp @ui
:   cmp #MODE_DONE
    bne :+
    jsr done_frame
    jmp @ui
:   jsr run_frame
@ui:
    lda screen_req
    beq :+
    jmp draw_screen
:   jmp ui_update

/* RUN e STEP: conta frames e dispara o tick do escalonador */
run_frame:
    lda pressed
    and #BTN_SELECT
    beq :+
    jmp go_config
:   lda pressed
    and #BTN_START
    beq :+
    lda #MODE_PAUSE
    sta mode
    rts
:   inc frame_ctr
    ldx speed_idx
    lda frame_ctr
    cmp speed_table,x
    bcc @done
    lda #0
    sta frame_ctr
    jsr schedule_tick
    lda mode
    cmp #MODE_STEP
    bne @done
    lda #MODE_PAUSE
    sta mode
@done:
    rts

/* PAUSE: Start retoma, A executa um tick, Select volta ao menu */
pause_frame:
    lda pressed
    and #BTN_SELECT
    beq :+
    jmp go_config
:   lda pressed
    and #BTN_START
    beq :+
    lda #MODE_RUN
    sta mode
    rts
:   lda pressed
    and #BTN_A
    beq :+
    lda #0
    sta frame_ctr
    lda #MODE_STEP
    sta mode
:   rts

/* DONE: Select ou Start volta ao menu */
done_frame:
    lda pressed
    and #(BTN_SELECT | BTN_START)
    beq :+
    jmp go_config
:   rts

go_config:
    lda #MODE_CONFIG
    sta mode
    lda #IDLE_PID
    sta current
    lda #SCREEN_CONFIG
    sta screen_req
    rts

/* Inicializa os PCBs, monta os contextos e faz o primeiro despacho */
start_run:
    ldx #0
@loop:
    cpx nproc
    bcs @unused
    lda #ST_NEW
    sta pcb_state,x
    lda pcb_burst,x
    sta pcb_remain,x
    lda #$FF
    sta pcb_start,x
    lda #0
    sta pcb_finish,x
    sta pcb_wait,x
    sta pcb_cnt_lo,x
    sta pcb_cnt_hi,x
    sta pcb_fault,x
    jsr build_context
    jmp @next
@unused:
    lda #ST_UNUSED
    sta pcb_state,x
@next:
    inx
    cpx #MAX_PROC
    bne @loop

    lda #0
    sta tick
    sta switches
    sta done_count
    sta q_head
    sta q_tail
    sta q_count
    sta frame_ctr
    sta fault_any
    lda #IDLE_PID
    sta current
    sta prev_ctx
    lda #MODE_RUN
    sta mode
    lda #SCREEN_RUN
    sta screen_req

    jsr admit_arrivals
    jmp dispatch
