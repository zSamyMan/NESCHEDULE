#!/usr/bin/env python3
"""Gera a CHR ROM (8 KB) do NESCHEDULE.

Tiles $20-$5F: fonte 8x8 indexada pelo código ASCII.
Tile $80: célula ociosa do gráfico de Gantt.
Tiles $81-$86: células dos processos P1 a P6 (bloco colorido com o número).
"""
import sys

# Cada glifo tem 8 linhas, bit 7 é a coluna da esquerda
FONT = {
    ' ': "0000000000000000",
    '!': "1818181800001800",
    '%': "62660C1830664600",
    '(': "0C18303030180C00",
    ')': "30180C0C0C183000",
    '*': "00663CFF3C660000",
    '+': "0018187E18180000",
    ',': "0000000000181830",
    '-': "0000007E00000000",
    '.': "0000000000181800",
    '/': "02060C1830604000",
    '0': "3C666E7666663C00",
    '1': "1838181818187E00",
    '2': "3C66060C30607E00",
    '3': "3C66061C06663C00",
    '4': "0C1C3C6C7E0C0C00",
    '5': "7E607C0606663C00",
    '6': "3C66607C66663C00",
    '7': "7E660C1818181800",
    '8': "3C66663C66663C00",
    '9': "3C66663E06663C00",
    ':': "0018180018180000",
    '=': "00007E007E000000",
    '>': "6030180C18306000",
    'A': "183C667E66666600",
    'B': "7C66667C66667C00",
    'C': "3C66606060663C00",
    'D': "786C6666666C7800",
    'E': "7E60607860607E00",
    'F': "7E60607860606000",
    'G': "3C66606E66663C00",
    'H': "6666667E66666600",
    'I': "3C18181818183C00",
    'J': "1E0C0C0C0C6C3800",
    'K': "666C7870786C6600",
    'L': "6060606060607E00",
    'M': "63777F6B63636300",
    'N': "66767E7E6E666600",
    'O': "3C66666666663C00",
    'P': "7C66667C60606000",
    'Q': "3C666666663C0E00",
    'R': "7C66667C786C6600",
    'S': "3C66603C06663C00",
    'T': "7E18181818181800",
    'U': "6666666666663C00",
    'V': "66666666663C1800",
    'W': "6363636B7F776300",
    'X': "66663C183C666600",
    'Y': "6666663C18181800",
    'Z': "7E060C1830607E00",
    '[': "3C30303030303C00",
    ']': "3C0C0C0C0C0C3C00",
    '|': "1818181818181800",
}

TILE_GANTT_IDLE = 0x80
TILE_GANTT_P1 = 0x81
BLOCK_MASK = [0xFE] * 7 + [0x00]


def put_tile(chr_data, index, plane0, plane1):
    base = index * 16
    chr_data[base:base + 8] = bytes(plane0)
    chr_data[base + 8:base + 16] = bytes(plane1)


def main():
    if len(sys.argv) != 2:
        sys.exit("uso: mkchr.py <saida.bin>")

    chr_data = bytearray(8192)

    # Fonte na cor 1 da paleta
    for ch, hexrows in FONT.items():
        put_tile(chr_data, ord(ch), bytes.fromhex(hexrows), [0] * 8)

    # Célula ociosa: linha pontilhada na cor 2
    idle = [0] * 8
    idle[3] = 0xAA
    put_tile(chr_data, TILE_GANTT_IDLE, [0] * 8, idle)

    # Processos: número na cor 1 sobre bloco na cor 2 (P1, P3, P5) ou 3 (P2, P4, P6)
    for pid in range(6):
        digit = [b & m for b, m in zip(bytes.fromhex(FONT[str(pid + 1)]), BLOCK_MASK)]
        hole = [m & ~d & 0xFF for d, m in zip(digit, BLOCK_MASK)]
        if pid % 2 == 0:
            put_tile(chr_data, TILE_GANTT_P1 + pid, digit, hole)
        else:
            put_tile(chr_data, TILE_GANTT_P1 + pid, BLOCK_MASK, hole)

    with open(sys.argv[1], "wb") as f:
        f.write(chr_data)


if __name__ == "__main__":
    main()
