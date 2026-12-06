#include <iostream>
#include <iomanip>
#include "Vsha256_core.h"
#include "verilated.h"

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vsha256_core* dut = new Vsha256_core;

    dut->clk = 0;
    dut->reset_n = 0;
    dut->zeroize = 0;
    dut->init_cmd = 0;
    dut->next_cmd = 0;
    dut->mode = 1; // SHA-256
    for (int i = 0; i < 16; i++) dut->block_msg[i] = 0;
    dut->block_msg[15] = 0x61626380; // "abc" padded block MSB

    auto step = [&]() {
        dut->clk = 0;
        dut->eval();
        dut->clk = 1;
        dut->eval();
    };

    for (int i = 0; i < 4; i++) step();
    dut->reset_n = 1;
    step();

    // Start SHA-256 compression
    dut->init_cmd = 1;
    step();
    dut->init_cmd = 0;

    int cycles = 0;
    while (!dut->digest_valid && cycles < 120) {
        step();
        cycles++;
    }

    std::cout << "[Caliptra SHA-256 TB] Executed " << cycles << " cycles; digest_valid="
              << (int)dut->digest_valid << "; digest[7]=0x"
              << std::hex << std::setw(8) << std::setfill('0')
              << dut->digest[7] << std::dec << std::endl;

    dut->final();
    delete dut;
    return dut ? 0 : 1;
}
