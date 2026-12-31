"""Derive a test-only AXI RAM with snapshot reads. Leave both source trees intact."""
from pathlib import Path
repo=Path('../../../repositories/memsec/repo')
ram=Path('../axi_block_memory.vhd').read_text()
ram=ram.replace('    s_aclk        : in',"""    snapshot, stale : in std_logic;
    s_aclk        : in""").replace('  signal ram : ram_t', '  signal saved : ram_t;\n  signal ram : ram_t')
ram=ram.replace('  s_axi_rdata   <= ram','''  s_axi_rdata <= saved(to_integer(r_addr(16 downto 3))) when stale='1' and rstate=R_DATA else ram''')
ram=ram.replace('        case wstate is',"""        if snapshot='1' then
          assert wstate=W_IDLE and rstate=R_IDLE report "snapshot busy" severity failure;
          saved <= ram;
        end if;
        if stale='1' and rstate=R_DATA and s_axi_rready='1' then
          if saved(to_integer(r_addr(16 downto 3))) /= ram(to_integer(r_addr(16 downto 3))) then
            report "STALE DIFFERENT beat";
          end if;
        end if;
        case wstate is""")
Path('ram.vhd').write_text(ram)
tb=(repo/'tb/tb_rw_blockram.vhd').read_text().split('  rw_testcase : process')[0]
tb=tb.replace('use work.tb_utils_pkg.all;','').replace('tb_rw_blockram','replay_tb')
tb=tb.replace('  signal RstxRB : std_logic;',"""  signal RstxRB : std_logic := '0';
  signal snapshot, stale : std_logic := '0';""")
tb=tb.replace('s_aclk        => ClkxC,','snapshot => snapshot, stale => stale, s_aclk => ClkxC,')
tb=tb.replace('MEMSEC : entity work.memsec','uut : entity work.memsec_tectree_ascon')
tb=tb.replace('      CRYPTO_CONFIG        => CRYPTO_CONFIG,','').replace('DATA_BLOCK_SIZE      => DATA_BLOCK_SIZE,','DATA_BLOCK_SIZE      => DATA_BLOCK_SIZE').replace('      BLOCKS_PER_SECTOR    => BLOCKS_PER_SECTOR','')
Path('test.vhd').write_text(tb+Path('../stimulus.vhd.inc').read_text())
# VHDL-2008 naming compatibility, applied only in this build.
import re
for file in (repo/'hdl').rglob('*.vhd*'):
    path=Path('src')/file.relative_to(repo/'hdl')
    path.parent.mkdir(parents=True, exist_ok=True)
    src=file.read_text(encoding='latin1')
    src=re.sub(r'\bwork(?=\s*:\s*process)', 'proc_work', src, flags=re.I)
    src=re.sub(r'end process work;', 'end process proc_work;',src,flags=re.I)
    src=re.sub(r'\brelease\b','release_i',src, flags=re.I)
    if file.name=='memsec_tectree_ascon.vhd':
        src=re.sub(r'\bmin\(', 'work.memsec_functions.min(',src)
    if file.name=='rate_converter.vhd':
        src=src.replace('    data_reg : entity work.register_stage',"""    signal joined_in, joined_out : std_logic_vector(IN_DATA_WIDTH downto 0);
  begin
    joined_in <= in_last & in_data;
    out_data <= joined_out(IN_DATA_WIDTH-1 downto 0);
    out_last <= joined_out(IN_DATA_WIDTH);
    data_reg : entity work.register_stage""")
        for side in ['in','out']:
            src=re.sub(side+r'_data\(IN_DATA_WIDTH-1 downto 0\).*?\n.*?=> '+side+'_last,',side+'_data => joined_'+side+',',src)
    if file.name=='memsec_tectree_ascon.vhd':
        # Passive handshake monitor. Does not drive any DUT signal.
        pos=src.lower().rindex('end ')
        src=src[:pos]+"""monitor_replay: process(s_axi_aclk) begin
  if rising_edge(s_axi_aclk) and dec_to_init.valid='1' and dec_to_init_ready='1' and dec_to_init.error='1' then
    report "INTERNAL AUTH ERROR";
  end if;
end process;
"""+src[pos:]
    path.write_text(src, encoding='latin1')
