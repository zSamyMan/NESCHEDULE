/*
    Código dos processos.
    Os 6 processos executam o mesmo código, cada um com registradores e pilha próprios.
    X guarda o PID durante toda a vida do processo.
*/

/* Faixa de cada contexto dentro da página $0100 */
slice_base:
    .byte $00, $20, $40, $60, $80, $A0, $C0
slice_top:
    .byte $1F, $3F, $5F, $7F, $9F, $BF, $DF

/* Laço de trabalho: incrementa o contador do próprio processo e verifica o contexto */
worker:
    inc pcb_cnt_lo,x
    bne :+
    inc pcb_cnt_hi,x
:   jsr stack_test
    jmp worker

/*
    Autoverificação do contexto.
    Detecta se a troca de contexto corrompeu X, Y, a pilha ou o SP.
    Em caso de falha marca pcb_fault e incrementa fault_any.
*/
stack_test:
    txa
    tay                     /* Y recebe uma cópia do PID */
    eor #$A5
    pha                     /* Padrão dependente do PID */
    jsr stack_inner
    pla
    eor #$A5
    sta proc_tmp,x          /* Deve ser o PID */
    txa
    cmp proc_tmp,x
    bne @fault
    tya
    cmp proc_tmp,x
    bne @fault

    /* O SP precisa estar dentro da fatia do processo */
    tsx
    txa
    and #$E0
    cmp slice_base,y
    bne @fault
    tya
    tax
    rts
@fault:
    lda #1
    sta pcb_fault,y
    inc fault_any
    tya
    tax
    rts

/* Chamada aninhada que também usa a pilha */
stack_inner:
    tya
    eor #$5A
    pha
    pla
    eor #$5A
    sta proc_tmp,y
    tya
    cmp proc_tmp,y
    beq :+
    lda #1
    sta pcb_fault,y
    inc fault_any
:   rts

/* Processo ocioso: executa quando nenhum processo está pronto */
idle_loop:
    jmp idle_loop
