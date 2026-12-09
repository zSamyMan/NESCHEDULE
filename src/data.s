/* Dados somente leitura: paleta, tabelas, cenários e textos */

.segment "RODATA"

/* Fundo preto. Paleta 0: branco, azul, laranja. Paleta 1: amarelo no título */
palette:
    .byte $0F, $30, $12, $27
    .byte $0F, $28, $12, $27
    .byte $0F, $30, $12, $27
    .byte $0F, $30, $12, $27
    .byte $0F, $30, $12, $27
    .byte $0F, $30, $12, $27
    .byte $0F, $30, $12, $27
    .byte $0F, $30, $12, $27

/* Frames por tick */
speed_table:
    .byte 1, 2, 4, 8, 15, 30, 60

/*
    Cenários pré-definidos
    1 CLASSIC        chegadas escalonadas, quantum 2
    2 SAME ARRIVAL   todos chegam no tick 0, quantum 3
    3 IDLE GAPS      intervalos com a CPU ociosa, quantum 2
    4 SIX PROCESSES  carga máxima, quantum 4
    5 RANDOM         chegadas e bursts sorteados, mantém processos e quantum (sem tabela)
    As entradas além de nproc são usadas se o número de processos for aumentado.
*/
preset_nproc:
    .byte 5, 4, 4, 6
preset_quantum:
    .byte 2, 3, 2, 4
preset_offset:
    .byte 0, 6, 12, 18
preset_arrival:
    .byte 0, 1, 2, 3, 4, 5
    .byte 0, 0, 0, 0, 0, 0
    .byte 0, 6, 7, 15, 16, 17
    .byte 0, 1, 2, 3, 5, 8
preset_burst:
    .byte 5, 3, 1, 2, 3, 2
    .byte 8, 4, 9, 5, 3, 2
    .byte 3, 4, 2, 3, 2, 2
    .byte 6, 2, 8, 3, 5, 4

preset_names:
    .addr str_preset1, str_preset2, str_preset3, str_preset4, str_preset5
str_preset1: .asciiz "CLASSIC"
str_preset2: .asciiz "SAME ARRIVAL"
str_preset3: .asciiz "IDLE GAPS"
str_preset4: .asciiz "SIX PROCESSES"
str_preset5: .asciiz "RANDOM"

/* Nomes dos estados, na ordem das constantes ST_ */
state_names:
    .addr str_st_new, str_st_ready, str_st_run, str_st_done, str_st_unused, str_st_fault
str_st_new:    .asciiz "NEW"
str_st_ready:  .asciiz "READY"
str_st_run:    .asciiz "RUN"
str_st_done:   .asciiz "DONE"
str_st_unused: .asciiz ""
str_st_fault:  .asciiz "FAULT"

/* Textos comuns */
str_title:         .asciiz "NESCHEDULE - ROUND ROBIN"
str_quantum:       .asciiz "QUANTUM"
str_gantt:         .asciiz "GANTT CHART"
str_faults:        .asciiz "FAULTS"
s_pid:             .asciiz "PID"
s_arr:             .asciiz "ARR"
s_bst:             .asciiz "BST"

/* Configuração */
str_processes:     .asciiz "PROCESSES"
str_speed:         .asciiz "SPEED"
str_frames:        .asciiz "FRAMES/TICK"
str_preset:        .asciiz "PRESET"
s_arrival:         .asciiz "ARRIVAL"
s_burst:           .asciiz "BURST"
str_help1:         .asciiz "UP/DOWN     SELECT LINE"
str_help2:         .asciiz "LEFT/RIGHT  FIELD OR PRESET"
str_help3:         .asciiz "A/B         +1/-1"
str_help4:         .asciiz "A ON PRESET RELOADS/REROLLS"
str_help5:         .asciiz "SELECT PRESET    START RUN"

/* Execução */
str_tick:          .asciiz "TICK"
str_left:          .asciiz "LEFT"
str_cpu:           .asciiz "CPU"
str_idle:          .asciiz "IDLE"
str_switches:      .asciiz "SWITCHES"
str_queue:         .asciiz "READY QUEUE"
str_empty:         .asciiz "(EMPTY)"
str_run_help:      .asciiz "START:PAUSE A:STEP SELECT:MENU"
str_running:       .asciiz "RUNNING"
str_paused:        .asciiz "PAUSED"
str_step:          .asciiz "STEP"
s_rem:             .asciiz "REM"
s_wt:              .asciiz "WT"
s_state:           .asciiz "STATE"
s_cnt:             .asciiz "CNT"

/* Resultados */
str_results_title: .asciiz "NESCHEDULE - RESULTS"
str_avg_tat:       .asciiz "AVG TURNAROUND"
str_avg_wait:      .asciiz "AVG WAITING"
str_avg_resp:      .asciiz "AVG RESPONSE"
str_ctx:           .asciiz "CONTEXT SWITCHES"
str_total:         .asciiz "TOTAL TICKS"
str_res_help:      .asciiz "SELECT OR START: MENU"
s_fin:             .asciiz "FIN"
s_tat:             .asciiz "TAT"
s_wait:            .asciiz "WAIT"
s_resp:            .asciiz "RESP"
