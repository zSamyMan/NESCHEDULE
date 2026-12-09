.feature c_comments

/*
    NESCHEDULE
    Escalonador de processos Round Robin com kernel preemptivo para o NES (NROM).

    Arquivo principal. Todos os módulos são incluídos aqui e montados
    como uma única unidade, sem necessidade de import e export.
*/

.include "defs.inc"
.include "memory.inc"

.include "header.s"
.include "chars.s"

.segment "CODE"
.include "reset.s"
.include "kernel.s"
.include "scheduler.s"
.include "process.s"
.include "config.s"
.include "video.s"
.include "ui_config.s"
.include "ui_run.s"
.include "ui_results.s"
.include "input.s"
.include "sound.s"
.include "math.s"

.include "data.s"
.include "vectors.s"
