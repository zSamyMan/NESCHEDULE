/* Constantes de hardware e do kernel */

/* PPU */
PPUCTRL     = $2000
PPUMASK     = $2001
PPUSTATUS   = $2002
PPUSCROLL   = $2005
PPUADDR     = $2006
PPUDATA     = $2007

/* APU e E/S */
SQ1_VOL     = $4000
SQ1_SWEEP   = $4001
SQ1_LO      = $4002
SQ1_HI      = $4003
DMC_FREQ    = $4010
APU_STATUS  = $4015
JOY1        = $4016
APU_FRAME   = $4017

/* Botões na ordem em que o controle é lido */
BTN_A       = $80
BTN_B       = $40
BTN_SELECT  = $20
BTN_START   = $10
BTN_UP      = $08
BTN_DOWN    = $04
BTN_LEFT    = $02
BTN_RIGHT   = $01

/* Processos e contextos */
MAX_PROC    = 6             /* PIDs 0 a 5, exibidos como P1 a P6 */
IDLE_PID    = 6             /* Contexto do processo ocioso */
NUM_CTX     = 7             /* 6 processos + IDLE */
SLICE_SIZE  = 32            /* Bytes de pilha por contexto */
IDLE_SP     = $DF           /* Topo da fatia do IDLE */
KERNEL_SP   = $FF           /* Topo da fatia do kernel ($01E0-$01FF) */

/* Estados do PCB */
ST_NEW      = 0
ST_READY    = 1
ST_RUN      = 2
ST_DONE     = 3
ST_UNUSED   = 4
ST_FAULT    = 5             /* Apenas para exibição */

/* Modos do kernel */
MODE_CONFIG = 0
MODE_RUN    = 1
MODE_STEP   = 2             /* Executa até o próximo tick e pausa */
MODE_PAUSE  = 3
MODE_DONE   = 4

/* Telas */
SCREEN_NONE    = 0
SCREEN_CONFIG  = 1
SCREEN_RUN     = 2
SCREEN_RESULTS = 3

/* Tiles */
TILE_GANTT_IDLE = $80
TILE_GANTT_P1   = $81
GANTT_COLS      = 28

/* Limites da configuração */
MAX_ARRIVAL   = 30
MAX_BURST     = 15
MAX_QUANTUM   = 8
NUM_SPEEDS    = 7
DEFAULT_SPEED = 5           /* 30 frames por tick */
NUM_PRESETS   = 5
PRESET_RANDOM = 4           /* Último cenário: chegadas e bursts sorteados */
RANDOM_MAX_ARRIVAL = 15     /* Máscara da chegada sorteada (0 a 15) */
CURSOR_PRESET = 9           /* Linha do cursor sobre o cenário */

/* Fatias de tela atualizadas por frame */
CONFIG_SLOTS  = 10
RUN_SLOTS     = 12

/* Limite do buffer de VRAM antes de recusar novas linhas */
VBUF_LIMIT    = 100

/* Escreve a string terminada em zero str no buffer de linha a partir da coluna col */
.macro PRINT col, str
    lda #<str
    sta sptr
    lda #>str
    sta sptr+1
    ldy #col
    jsr put_str
.endmacro
