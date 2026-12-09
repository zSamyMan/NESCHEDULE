/*
    Rotinas de vídeo.
    O texto é montado linha a linha em linebuf e enviado de duas formas:
    direto para a PPU com a renderização desligada (redesenho completo)
    ou pelo buffer vbuf, descarregado pela NMI no vblank seguinte.
    Formato de vbuf: endereço alto, endereço baixo, tamanho, bytes. Termina com 0.
*/

/* Descarrega vbuf na PPU e reaplica scroll, PPUCTRL e PPUMASK */
ppu_flush:
    bit PPUSTATUS
    ldx #0
@entry:
    lda vbuf,x
    beq @end
    sta PPUADDR
    lda vbuf+1,x
    sta PPUADDR
    ldy vbuf+2,x
    inx
    inx
    inx
@copy:
    lda vbuf,x
    sta PPUDATA
    inx
    dey
    bne @copy
    jmp @entry
@end:
    lda #0
    sta vbuf
    sta vbuf_len
    sta PPUSCROLL
    sta PPUSCROLL
    lda ppu_ctrl
    sta PPUCTRL
    lda ppu_mask
    sta PPUMASK
    rts

load_palette:
    bit PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #0
:   lda palette,x
    sta PPUDATA
    inx
    cpx #32
    bne :-
    rts

/* Preenche a nametable 0 com espaços e define os atributos. Renderização desligada */
nt_clear:
    bit PPUSTATUS
    lda #$20
    sta PPUADDR
    lda #$00
    sta PPUADDR
    lda #' '
    ldx #4
    ldy #0
:   sta PPUDATA
    iny
    bne :-
    dex
    bne :-

    /* Linhas 0 a 3 com a paleta 1 (título), demais com a paleta 0 */
    lda #$23
    sta PPUADDR
    lda #$C0
    sta PPUADDR
    lda #$55
    ldx #8
:   sta PPUDATA
    dex
    bne :-
    lda #0
    ldx #56
:   sta PPUDATA
    dex
    bne :-
    rts

/* Redesenha por completo a tela pedida em screen_req */
draw_screen:
    lda #0
    sta PPUMASK
    lda screen_req
    sta screen_cur
    lda #SCREEN_NONE
    sta screen_req
    lda #0
    sta vbuf_len
    sta vbuf
    sta slot
    lda #1
    sta out_direct
    jsr nt_clear
    lda screen_cur
    cmp #SCREEN_CONFIG
    bne :+
    jsr config_draw
    jmp @end
:   cmp #SCREEN_RUN
    bne :+
    jsr run_draw
    jmp @end
:   jsr results_draw
@end:
    lda #0
    sta out_direct
    rts

/* Atualização incremental: duas fatias da tela por frame */
ui_update:
    jsr ui_one
ui_one:
    lda screen_cur
    cmp #SCREEN_CONFIG
    beq @config
    cmp #SCREEN_RUN
    beq @run
    rts
@config:
    lda #CONFIG_SLOTS
    sta slot_max
    lda slot
    jsr config_slot
    jmp @advance
@run:
    lda #RUN_SLOTS
    sta slot_max
    lda slot
    jsr run_slot
@advance:
    inc slot
    lda slot
    cmp slot_max
    bcc :+
    lda #0
    sta slot
:   rts

/* Endereço da linha A da nametable 0 em ptr */
row_addr:
    pha
    lsr
    lsr
    lsr
    ora #$20
    sta ptr+1
    pla
    and #$07
    asl
    asl
    asl
    asl
    asl
    sta ptr
    rts

line_clear:
    lda #' '
    ldy #31
:   sta linebuf,y
    dey
    bpl :-
    rts

/* Envia linebuf para a linha A da tela. Altera X e Y */
line_out:
    jsr row_addr
    lda out_direct
    bne line_to_ppu
line_to_vbuf:
    ldx vbuf_len
    cpx #VBUF_LIMIT
    bcs @full
    lda ptr+1
    sta vbuf,x
    inx
    lda ptr
    sta vbuf,x
    inx
    lda #32
    sta vbuf,x
    inx
    ldy #0
:   lda linebuf,y
    sta vbuf,x
    inx
    iny
    cpy #32
    bne :-
    lda #0
    sta vbuf,x
    stx vbuf_len
@full:
    rts
line_to_ppu:
    bit PPUSTATUS
    lda ptr+1
    sta PPUADDR
    lda ptr
    sta PPUADDR
    ldy #0
:   lda linebuf,y
    sta PPUDATA
    iny
    cpy #32
    bne :-
    rts

/* Copia a string em sptr para linebuf a partir da coluna Y. Altera X */
put_str:
    tya
    tax
    ldy #0
:   lda (sptr),y
    beq :+
    sta linebuf,x
    inx
    iny
    bne :-
:   rts

/* Escreve "P" seguido de PID+1 na coluna Y. Preserva X */
put_pid:
    pha
    lda #'P'
    sta linebuf,y
    iny
    pla
    clc
    adc #'1'
    sta linebuf,y
    iny
    rts

/* Valor A em decimal com 3 dígitos alinhados à direita na coluna Y. Preserva X */
put_dec3:
    sta tmp
    lda #0
    sta lead
    lda #100
    jsr dec_digit
    jmp put_dec_tail

/* Valor A (menor que 100) com 2 dígitos alinhados à direita. Preserva X */
put_dec2:
    sta tmp
    lda #0
    sta lead
put_dec_tail:
    lda #10
    jsr dec_digit
    lda tmp
    ora #'0'
    sta linebuf,y
    iny
    rts

/* Valor A em decimal alinhado à esquerda na coluna Y */
put_dec_left:
    pha
    lda #1
    sta lalign
    pla
    jsr put_dec3
    lda #0
    sta lalign
    rts

/* Extrai de tmp o dígito de peso A e o escreve, ou um espaço se for zero à esquerda */
dec_digit:
    sta divisor
    lda #0
    sta digit
    lda tmp
:   cmp divisor
    bcc :+
    sbc divisor
    inc digit
    jmp :-
:   sta tmp
    lda digit
    ora lead
    beq @blank
    lda digit
    ora #'0'
    sta linebuf,y
    iny
    lda #1
    sta lead
    rts
@blank:
    lda lalign
    bne :+
    lda #' '
    sta linebuf,y
    iny
:   rts

/* Valor A em hexadecimal com 2 dígitos na coluna Y. Preserva X */
put_hex2:
    pha
    lsr
    lsr
    lsr
    lsr
    jsr @nibble
    pla
    and #$0F
@nibble:
    cmp #10
    bcc :+
    adc #6                  /* Carry ligado soma 7 e pula para 'A' */
:   adc #'0'
    sta linebuf,y
    iny
    rts

/* Tile do gráfico de Gantt para o contexto em A */
gantt_tile:
    cmp #IDLE_PID
    bne :+
    lda #TILE_GANTT_IDLE
    rts
:   clc
    adc #TILE_GANTT_P1
    rts
