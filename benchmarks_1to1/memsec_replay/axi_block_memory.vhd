library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity axi_block_memory is
  port (
    s_aclk        : in  std_logic;
    s_aresetn     : in  std_logic;
    s_axi_awid    : in  std_logic_vector(5 downto 0);
    s_axi_awaddr  : in  std_logic_vector(31 downto 0);
    s_axi_awlen   : in  std_logic_vector(7 downto 0);
    s_axi_awsize  : in  std_logic_vector(2 downto 0);
    s_axi_awburst : in  std_logic_vector(1 downto 0);
    s_axi_awvalid : in  std_logic;
    s_axi_awready : out std_logic;
    s_axi_wdata   : in  std_logic_vector(63 downto 0);
    s_axi_wstrb   : in  std_logic_vector(7 downto 0);
    s_axi_wlast   : in  std_logic;
    s_axi_wvalid  : in  std_logic;
    s_axi_wready  : out std_logic;
    s_axi_bid     : out std_logic_vector(5 downto 0);
    s_axi_bresp   : out std_logic_vector(1 downto 0);
    s_axi_bvalid  : out std_logic;
    s_axi_bready  : in  std_logic;
    s_axi_arid    : in  std_logic_vector(5 downto 0);
    s_axi_araddr  : in  std_logic_vector(31 downto 0);
    s_axi_arlen   : in  std_logic_vector(7 downto 0);
    s_axi_arsize  : in  std_logic_vector(2 downto 0);
    s_axi_arburst : in  std_logic_vector(1 downto 0);
    s_axi_arvalid : in  std_logic;
    s_axi_arready : out std_logic;
    s_axi_rid     : out std_logic_vector(5 downto 0);
    s_axi_rdata   : out std_logic_vector(63 downto 0);
    s_axi_rresp   : out std_logic_vector(1 downto 0);
    s_axi_rlast   : out std_logic;
    s_axi_rvalid  : out std_logic;
    s_axi_rready  : in  std_logic
  );
end axi_block_memory;

architecture behavioral of axi_block_memory is
  constant MEM_WORDS : integer := 16384; -- 128 KB (16K x 64-bit)
  type ram_t is array (0 to MEM_WORDS - 1) of std_logic_vector(63 downto 0);
  signal ram : ram_t := (others => (others => '0'));

  function next_addr(
    addr  : unsigned(31 downto 0);
    size  : std_logic_vector(2 downto 0);
    len   : std_logic_vector(7 downto 0);
    burst : std_logic_vector(1 downto 0)
  ) return unsigned is
    variable step  : unsigned(31 downto 0);
    variable wrap_mask : unsigned(31 downto 0);
    variable nbeats : integer;
    variable sz_i   : integer;
  begin
    sz_i := to_integer(unsigned(size));
    step := to_unsigned(2**sz_i, 32);
    if burst = "10" then
      nbeats := to_integer(unsigned(len)) + 1;
      wrap_mask := to_unsigned(nbeats * (2**sz_i) - 1, 32);
      return (addr and (not wrap_mask)) or ((addr + step) and wrap_mask);
    elsif burst = "01" then
      return addr + step;
    else
      return addr;
    end if;
  end function;

  type wstate_t is (W_IDLE, W_DATA, W_RESP);
  signal wstate : wstate_t := W_IDLE;
  signal w_id   : std_logic_vector(5 downto 0) := (others => '0');
  signal w_addr : unsigned(31 downto 0) := (others => '0');
  signal w_size : std_logic_vector(2 downto 0) := (others => '0');
  signal w_len  : std_logic_vector(7 downto 0) := (others => '0');
  signal w_burst: std_logic_vector(1 downto 0) := (others => '0');

  type rstate_t is (R_IDLE, R_DATA);
  signal rstate : rstate_t := R_IDLE;
  signal r_id   : std_logic_vector(5 downto 0) := (others => '0');
  signal r_addr : unsigned(31 downto 0) := (others => '0');
  signal r_size : std_logic_vector(2 downto 0) := (others => '0');
  signal r_len  : std_logic_vector(7 downto 0) := (others => '0');
  signal r_burst: std_logic_vector(1 downto 0) := (others => '0');
  signal r_cnt  : integer range 0 to 255 := 0;
begin

  s_axi_awready <= '1' when wstate = W_IDLE else '0';
  s_axi_wready  <= '1' when wstate = W_DATA else '0';
  s_axi_bvalid  <= '1' when wstate = W_RESP else '0';
  s_axi_bid     <= w_id;
  s_axi_bresp   <= "00";

  s_axi_arready <= '1' when rstate = R_IDLE else '0';
  s_axi_rvalid  <= '1' when rstate = R_DATA else '0';
  s_axi_rid     <= r_id;
  s_axi_rresp   <= "00";
  s_axi_rlast   <= '1' when (rstate = R_DATA and r_cnt = to_integer(unsigned(r_len))) else '0';
  s_axi_rdata   <= ram(to_integer(r_addr(16 downto 3))) when rstate = R_DATA else (others => '0');

  process(s_aclk)
    variable word_idx : integer;
    variable word_val : std_logic_vector(63 downto 0);
  begin
    if rising_edge(s_aclk) then
      if s_aresetn = '0' then
        wstate <= W_IDLE;
        rstate <= R_IDLE;
        r_cnt  <= 0;
      else
        case wstate is
          when W_IDLE =>
            if s_axi_awvalid = '1' then
              w_id    <= s_axi_awid;
              w_addr  <= unsigned(s_axi_awaddr);
              w_size  <= s_axi_awsize;
              w_len   <= s_axi_awlen;
              w_burst <= s_axi_awburst;
              wstate  <= W_DATA;
            end if;
          when W_DATA =>
            if s_axi_wvalid = '1' then
              word_idx := to_integer(w_addr(16 downto 3));
              word_val := ram(word_idx);
              for b in 0 to 7 loop
                if s_axi_wstrb(b) = '1' then
                  word_val(8*b+7 downto 8*b) := s_axi_wdata(8*b+7 downto 8*b);
                end if;
              end loop;
              ram(word_idx) <= word_val;
              w_addr <= next_addr(w_addr, w_size, w_len, w_burst);
              if s_axi_wlast = '1' then
                wstate <= W_RESP;
              end if;
            end if;
          when W_RESP =>
            if s_axi_bready = '1' then
              wstate <= W_IDLE;
            end if;
        end case;

        case rstate is
          when R_IDLE =>
            if s_axi_arvalid = '1' then
              r_id    <= s_axi_arid;
              r_addr  <= unsigned(s_axi_araddr);
              r_size  <= s_axi_arsize;
              r_len   <= s_axi_arlen;
              r_burst <= s_axi_arburst;
              r_cnt   <= 0;
              rstate  <= R_DATA;
            end if;
          when R_DATA =>
            if s_axi_rready = '1' then
              if r_cnt = to_integer(unsigned(r_len)) then
                rstate <= R_IDLE;
              else
                r_cnt  <= r_cnt + 1;
                r_addr <= next_addr(r_addr, r_size, r_len, r_burst);
              end if;
            end if;
        end case;
      end if;
    end if;
  end process;
end behavioral;
