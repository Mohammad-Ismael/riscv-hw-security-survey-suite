#include "Variane_verilator_wrap.h"
#include "verilated.h"
#include <cstdint>
#include <iostream>
#include <unordered_map>

int main(int argc, char** argv) {
  Verilated::commandArgs(argc, argv);
  Variane_verilator_wrap* top = new Variane_verilator_wrap;

  // Bare-metal RV64IMAC program at boot_addr = 0x80000000:
  // 0x80000000: 00500113  addi  x2, x0, 5        (RTID = 5)
  // 0x80000004: 7c211073  csrrw x0, 0x7c2, x2    (write Servas CSR_E_MSID_0 / RTID = 5)
  // 0x80000008: 7c2021f3  csrrs x3, 0x7c2, x0    (read back CSR_E_MSID_0 into x3)
  // 0x8000000c: 00010237  lui   x4, 0x10         (x4 = 0x00010000)
  // 0x80000010: 00323023  sd    x3, 0(x4)        (store CSR_E_MSID_0 value to AXI4)
  // 0x80000014: 0000006f  jal   x0, 0            (halt loop)
  std::unordered_map<uint64_t, uint64_t> mem;
  mem[0x80000000ULL] = (0x7c211073ULL << 32) | 0x00500113ULL;
  mem[0x80000008ULL] = (0x00010237ULL << 32) | 0x7c2021f3ULL;
  mem[0x80000010ULL] = (0x0000006fULL << 32) | 0x00323023ULL;

  top->clk_i = 0;
  top->rst_ni = 0;
  top->boot_addr_i = 0x80000000ULL;
  top->hart_id_i = 0;

  // AXI4 slave state
  bool ar_active = false;
  uint64_t ar_addr = 0;
  uint8_t ar_len = 0;
  uint8_t ar_id = 0;
  uint8_t ar_beat = 0;

  bool aw_active = false;
  uint64_t aw_addr = 0;
  uint8_t aw_id = 0;
  bool b_pending = false;

  int ar_count = 0;
  int aw_count = 0;
  uint64_t written_rtid = 0;

  for (int cyc = 0; cyc < 1000; ++cyc) {
    if (cyc == 10) top->rst_ni = 1;

    top->aw_ready_i = (!b_pending) ? 1 : 0;
    top->w_ready_i  = (!b_pending) ? 1 : 0;
    top->b_valid_i  = b_pending ? 1 : 0;
    top->b_id_i     = aw_id;
    top->b_resp_i   = 0;

    top->ar_ready_i = (!ar_active) ? 1 : 0;
    top->r_valid_i  = ar_active ? 1 : 0;
    top->r_id_i     = ar_id;
    top->r_resp_i   = 0;
    top->r_last_i   = (ar_active && ar_beat == ar_len) ? 1 : 0;
    uint64_t raddr = (ar_addr + uint64_t(ar_beat) * 8ULL) & ~7ULL;
    top->r_data_i   = mem.count(raddr) ? mem[raddr] : 0x0000001300000013ULL;

    top->clk_i = 1;
    top->eval();

    if (top->rst_ni) {
      if (top->ar_valid_o && top->ar_ready_i) {
        ar_active = true;
        ar_addr = top->ar_addr_o;
        ar_len  = top->ar_len_o;
        ar_id   = top->ar_id_o;
        ar_beat = 0;
        ar_count++;
      } else if (ar_active && top->r_ready_o) {
        if (ar_beat == ar_len) ar_active = false;
        else ar_beat++;
      }

      if (b_pending && top->b_ready_o) {
        b_pending = false;
      }
      if (top->aw_valid_o && top->aw_ready_i) {
        aw_active = true;
        aw_addr = top->aw_addr_o;
        aw_id   = top->aw_id_o;
        aw_count++;
      }
      if (top->w_valid_o && top->w_ready_i) {
        if (aw_addr == 0x00010000ULL || (top->aw_valid_o && top->aw_addr_o == 0x00010000ULL)) {
          written_rtid = top->w_data_o;
        }
        mem[(aw_active ? aw_addr : top->aw_addr_o) & ~7ULL] = top->w_data_o;
        if (top->w_last_o) {
          aw_active = false;
          b_pending = true;
        }
      }
    }

    top->clk_i = 0;
    top->eval();

    if (written_rtid == 0x5ULL && !b_pending && aw_count > 0 && cyc > 100) {
      break;
    }
  }

  std::cout << "======================================================================\n";
  std::cout << "  Servas! (CVA6 + RVAS) Verilator Simulation Report\n";
  std::cout << "======================================================================\n";
  std::cout << "[TEST]     Bare-metal RV64IMAC boot from 0x80000000 -> csrrw CSR_E_MSID_0 (0x7c2)=0x5 -> csrrs -> sd 0x00010000\n";
  std::cout << "[OBSERVED] AXI4 reads (AR)=" << ar_count
            << ", AXI4 writes (AW)=" << aw_count
            << ", Stored RTID (CSR_E_MSID_0) value = 0x" << std::hex << written_rtid << std::dec << "\n";

  int rc = 1;
  if (ar_count > 0 && aw_count > 0 && written_rtid == 0x5ULL) {
    std::cout << "[VERDICT]  PASS: Servas! CVA6+RVAS booted, wrote/read CSR_E_MSID_0 (0x7c2), and committed RTID=0x5 via AXI4.\n";
    rc = 0;
  } else {
    std::cout << "[VERDICT]  FAIL: Servas! CVA6+RVAS did not commit expected CSR_E_MSID_0 (0x7c2) value.\n";
  }
  std::cout << "======================================================================\n";

  delete top;
  return rc;
}
