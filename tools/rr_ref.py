#!/usr/bin/env python3
"""Modelo de referência do Round Robin do NESCHEDULE.

Segue exatamente as convenções do kernel da ROM e serve para validar
os resultados exibidos na tela.

Uso:
    rr_ref.py --preset 1
    rr_ref.py --quantum 2 0:5 1:3 2:1      (chegada:burst de cada processo)
"""
import argparse
from collections import deque

# Mesmos cenários de src/data.s
PRESETS = {
    1: ("CLASSIC", 2, [(0, 5), (1, 3), (2, 1), (3, 2), (4, 3)]),
    2: ("SAME ARRIVAL", 3, [(0, 8), (0, 4), (0, 9), (0, 5)]),
    3: ("IDLE GAPS", 2, [(0, 3), (6, 4), (7, 2), (15, 3)]),
    4: ("SIX PROCESSES", 4, [(0, 6), (1, 2), (2, 8), (3, 3), (5, 5), (8, 4)]),
}

NEW, READY, RUN, DONE = "NEW", "READY", "RUN", "DONE"
IDLE = None


def simulate(procs, quantum):
    n = len(procs)
    arrival = [a for a, _ in procs]
    burst = [b for _, b in procs]
    state = [NEW] * n
    remain = burst[:]
    start = [None] * n
    finish = [None] * n
    wait = [0] * n
    queue = deque()
    gantt = []
    tick = 0
    current = IDLE
    q_left = 0
    switches = 0

    def admit():
        for i in range(n):
            if state[i] == NEW and arrival[i] == tick:
                state[i] = READY
                queue.append(i)

    def dispatch(prev):
        nonlocal current, q_left, switches
        if current is IDLE and queue:
            current = queue.popleft()
            state[current] = RUN
            q_left = quantum
            if start[current] is None:
                start[current] = tick
        # Troca de contexto: um processo diferente do anterior assume a CPU
        if current is not IDLE and current != prev:
            switches += 1

    admit()
    dispatch(IDLE)

    while state.count(DONE) < n:
        prev = current
        gantt.append(current)
        if current is not IDLE:
            remain[current] -= 1
            q_left -= 1
        for i in range(n):
            if state[i] == READY:
                wait[i] += 1
        tick += 1
        admit()
        if current is not IDLE:
            if remain[current] == 0:
                state[current] = DONE
                finish[current] = tick
                current = IDLE
            elif q_left == 0:
                if queue:
                    state[current] = READY
                    queue.append(current)
                    current = IDLE
                else:
                    q_left = quantum
        dispatch(prev)

    rows = []
    for i in range(n):
        tat = finish[i] - arrival[i]
        rows.append({
            "pid": i, "arr": arrival[i], "bst": burst[i], "fin": finish[i],
            "tat": tat, "wait": tat - burst[i], "resp": start[i] - arrival[i],
            "live_wait": wait[i],
        })
    return rows, gantt, switches, tick


def average(total, n):
    """Mesma conta inteira da ROM: (total * 10 + n / 2) / n com uma casa decimal."""
    q = (total * 10 + n // 2) // n
    return f"{q // 10}.{q % 10}"


def report(name, quantum, procs):
    rows, gantt, switches, total = simulate(procs, quantum)
    n = len(rows)
    print(f"{name}  quantum={quantum}")
    print("PID ARR BST FIN TAT WAIT RESP")
    for r in rows:
        print(f"P{r['pid'] + 1}  {r['arr']:3d} {r['bst']:3d} {r['fin']:3d} "
              f"{r['tat']:3d} {r['wait']:4d} {r['resp']:4d}")
        assert r["wait"] == r["live_wait"], "espera contada difere de TAT - burst"
    print(f"AVG TURNAROUND   {average(sum(r['tat'] for r in rows), n)}")
    print(f"AVG WAITING      {average(sum(r['wait'] for r in rows), n)}")
    print(f"AVG RESPONSE     {average(sum(r['resp'] for r in rows), n)}")
    print(f"CONTEXT SWITCHES {switches}")
    print(f"TOTAL TICKS      {total}")
    print("GANTT " + "".join("-" if g is IDLE else str(g + 1) for g in gantt))


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--preset", type=int, choices=sorted(PRESETS))
    parser.add_argument("--quantum", type=int, default=2)
    parser.add_argument("procs", nargs="*", help="chegada:burst")
    args = parser.parse_args()

    if args.preset:
        report(*PRESETS[args.preset])
    elif args.procs:
        procs = [tuple(int(v) for v in p.split(":")) for p in args.procs]
        report("CUSTOM", args.quantum, procs)
    else:
        for preset in PRESETS.values():
            report(*preset)
            print()


if __name__ == "__main__":
    main()
