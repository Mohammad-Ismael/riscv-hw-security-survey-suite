"""Connect the generated Rocket core, with idle side channels."""
import re
from pathlib import Path
header = Path('dut.v').read_text().split('module Rocket(')[1].split(');')[0]
signals = dict(clk='clk', reset='reset', io_imem_resp_valid='issue',
               io_imem_resp_bits_data_0='insn', io_dmem_resp_valid='resp',
               io_dmem_resp_bits_has_data='resp', io_dmem_resp_bits_dfi='tag',
               io_dmem_resp_bits_cmd='cmd', io_dmem_resp_bits_tag='rd',
               io_dmem_resp_bits_typ='typ', io_dmem_resp_bits_data="64'h5a",
               io_dmem_resp_bits_data_word_bypass="64'h5a")
ones = {'io_imem_resp_bits_mask', 'io_dmem_req_ready', 'io_dmem_ordered',
        'io_fpu_fcsr_rdy', 'io_host_pcr_resp_ready', 'io_host_ipi_req_ready'}
inputs = re.findall(r'\binput\s*(?:\[[^\]]*\])?\s*(\w+)', re.sub('//.*','',header))
assert signals.keys() <= set(inputs)
ports = []
for name in inputs:
    value = signals.get(name, "'1" if name in ones else "'0")
    ports.append(f'.{name}({value})')
Path('ports.svh').write_text(',\n'.join(ports)+'\n')
