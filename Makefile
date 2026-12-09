# NESCHEDULE: montagem da ROM com ca65/ld65

CA65   ?= ca65
LD65   ?= ld65
PYTHON ?= python3

BUILD := build
ROM   := $(BUILD)/neschedule.nes
SRC   := $(wildcard src/*.s src/*.inc)

all: $(ROM)

$(BUILD):
	mkdir -p $@

# Tiles da fonte e do gráfico de Gantt
$(BUILD)/chr.bin: tools/mkchr.py | $(BUILD)
	$(PYTHON) tools/mkchr.py $@

$(BUILD)/main.o: $(SRC) $(BUILD)/chr.bin
	$(CA65) -I src --bin-include-dir $(BUILD) -g -o $@ src/main.s

$(ROM): $(BUILD)/main.o nrom.cfg
	$(LD65) -C nrom.cfg -o $@ -m $(BUILD)/neschedule.map --dbgfile $(BUILD)/neschedule.dbg -Ln $(BUILD)/neschedule.lbl $(BUILD)/main.o

clean:
	rm -rf $(BUILD)

.PHONY: all clean
