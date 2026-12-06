#include "Vibex_top.h"
#include "verilated.h"
#include <cstdint>
#include <iostream>
#include <unordered_map>

int main(int argc, char** argv) {
  Verilated::commandArgs(argc, argv);
  Vibex_top* top = new Vibex_top;

  // Simple instruction & data memory
  std::unordered_map<uint32_t, uint32_t> imem;
  // Boot at 0x00100080:
  // 0x00100080: 00500093  addi  x1, x0, 5
  // 0x00100084: 00708113  addi  x2, x1, 7
  // 0x00100088: 00000197  auipc x3, 0         (valid PCC-derived capability, LD=1)
  // 0x0010008c: 0001a203  lw    x4, 0(x3)     (authorized capability load)
  // 0x00100090: 200102b7  lui   x5, 0x20010   (untagged integer pointer, tag=0)
  // 0x00100094: 0022a023  sw    x2, 0(x5)     (blocked by CHERIoT tag check -> trap)
  // 0x00100098: 0000006f  jal   x0, 0
  imem[0x00100080] = 0x00500093;
  imem[0x00100084] = 0x00708113;
  imem[0x00100088] = 0x00000197;
  imem[0x0010008c] = 0x0001a203;
  imem[0x00100090] = 0x200102b7;
  imem[0x00100094] = 0x0022a023;
  imem[0x00100098] = 0x0000006f;

  std::unordered_map<uint32_t, uint64_t> dmem;

  top->clk_i = 0;
  top->rst_ni = 0;
  top->test_en_i = 0;
  top->cheri_pmode_i = 1;
  top->cheri_tsafe_en_i = 1;
  top->hart_id_i = 0;
  top->boot_addr_i = 0x00100000;
  top->fetch_enable_i = 0x5; // IbexMuBiOn = 4'b0101
  top->scramble_key_valid_i = 0;
  top->debug_req_i = 0;
  top->irq_software_i = 0;
  top->irq_timer_i = 0;
  top->irq_external_i = 0;
  top->irq_fast_i = 0;
  top->irq_nm_i = 0;
  top->scan_rst_ni = 1;

  bool instr_gnt_q = false;
  uint32_t instr_addr_q = 0;
  bool data_gnt_q = false;
  bool data_we_q = false;
  uint32_t data_addr_q = 0;
  uint64_t data_wdata_q = 0;

  int instr_fetches = 0;
  int data_writes = 0;
  int data_reads = 0;
  uint32_t written_val = 0;

  for (int cyc = 0; cyc < 100; ++cyc) {
    if (cyc == 5) top->rst_ni = 1;

    top->instr_gnt_i = top->instr_req_o;
    top->instr_rvalid_i = instr_gnt_q;
    top->instr_rdata_i = imem.count(instr_addr_q) ? imem[instr_addr_q] : 0x00000013;
    top->instr_err_i = 0;

    top->data_gnt_i = top->data_req_o;
    top->data_rvalid_i = data_gnt_q;
    top->data_rdata_i = dmem.count(data_addr_q) ? dmem[data_addr_q] : 0;
    top->data_err_i = 0;
    top->tsmap_rdata_i = 0;

    top->clk_i = 1;
    top->eval();

    if (top->rst_ni) {
      if (top->instr_req_o) instr_fetches++;
      if (top->data_req_o && top->data_we_o) {
        data_writes++;
        written_val = static_cast<uint32_t>(top->data_wdata_o & 0xFFFFFFFFULL);
        dmem[top->data_addr_o] = top->data_wdata_o;
      } else if (top->data_req_o && !top->data_we_o) {
        data_reads++;
      }
    }

    instr_gnt_q = top->instr_req_o && top->rst_ni;
    instr_addr_q = top->instr_addr_o;
    data_gnt_q = top->data_req_o && top->rst_ni;
    data_we_q = top->data_we_o;
    data_addr_q = top->data_addr_o;
    data_wdata_q = top->data_wdata_o;

    top->clk_i = 0;
    top->eval();
  }

  std::cout << "=== CHERIoT-Ibex Verilator Spatial Safety & Capability Enforcement Test ===" << std::endl;
  std::cout << "  Test Sequence at 0x00100080 (RV32E + CHERIoTEn=1, CheriPPLBC=1, CheriTBRE=1):" << std::endl;
  std::cout << "    [1] auipc x3, 0 + lw x4, 0(x3)       -> Authorized load via valid PCC-derived capability" << std::endl;
  std::cout << "    [2] lui x5, 0x20010 + sw x2, 0(x5)   -> Forged untagged integer pointer store (tag=0)" << std::endl;
  std::cout << "  Observed Results:" << std::endl;
  std::cout << "    - Instruction fetches (instr_req_o)  : " << instr_fetches << std::endl;
  std::cout << "    - Authorized data reads (lw via PCC) : " << data_reads << " (expected >= 1)" << std::endl;
  std::cout << "    - Unauthorized data writes (sw tag=0): " << data_writes << " (expected 0; blocked by capability tag check -> trap)" << std::endl;
  std::cout << "    - Data value leaked to memory        : " << written_val << " (expected 0)" << std::endl;

  bool pass = (instr_fetches > 0 && data_reads > 0 && data_writes == 0);
  std::cout << (pass ? "  [VERDICT] PASS: Valid capability load succeeded and untagged-pointer store was hardware-blocked."
                     : "  [VERDICT] FAIL: Unexpected memory access behavior.") << std::endl;

  delete top;
  return pass ? 0 : 1;
}
