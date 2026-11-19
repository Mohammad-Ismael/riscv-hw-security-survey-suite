#include <iostream>
#include <iomanip>
#include <cassert>
#include "Vpmp.h"
#include "verilated.h"

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Vpmp* top = new Vpmp;

    std::cout << "======================================================" << std::endl;
    std::cout << "  Protego AXI-IOPMP Verification & Simulation Engine  " << std::endl;
    std::cout << "  Hardware PMP Permission Checker Testbench           " << std::endl;
    std::cout << "======================================================" << std::endl;

    int passed_tests = 0;
    int total_tests = 0;

    // Test 1: M-mode access with no PMP configured -> should be ALLOWED
    total_tests++;
    top->priv_lvl_i = 3; // M-mode (riscv::PRIV_LVL_M = 3)
    top->access_type_i = 1; // Read
    top->addr_i = 0x80001000ULL;
    top->eval();
    if (top->allow_o == 1) {
        std::cout << "[PASS] Test 1: M-mode unconstrained access allowed (allow_o = 1)" << std::endl;
        passed_tests++;
    } else {
        std::cerr << "[FAIL] Test 1: M-mode access blocked unexpectedly!" << std::endl;
    }

    // Test 2: U-mode access with no PMP configured -> should be BLOCKED (default deny)
    total_tests++;
    top->priv_lvl_i = 0; // U-mode (riscv::PRIV_LVL_U = 0)
    top->access_type_i = 1; // Read
    top->addr_i = 0x80001000ULL;
    top->eval();
    if (top->allow_o == 0) {
        std::cout << "[PASS] Test 2: U-mode unmapped access blocked by default (allow_o = 0)" << std::endl;
        passed_tests++;
    } else {
        std::cerr << "[FAIL] Test 2: U-mode access allowed without rule!" << std::endl;
    }

    // Configure Entry 0: TOR mode covering addresses up to 0x80002000
    // In riscv::pmpcfg_t:
    // [0]: R, [1]: W, [2]: X, [4:3]: addr_mode (1=TOR, 2=NA4, 3=NAPOT), [7]: locked
    // Value = 0x0B (R=1, W=1, X=0, TOR=1)
    top->conf_i[0] = 0x0B;
    top->conf_addr_i[0] = 0x80002000ULL >> 2;

    // Test 3: U-mode read within permitted range 0x80001000 -> should be ALLOWED
    total_tests++;
    top->priv_lvl_i = 0; // U-mode
    top->access_type_i = 1; // Read
    top->addr_i = 0x80001000ULL;
    top->eval();
    if (top->allow_o == 1) {
        std::cout << "[PASS] Test 3: U-mode legal read within permitted PMP range (allow_o = 1)" << std::endl;
        passed_tests++;
    } else {
        std::cerr << "[FAIL] Test 3: Legal read blocked!" << std::endl;
    }

    // Test 4: U-mode write within permitted range 0x80001000 -> should be ALLOWED
    total_tests++;
    top->priv_lvl_i = 0; // U-mode
    top->access_type_i = 2; // Write
    top->addr_i = 0x80001000ULL;
    top->eval();
    if (top->allow_o == 1) {
        std::cout << "[PASS] Test 4: U-mode legal write within permitted PMP range (allow_o = 1)" << std::endl;
        passed_tests++;
    } else {
        std::cerr << "[FAIL] Test 4: Legal write blocked!" << std::endl;
    }

    // Test 5: U-mode execute within range -> should be BLOCKED (X bit = 0)
    total_tests++;
    top->priv_lvl_i = 0; // U-mode
    top->access_type_i = 4; // Execute
    top->addr_i = 0x80001000ULL;
    top->eval();
    if (top->allow_o == 0) {
        std::cout << "[PASS] Test 5: U-mode unauthorized execute blocked (Data Execution Prevention, allow_o = 0)" << std::endl;
        passed_tests++;
    } else {
        std::cerr << "[FAIL] Test 5: Execution allowed on non-executable region!" << std::endl;
    }

    // Test 6: U-mode access out-of-bounds 0x80005000 -> should be BLOCKED
    total_tests++;
    top->priv_lvl_i = 0; // U-mode
    top->access_type_i = 1; // Read
    top->addr_i = 0x80005000ULL;
    top->eval();
    if (top->allow_o == 0) {
        std::cout << "[PASS] Test 6: Out-of-bounds access blocked (Spatial isolation violation, allow_o = 0)" << std::endl;
        passed_tests++;
    } else {
        std::cerr << "[FAIL] Test 6: Out-of-bounds access permitted!" << std::endl;
    }

    std::cout << "------------------------------------------------------" << std::endl;
    std::cout << "Simulation Complete: " << passed_tests << "/" << total_tests << " verification tests PASSED!" << std::endl;
    std::cout << "======================================================" << std::endl;

    delete top;
    return (passed_tests == total_tests) ? 0 : 1;
}
