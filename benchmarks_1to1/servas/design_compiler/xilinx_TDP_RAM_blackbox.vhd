library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.memsec_pkg.all;

-- Blackbox stub for MEMSEC dual-port FPGA BRAM (matching sram_blackbox.sv)
entity xilinx_TDP_RAM is
  generic(
    ADDR_WIDTH : integer := 32;
    DATA_WIDTH : integer := 64;
    ENTRIES    : integer := 32
    );
  port(
    clk   : in  std_logic;
    addra : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
    addrb : in  std_logic_vector(ADDR_WIDTH-1 downto 0);
    dina  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
    dinb  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
    wea   : in  std_logic;
    web   : in  std_logic;
    ena   : in  std_logic;
    enb   : in  std_logic;
    douta : out std_logic_vector(DATA_WIDTH-1 downto 0);
    doutb : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end xilinx_TDP_RAM;

architecture blackbox of xilinx_TDP_RAM is
begin
end blackbox;
