/* Vetores de interrupção do 6502 */

.segment "CODE"

/* A IRQ do frame counter fica desligada e nenhuma outra fonte é usada */
irq:
    rti

.segment "VECTORS"
    .addr nmi
    .addr reset
    .addr irq
