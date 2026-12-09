// Executor headless do NESCHEDULE sobre o núcleo do NESktop++.
// Controla o controle 1 por uma lista de comandos e imprime o estado do kernel.
//
// uso: harness ROM LABELS comando...
//   wait:N              roda N frames sem botões
//   press:BTN[:N]       segura os botões (ex.: start, a+b) por N frames e solta por 2
//   set:LINHA:CAMPO:V   leva o cursor até LINHA (0 a 9), escolhe CAMPO (0 chegada, 1 burst)
//                       e aperta A/B até o valor ser V ou travar no limite
//   preset:K            seleciona o cenário K (0 a 4) pela linha PRESET
//   reroll              aperta A na linha PRESET (sorteia de novo no cenário RANDOM)
//   until_done:MAX      roda até o modo DONE, no máximo MAX frames
//   state               imprime uma linha "STATE {json}"
//   screen              imprime a nametable como texto entre "SCREEN" e "END"
//   shot:ARQ.ppm        salva a imagem do frame atual
//   trace_switch:MAX    executa instrução por instrução até uma NMI trocar de processo
//                       e imprime os registradores na entrada e na saída do handler
#include <cstdio>
#include <fstream>
#include <map>
#include <memory>
#include <sstream>
#include <string>

#include "core/input/StandardController.h"
#include "core/ppu/NesPalette.h"
#include "core/system/NesSystem.h"

namespace
{
    std::map<std::string, uint16_t> labels;
    NesSystem nes;
    auto pad = std::make_shared<StandardController>();
    long frames = 0;

    constexpr int MODE_DONE     = 4;
    constexpr int CURSOR_PRESET = 9;

    uint8_t ram(const std::string& name, int offset = 0)
    {
        auto it = labels.find(name);
        if (it == labels.end()) { fprintf(stderr, "símbolo ausente: %s\n", name.c_str()); std::exit(2); }
        return nes.peek(uint16_t(it->second + offset));
    }

    void frame(uint8_t buttons)
    {
        pad->setButtons(buttons);
        nes.runFrame();
        frames++;
    }

    void tap(uint8_t buttons)
    {
        frame(buttons);
        frame(0);
    }

    uint8_t parseButtons(const std::string& text)
    {
        static const std::map<std::string, uint8_t> names = {
            {"a", StandardController::A},           {"b", StandardController::B},
            {"select", StandardController::Select}, {"start", StandardController::Start},
            {"up", StandardController::Up},         {"down", StandardController::Down},
            {"left", StandardController::Left},     {"right", StandardController::Right},
        };
        uint8_t result = 0;
        std::stringstream ss(text);
        std::string token;
        while (std::getline(ss, token, '+')) result |= names.at(token);
        return result;
    }

    void moveCursor(int row)
    {
        for (int i = 0; i < 20 && ram("cursor") != row; i++)
            tap(ram("cursor") < row ? StandardController::Down : StandardController::Up);
    }

    uint8_t fieldValue(int row, int field)
    {
        switch (row) {
            case 0:  return ram("nproc");
            case 1:  return ram("quantum");
            case 2:  return ram("speed_idx");
            default: return ram(field ? "pcb_burst" : "pcb_arrival", row - 3);
        }
    }

    void setField(int row, int field, int target)
    {
        moveCursor(row);
        if (row >= 3) tap(field ? StandardController::Right : StandardController::Left);
        for (int i = 0; i < 64; i++) {
            int before = fieldValue(row, field);
            if (before == target) break;
            tap(before < target ? StandardController::A : StandardController::B);
            if (fieldValue(row, field) == before) break;    // Travou no limite
        }
    }

    void selectPreset(int k)
    {
        moveCursor(CURSOR_PRESET);
        for (int i = 0; i < 10 && ram("preset_idx") != k; i++) tap(StandardController::Right);
    }

    void printState()
    {
        int n = ram("nproc");
        printf("STATE {\"frames\":%ld,\"mode\":%d,\"screen\":%d,\"tick\":%d,\"current\":%d,"
               "\"switches\":%d,\"faults\":%d,\"q_count\":%d,\"nproc\":%d,\"quantum\":%d,"
               "\"speed_idx\":%d,\"preset_idx\":%d,\"cursor\":%d,\"field\":%d,\"procs\":[",
               frames, ram("mode"), ram("screen_cur"), ram("tick"), ram("current"), ram("switches"),
               ram("fault_any"), ram("q_count"), n, ram("quantum"), ram("speed_idx"),
               ram("preset_idx"), ram("cursor"), ram("field"));
        for (int i = 0; i < 6; i++)
            printf("%s{\"arr\":%d,\"bst\":%d,\"rem\":%d,\"fin\":%d,\"start\":%d,\"wait\":%d,"
                   "\"state\":%d,\"fault\":%d,\"cnt\":%d}",
                   i ? "," : "", ram("pcb_arrival", i), ram("pcb_burst", i), ram("pcb_remain", i),
                   ram("pcb_finish", i), ram("pcb_start", i), ram("pcb_wait", i), ram("pcb_state", i),
                   ram("pcb_fault", i), ram("pcb_cnt_lo", i) | (ram("pcb_cnt_hi", i) << 8));
        printf("],\"gantt\":[");
        for (int t = 0; t < ram("tick"); t++) printf("%s%d", t ? "," : "", ram("gantt", t));
        printf("]}\n");
    }

    void printScreen()
    {
        printf("SCREEN\n");
        for (int row = 0; row < 30; row++) {
            std::string line;
            for (int col = 0; col < 32; col++) {
                uint8_t tile = nes.ppu().peekVram(uint16_t(0x2000 + row * 32 + col));
                if (tile >= 0x20 && tile < 0x60)       line += char(tile);
                else if (tile == 0x80)                 line += '-';
                else if (tile > 0x80 && tile <= 0x86)  line += char('1' + tile - 0x81);
                else                                   line += '?';
            }
            printf("%s\n", line.c_str());
        }
        printf("END\n");
    }

    struct Regs { uint16_t pc; uint8_t a, x, y, sp, p; };

    Regs regs()
    {
        const R2A03& cpu = nes.cpu();
        return {cpu.getPC(), cpu.getA(), cpu.getX(), cpu.getY(), cpu.getSP(), cpu.getStatus()};
    }

    void printRegs(const char* label, const Regs& r)
    {
        printf("%-7s PC=%04X A=%02X X=%02X Y=%02X P=%02X SP=%02X (pilha em $01%02X, fatia do contexto %d)\n",
               label, r.pc, r.a, r.x, r.y, r.p, r.sp, r.sp, r.sp >> 5);
    }

    void traceSwitch(int maxNmis)
    {
        const uint16_t nmi = labels.at("nmi");
        for (int k = 0; k < maxNmis; k++) {
            Regs before = regs();
            while (nes.cpu().getPC() != nmi) { before = regs(); nes.stepInstruction(); }
            Regs entry = regs();
            int ctxBefore = ram("run_ctx");
            int instructions = 0;
            while (!(nes.peek(nes.cpu().getPC()) == 0x40 && ram("in_kernel") == 0)) {
                nes.stepInstruction();
                instructions++;
            }
            nes.stepInstruction();      // RTI
            Regs exit = regs();
            int ctxAfter = ram("run_ctx");
            if (ctxBefore != ctxAfter && ctxBefore < 6 && ctxAfter < 6) {
                printf("TRACE troca P%d -> P%d no tick %d (%d instruções no kernel)\n",
                       ctxBefore + 1, ctxAfter + 1, ram("tick"), instructions + 1);
                printRegs("antes", before);
                printRegs("entrada", entry);
                printRegs("saida", exit);
                printf("TRACE pcb_sp salvo de P%d = %02X\n", ctxBefore + 1, ram("pcb_sp", ctxBefore));
                return;
            }
            nes.runFrame();
        }
        printf("TRACE nenhuma troca encontrada\n");
    }

    void saveShot(const std::string& path)
    {
        static NesPalette palette;
        const FrameBuffer& fb = nes.frame();
        std::ofstream out(path, std::ios::binary);
        out << "P6\n" << fb.width() << " " << fb.height() << "\n255\n";
        for (int y = 0; y < fb.height(); y++)
            for (int x = 0; x < fb.width(); x++) {
                Rgb c = palette.rgb(fb.at(uint16_t(x), uint16_t(y)));
                out.put(char(c.r)).put(char(c.g)).put(char(c.b));
            }
    }
}

int main(int argc, char** argv)
{
    if (argc < 3) {
        fprintf(stderr, "uso: %s ROM LABELS comando...\n", argv[0]);
        return 1;
    }
    std::string error;
    if (!nes.loadCartridge(argv[1], &error)) {
        fprintf(stderr, "%s\n", error.c_str());
        return 1;
    }
    std::ifstream labelFile(argv[2]);
    std::string kind, address, name;
    while (labelFile >> kind >> address >> name) labels[name.substr(1)] = uint16_t(std::stoi(address, nullptr, 16));

    nes.connectInput(0, pad);
    nes.reset();

    for (int i = 3; i < argc; i++) {
        std::stringstream ss(argv[i]);
        std::string cmd, a, b, c;
        std::getline(ss, cmd, ':');
        std::getline(ss, a, ':');
        std::getline(ss, b, ':');
        std::getline(ss, c, ':');

        if (cmd == "wait")             for (int k = 0; k < std::stoi(a); k++) frame(0);
        else if (cmd == "press") {
            uint8_t buttons = parseButtons(a);
            int hold = b.empty() ? 2 : std::stoi(b);
            for (int k = 0; k < hold; k++) frame(buttons);
            frame(0);
            frame(0);
        }
        else if (cmd == "set")         setField(std::stoi(a), std::stoi(b), std::stoi(c));
        else if (cmd == "preset")      selectPreset(std::stoi(a));
        else if (cmd == "reroll")      { moveCursor(CURSOR_PRESET); tap(StandardController::A); }
        else if (cmd == "until_done")  { for (int m = std::stoi(a); m > 0 && ram("mode") != MODE_DONE; m--) frame(0); }
        else if (cmd == "state")       printState();
        else if (cmd == "screen")      printScreen();
        else if (cmd == "shot")        saveShot(a);
        else if (cmd == "trace_switch") traceSwitch(std::stoi(a));
        else { fprintf(stderr, "comando desconhecido: %s\n", argv[i]); return 1; }
    }
    return 0;
}
