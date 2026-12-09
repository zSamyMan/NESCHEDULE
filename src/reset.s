/*
    Inicialização do hardware.
    Ao final, o código de reset passa a ser o processo IDLE,
    com pilha própria, e a NMI assume o controle do sistema.
*/

reset:
    sei
    cld
    ldx #$40
    stx APU_FRAME           /* Desliga a IRQ do frame counter */
    ldx #KERNEL_SP
    txs
    inx
    stx PPUCTRL             /* NMI desligada */
    stx PPUMASK             /* Renderização desligada */
    stx DMC_FREQ            /* IRQ do DMC desligada */

    bit PPUSTATUS
@vblank1:
    bit PPUSTATUS
    bpl @vblank1

    /* Zera toda a RAM, inclusive a página da pilha */
    lda #0
    tax
@clear:
    sta $0000,x
    sta $0100,x
    sta $0200,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne @clear

@vblank2:
    bit PPUSTATUS
    bpl @vblank2

    jsr load_palette
    jsr sound_init

    lda #$E1                /* Semente inicial, nunca pode ser zero */
    sta rng
    lda #$AC
    sta rng+1

    lda #DEFAULT_SPEED
    sta speed_idx
    lda #0
    sta preset_idx
    jsr load_preset

    lda #MODE_CONFIG
    sta mode
    lda #SCREEN_CONFIG
    sta screen_req
    jsr draw_screen

    lda #$80                /* NMI no vblank, fundo na pattern table 0 */
    sta ppu_ctrl
    lda #$0A                /* Fundo visível, inclusive na coluna da esquerda */
    sta ppu_mask

    lda #IDLE_PID
    sta current
    sta prev_ctx
    sta run_ctx

    /* Daqui em diante este fluxo é o IDLE, rodando na própria fatia de pilha */
    ldx #IDLE_SP
    txs
    bit PPUSTATUS
    lda ppu_ctrl
    sta PPUCTRL
    jmp idle_loop
