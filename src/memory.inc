/*
    Mapa de RAM
    $0000-$00FF  variáveis do kernel (zero page)
    $0100-$01BF  pilhas de P1 a P6, 32 bytes cada
    $01C0-$01DF  pilha do IDLE
    $01E0-$01FF  pilha do kernel
    $0300-$03FF  PCBs e fila de prontos
    $0400-$04FF  histórico do gráfico de Gantt
    $0500-$07FF  buffer de linha e buffer de VRAM
*/

.segment "ZEROPAGE"

/* Estado do kernel */
mode:        .res 1
screen_req:  .res 1         /* Tela a redesenhar por completo, ou SCREEN_NONE */
screen_cur:  .res 1
in_kernel:   .res 1         /* Diferente de zero enquanto a NMI está ativa */
run_ctx:     .res 1         /* Contexto que estava na CPU quando a NMI ocorreu */
frame_ctr:   .res 1

/* Escalonador */
current:     .res 1         /* Processo RUNNING ou IDLE_PID */
prev_ctx:    .res 1
tick:        .res 1
quantum:     .res 1
q_left:      .res 1
nproc:       .res 1
speed_idx:   .res 1
switches:    .res 1
done_count:  .res 1
q_head:      .res 1
q_tail:      .res 1
q_count:     .res 1
fault_any:   .res 1

/* Controle */
buttons:     .res 1
buttons_old: .res 1
pressed:     .res 1

/* Configuração */
cursor:      .res 1
field:       .res 1         /* 0 chegada, 1 burst */
preset_idx:  .res 1

/* Vídeo */
ppu_ctrl:    .res 1
ppu_mask:    .res 1
vbuf_len:    .res 1
out_direct:  .res 1         /* 1 escreve direto na PPU, 0 usa o buffer de vblank */
slot:        .res 1
slot_max:    .res 1
cur_slot:    .res 1
draw_i:      .res 1
row:         .res 1
pid:         .res 1
gbase:       .res 1
qi:          .res 1
qn:          .res 1
rcol:        .res 1

/* Temporários e aritmética */
ptr:         .res 2
sptr:        .res 2
tmp:         .res 1
tmp2:        .res 1
tmp3:        .res 1
digit:       .res 1
lead:        .res 1
lalign:      .res 1
divisor:     .res 1
num:         .res 2
rng:         .res 2         /* Estado do gerador pseudoaleatório */
sum_tat:     .res 2
sum_wait:    .res 2
sum_resp:    .res 2

.segment "BSS"

/* PCBs em forma de vetores indexados pelo PID */
pcb_state:   .res 8
pcb_sp:      .res 8         /* Inclui a entrada do IDLE */
pcb_arrival: .res 8
pcb_burst:   .res 8
pcb_remain:  .res 8
pcb_start:   .res 8         /* Primeiro despacho, $FF se ainda não executou */
pcb_finish:  .res 8
pcb_wait:    .res 8
pcb_cnt_lo:  .res 8         /* Contador de trabalho escrito pelo próprio processo */
pcb_cnt_hi:  .res 8
pcb_fault:   .res 8
proc_tmp:    .res 8         /* Área privada de cada processo */
ready_queue: .res 8

.segment "GANTT"
gantt:       .res 256

.segment "BSS2"
linebuf:     .res 32
vbuf:        .res 160
