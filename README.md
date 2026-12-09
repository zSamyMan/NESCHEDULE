# NESCHEDULE

Escalonador de processos **Round Robin** rodando como ROM de NES (Mapper 0 / NROM).
Trabalho da disciplina de Sistemas Operacionais, desenvolvido e testado no emulador
[NESktop++](../../POO/NESktoplus).

A ROM é um mini-kernel preemptivo real para o 6502:

- A **NMI do vblank** é a interrupção de timer. Um tick do escalonador equivale a N frames.
- A **troca de contexto** salva A, X, Y, P, PC e SP de cada processo no seu PCB e restaura o próximo com `RTI`.
- Cada processo tem uma **fatia própria da pilha** (`$0100-$01FF` dividida em 32 bytes por contexto).
- Os processos são rotinas 6502 de verdade. Só o contador do processo em execução avança, e uma
  autoverificação marca `FAULT` se o contexto for corrompido.
- A cada troca de contexto o canal Pulse 1 da APU toca um bipe com o tom do processo.

## Compilação

Requer o [cc65](https://cc65.github.io/) (`ca65` e `ld65`) e Python 3.

```
make
```

A ROM é gerada em `build/neschedule.nes`.

## Uso

| Tela | Controles |
| --- | --- |
| Configuração | Cima/Baixo escolhe a linha, Esquerda/Direita alterna entre chegada e burst, A/B soma ou subtrai, Select carrega o próximo cenário, Start inicia |
| Execução | Start pausa e retoma, A avança um tick quando pausado, Select volta ao menu |
| Resultados | Select ou Start volta ao menu |

Limites: até 6 processos, chegada de 0 a 30, burst de 1 a 15, quantum de 1 a 8,
velocidade de 1 a 60 frames por tick.

## Convenções do escalonador

- Processos que chegam no mesmo tick em que outro é preemptado entram na fila antes dele.
- Se o quantum esgota com a fila vazia, o processo continua com o quantum recarregado.
- Uma troca de contexto é contada sempre que um processo diferente do anterior assume a CPU.
- Turnaround = fim - chegada. Espera = turnaround - burst. Resposta = primeiro despacho - chegada.

## Modelo de referência

`tools/rr_ref.py` implementa o mesmo algoritmo em Python para conferir os resultados da ROM.

```
python3 tools/rr_ref.py              # todos os cenários
python3 tools/rr_ref.py --preset 3
python3 tools/rr_ref.py --quantum 2 0:5 1:3 2:1
```

## Estrutura

```
src/
├── main.s          inclui todos os módulos
├── defs.inc        constantes de hardware e do kernel
├── memory.inc      mapa de RAM, PCBs e fila
├── reset.s         inicialização, depois vira o processo IDLE
├── kernel.s        NMI, troca de contexto e modos
├── scheduler.s     fila de prontos e algoritmo Round Robin
├── process.s       código dos processos e autoverificação
├── config.s        tela de configuração e cenários
├── video.s         buffer de VRAM e formatação de texto
├── ui_config.s  ui_run.s  ui_results.s
├── input.s  sound.s  math.s
└── data.s          paleta, cenários e textos
tools/
├── mkchr.py        gera a CHR (fonte e tiles do Gantt)
└── rr_ref.py       modelo de referência
```
