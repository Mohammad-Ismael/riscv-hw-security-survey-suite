#include <iostream>
#include <iomanip>
#include "VPUF_Top.h"
#include "verilated.h"

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    VPUF_Top* dut = new VPUF_Top;

    dut->clk = 0;
    dut->Resetn = 0;
    dut->PUF_Go = 0;
    dut->Op_Type = 0;
    dut->Challenge_Seed = 0xA5;
    for (int i = 0; i < 8; i++) dut->data_in[i] = 0x12345678u + i;
    for (int i = 0; i < 3; i++) dut->i_helper[i] = 0x0F0F0F0Fu;

    auto step = [&]() {
        dut->clk = 0;
        dut->eval();
        dut->clk = 1;
        dut->eval();
    };

    // Reset sequence
    for (int i = 0; i < 4; i++) step();
    dut->Resetn = 1;
    step();

    // Trigger PUF key reconstruction / helper generation
    dut->PUF_Go = 1;
    dut->Op_Type = 1;
    int cycles = 0;
    int done_cycle = -1;
    for (int c = 0; c < 300; c++) {
        step();
        cycles++;
        if (dut->PUF_Done && done_cycle < 0) {
            done_cycle = cycles;
            break;
        }
    }

    std::cout << "[FTR-SE TB] Executed " << cycles << " cycles; PUF_Done="
              << (int)dut->PUF_Done;
    if (done_cycle > 0) {
        std::cout << " (asserted at cycle " << done_cycle << ")";
    }
    std::cout << "; data_out[0]=0x" << std::hex << std::setw(8)
              << std::setfill('0') << dut->data_out[0] << std::dec << std::endl;

    dut->final();
    delete dut;
    return 0;
}
