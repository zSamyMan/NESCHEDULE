#!/usr/bin/env python3
"""Testes automatizados do NESCHEDULE.

Executa a ROM no núcleo do NESktop++ pelo harness, dirige a tela de configuração
pelo controle e compara a RAM do kernel e o texto da tela com o modelo de referência.

uso: run_tests.py HARNESS ROM LABELS
"""
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
from rr_ref import PRESETS, average, simulate  # noqa: E402

IDLE_PID = 6
MODE_PAUSE, MODE_DONE = 3, 4
SPEEDS = [1, 2, 4, 8, 15, 30, 60]

HARNESS = ROM = LABELS = None
results = []


# Execução do harness

def run(commands):
    out = subprocess.run([HARNESS, ROM, LABELS, *commands], capture_output=True, text=True, check=True).stdout
    states, screens, lines = [], [], out.splitlines()
    i = 0
    while i < len(lines):
        if lines[i].startswith("STATE "):
            states.append(json.loads(lines[i][6:]))
        elif lines[i] == "SCREEN":
            screens.append(lines[i + 1:i + 31])
            i += 31
        i += 1
    return states, screens


def configure(nproc, quantum, procs, speed_idx=0):
    """Comandos que preenchem a tela de configuração pelo controle."""
    cmds = ["wait:5", f"set:2:0:{speed_idx}", f"set:0:0:{nproc}", f"set:1:0:{quantum}"]
    for pid, (arr, bst) in enumerate(procs):
        cmds += [f"set:{3 + pid}:0:{arr}", f"set:{3 + pid}:1:{bst}"]
    return cmds


def max_frames(procs, speed_idx):
    total = max(a for a, _ in procs) + sum(b for _, b in procs)
    return (total + 2) * SPEEDS[speed_idx] + 60


# Verificações

def gantt_str(seq):
    return "".join("-" if g in (None, IDLE_PID) else str(g + 1) for g in seq)


def check_run(state, screen, procs, quantum):
    """Compara o estado final e a tela de resultados com o modelo de referência."""
    errors = []
    rows, gantt, switches, total = simulate(procs, quantum)
    if state["mode"] != MODE_DONE:
        return [f"simulação não terminou (modo {state['mode']}, tick {state['tick']})"]
    if state["faults"]:
        errors.append(f"{state['faults']} falhas de contexto")
    if state["tick"] != total:
        errors.append(f"total de ticks {state['tick']} != {total}")
    if state["switches"] != switches:
        errors.append(f"trocas {state['switches']} != {switches}")
    if gantt_str(state["gantt"]) != gantt_str(gantt):
        errors.append(f"gantt {gantt_str(state['gantt'])} != {gantt_str(gantt)}")
    for r in rows:
        p = state["procs"][r["pid"]]
        got = (p["fin"], p["start"], p["wait"])
        exp = (r["fin"], r["arr"] + r["resp"], r["wait"])
        if got != exp:
            errors.append(f"P{r['pid'] + 1} (fim, início, espera) {got} != {exp}")

    # Tela de resultados
    n = len(rows)
    for r in rows:
        tokens = screen[5 + r["pid"]].split()
        exp = [f"P{r['pid'] + 1}"] + [str(r[k]) for k in ("arr", "bst", "fin", "tat", "wait", "resp")]
        if tokens != exp:
            errors.append(f"linha de resultado {tokens} != {exp}")
    for row, key in ((12, "tat"), (13, "wait"), (14, "resp")):
        exp = average(sum(r[key] for r in rows), n)
        if screen[row].split()[-1] != exp:
            errors.append(f"média {key} na tela {screen[row].split()[-1]} != {exp}")
    if screen[16].split()[-1] != str(switches):
        errors.append("trocas na tela divergem")
    if screen[17].split()[-1] != str(total):
        errors.append("total de ticks na tela diverge")
    screen_gantt = ""
    for row in range(21, 26):
        cells = screen[row][3:31].rstrip()
        if not cells:
            break
        if int(screen[row][0:3]) != (row - 21) * 28:
            errors.append(f"rótulo da linha {row} do gantt incorreto")
        screen_gantt += cells
    if screen_gantt != gantt_str(gantt):
        errors.append(f"gantt na tela {screen_gantt} != {gantt_str(gantt)}")
    return errors


def full_run(nproc, quantum, procs, speed_idx=0):
    cmds = configure(nproc, quantum, procs, speed_idx)
    cmds += ["state", "press:start", "until_done:%d" % max_frames(procs, speed_idx), "wait:3", "state", "screen"]
    states, screens = run(cmds)
    return states, screens[0]


def record(group, name, errors):
    results.append((group, name, errors))
    status = "PASS" if not errors else "FAIL"
    print(f"[{status}] {group}: {name}")
    for e in errors:
        print(f"         {e}")


def scenario(group, name, quantum, procs, speed_idx=0, extra=None):
    states, screen = full_run(len(procs), quantum, procs, speed_idx)
    errors = check_run(states[-1], screen, procs, quantum)
    if extra:
        errors += extra(states, screen)
    record(group, name, errors)
    return states


# Casos-limite

def fcfs(procs):
    """FCFS independente do modelo RR, para conferir a equivalência com quantum grande."""
    t, fin = 0, {}
    for pid in sorted(range(len(procs)), key=lambda i: (procs[i][0], i)):
        t = max(t, procs[pid][0]) + procs[pid][1]
        fin[pid] = t
    return fin


def edge_cases():
    g = "limite"

    procs = [(0, 8), (1, 3), (2, 5), (3, 2)]
    def is_fcfs(states, _):
        exp = fcfs(procs)
        got = {i: states[-1]["procs"][i]["fin"] for i in range(len(procs))}
        return [] if got == exp else [f"não equivale a FCFS {got} != {exp}"]
    scenario(g, "quantum >= maior burst equivale a FCFS", 8, procs, extra=is_fcfs)

    procs = [(0, 15)] * 6
    def no_dropped_frames(states, _):
        # Na velocidade 1 cada frame é um tick. Perder NMIs atrasaria o término
        elapsed = states[-1]["frames"] - states[0]["frames"]
        return [] if elapsed - 90 <= 8 else [f"{elapsed} frames para 90 ticks: NMIs perdidas"]
    scenario(g, "quantum 1, 6 processos, burst 15, velocidade 1 (troca a cada frame)", 1, procs,
             extra=no_dropped_frames)

    scenario(g, "duração máxima: 6 x burst 15 chegando no tick 30 (120 ticks)", 8, [(30, 15)] * 6)
    scenario(g, "processo único com quantum 1 (sem trocas extras)", 1, [(0, 15)])
    scenario(g, "CPU ociosa no início e entre chegadas", 1, [(5, 1), (9, 1)])
    scenario(g, "6 processos com burst 1 chegando juntos", 1, [(0, 1)] * 6)
    scenario(g, "chegada máxima (30) com burst mínimo (1)", 1, [(30, 1)])
    scenario(g, "chegadas simultâneas com preempção no mesmo tick", 2, [(0, 3), (2, 2), (2, 2), (4, 1)])

    # Limites da configuração pelo controle
    cmds = ["wait:5",
            "set:0:0:9", "state", "set:0:0:0", "state",
            "set:1:0:20", "state", "set:1:0:0", "state",
            "set:2:0:10", "state", "set:2:0:-1", "state",
            "set:0:0:1", "set:3:0:40", "state", "set:3:0:-1", "state",
            "set:3:1:20", "state", "set:3:1:0", "state"]
    s, _ = run(cmds)
    got = [s[0]["nproc"], s[1]["nproc"], s[2]["quantum"], s[3]["quantum"], s[4]["speed_idx"],
           s[5]["speed_idx"], s[6]["procs"][0]["arr"], s[7]["procs"][0]["arr"],
           s[8]["procs"][0]["bst"], s[9]["procs"][0]["bst"]]
    exp = [6, 1, 8, 1, 6, 0, 30, 0, 15, 1]
    record(g, "valores travam nos limites da configuração", [] if got == exp else [f"{got} != {exp}"])

    # Cursor: pula linhas inexistentes e é corrigido quando nproc diminui
    cmds = ["wait:5", "preset:3", "set:8:1:4", "state",       # P6 com 6 processos
            "press:select", "state",                           # RANDOM mantém 6 processos
            "press:select", "state",                           # CLASSIC tem 5: cursor vai para P5
            "press:down", "state", "press:up", "state"]
    s, _ = run(cmds)
    got = [s[0]["cursor"], s[1]["cursor"], s[2]["cursor"], s[3]["cursor"], s[4]["cursor"]]
    exp = [8, 8, 7, 9, 7]
    record(g, "cursor corrigido e linhas puladas", [] if got == exp else [f"cursores {got} != {exp}"])

    # Pausa e passo a passo
    cmds = configure(5, 2, PRESETS[1][2], speed_idx=3) + [
        "press:start", "wait:20", "press:start", "state", "wait:30", "state",
        "press:a", "wait:12", "state", "press:a", "wait:12", "state", "press:a", "wait:12", "state",
        "press:start", "until_done:400", "wait:3", "state", "screen"]
    s, screens = run(cmds)
    errors = []
    if s[0]["mode"] != MODE_PAUSE:
        errors.append("Start não pausou")
    if s[0]["tick"] != s[1]["tick"] or [p["cnt"] for p in s[0]["procs"]] != [p["cnt"] for p in s[1]["procs"]]:
        errors.append("o tempo ou os contadores mudaram durante a pausa")
    for k in (2, 3, 4):
        if s[k]["tick"] != s[k - 1]["tick"] + 1 or s[k]["mode"] != MODE_PAUSE:
            errors.append(f"passo {k - 1}: tick {s[k - 1]['tick']} -> {s[k]['tick']}, modo {s[k]['mode']}")
    if s[2]["procs"][s[1]["current"]]["cnt"] == s[1]["procs"][s[1]["current"]]["cnt"]:
        errors.append("o processo não executou durante o passo")
    errors += check_run(s[-1], screens[0], PRESETS[1][2], 2)
    record(g, "pausa congela tudo e A avança exatamente um tick", errors)

    # Abortar no meio e recomeçar
    procs = PRESETS[4][2]
    cmds = configure(6, 4, procs, 0) + ["press:start", "wait:15", "press:select", "wait:5", "state",
                                       "press:start", "until_done:300", "wait:3", "state", "screen"]
    s, screens = run(cmds)
    errors = [] if s[0]["mode"] == 0 else ["Select não voltou ao menu"]
    errors += check_run(s[-1], screens[0], procs, 4)
    record(g, "abortar no meio e executar de novo", errors)

    # Estresse: 10 execuções seguidas na velocidade 1 com quantum 1
    procs = PRESETS[4][2]
    cmds = configure(6, 1, procs, 0)
    for _ in range(10):
        cmds += ["press:start", "until_done:300", "wait:3", "state", "screen", "press:select", "wait:5"]
    s, screens = run(cmds)
    errors = []
    for k in range(10):
        errors += [f"execução {k + 1}: {e}" for e in check_run(s[k], screens[k], procs, 1)]
    record(g, "10 execuções seguidas, troca de contexto a cada frame", errors)


# Demais opções

def other_options():
    g = "opções"

    for k, (name, quantum, procs) in PRESETS.items():
        cmds = ["wait:5", f"preset:{k - 1}", "state", "press:start",
                "until_done:%d" % max_frames(procs, 5), "wait:3", "state", "screen"]
        s, screens = run(cmds)
        errors = []
        cfg = s[0]
        if (cfg["nproc"], cfg["quantum"]) != (len(procs), quantum) or \
           [(p["arr"], p["bst"]) for p in cfg["procs"][:len(procs)]] != procs:
            errors.append("cenário carregado diverge da tabela")
        errors += check_run(s[-1], screens[0], procs, quantum)
        record(g, f"cenário {k} {name} na velocidade padrão (30 frames/tick)", errors)

    # RANDOM: sorteios com vários números de processos e quanta
    seen = set()
    for i, (nproc, quantum) in enumerate([(6, 1), (6, 2), (5, 3), (4, 4), (3, 8), (2, 1), (1, 5), (6, 3)]):
        # Selecionar o cenário passa pelos anteriores, que trocam processos e quantum. Por isso vem antes
        cmds = ["wait:%d" % (5 + 7 * i), "preset:4", "set:0:0:%d" % nproc, "set:1:0:%d" % quantum]
        cmds += ["reroll"] * (i % 3) + ["wait:10", "state", "screen", "press:start", "until_done:3000",
                                        "wait:3", "state", "screen"]
        s, screens = run(cmds)
        procs = [(p["arr"], p["bst"]) for p in s[0]["procs"][:nproc]]
        errors = []
        if (s[0]["nproc"], s[0]["quantum"], s[0]["preset_idx"]) != (nproc, quantum, 4):
            errors.append("RANDOM alterou processos ou quantum")
        if not all(0 <= a <= 15 and 1 <= b <= 15 for a, b in procs):
            errors.append(f"valores fora do intervalo {procs}")
        for pid, (a, b) in enumerate(procs):
            tokens = screens[0][10 + pid].split()
            if tokens[-2:] != [str(a), str(b)]:
                errors.append(f"tela de configuração mostra {tokens} para P{pid + 1}")
        errors += check_run(s[-1], screens[1], procs, quantum)
        seen.add(tuple(procs))
        record(g, f"RANDOM {i + 1}: {nproc} processos, quantum {quantum}, {procs}", errors)
    record(g, "sorteios diferentes entre si", [] if len(seen) == 8 else [f"apenas {len(seen)} distintos"])

    # Velocidades: frames por tick
    procs = PRESETS[1][2]
    for idx, fpt in enumerate(SPEEDS):
        states = scenario(g, f"velocidade {fpt} frames/tick", 2, procs, speed_idx=idx,
                          extra=lambda st, _, fpt=fpt: (
                              [] if abs((st[-1]["frames"] - st[0]["frames"]) - 14 * fpt) <= fpt + 8
                              else [f"{st[-1]['frames'] - st[0]['frames']} frames para 14 ticks"]))


def main():
    global HARNESS, ROM, LABELS
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    HARNESS, ROM, LABELS = sys.argv[1:]

    print("== Casos-limite ==")
    edge_cases()
    print("\n== Demais opções ==")
    other_options()

    failed = [r for r in results if r[2]]
    print(f"\n{len(results) - len(failed)}/{len(results)} testes passaram")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
