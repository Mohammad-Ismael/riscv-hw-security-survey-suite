  watchdog: process begin
    wait for 1 ms; report "TIMEOUT" severity failure;
  end process;
  experiment: process
    variable rejected: boolean := false;
    procedure tick is begin wait until rising_edge(ClkxC); end;
    procedure idle is begin for j in 1 to 64 loop tick; end loop; end;
    procedure store(value: natural) is
    begin
      s_axi_awaddr <= x"40000080"; s_axi_awsize <= "011"; s_axi_awlen <= x"07";
      s_axi_awburst <= "01"; s_axi_awvalid <= '1';
      loop tick; exit when s_axi_awready='1'; end loop;
      s_axi_awvalid <= '0'; s_axi_wvalid <= '1'; s_axi_wstrb <= x"ff";
      for i in 0 to 7 loop
        s_axi_wdata <= std_logic_vector(to_unsigned(value+i,64));
        if i=7 then s_axi_wlast <= '1'; end if;
        loop tick; exit when s_axi_wready='1'; end loop;
      end loop;
      s_axi_wvalid <= '0'; s_axi_wlast <= '0';
      loop tick; exit when s_axi_bvalid='1'; end loop;
      assert s_axi_bresp="00" report "write failure" severity failure;
      report "STORE " & integer'image(value); idle;
    end;
    procedure check(value: natural; replay: boolean) is
      variable errors,oldbeats: natural := 0;
    begin
      s_axi_araddr <= x"40000080"; s_axi_arsize <= "011"; s_axi_arlen <= x"07";
      s_axi_arburst <= "01"; s_axi_arvalid <= '1';
      loop tick; exit when s_axi_arready='1'; end loop;
      s_axi_arvalid <= '0';
      for i in 0 to 7 loop
        loop tick; exit when s_axi_rvalid='1'; end loop;
        assert (s_axi_rlast='1' and i=7) or (s_axi_rlast='0' and i<7) report "burst length" severity failure;
        if replay then
          report "REPLAY beat=" & integer'image(i) & " resp=" & to_hstring(s_axi_rresp) & " data=" & to_hstring(s_axi_rdata);
        end if;
        if s_axi_rresp="10" then errors:=errors+1;
        else assert s_axi_rresp="00" report "invalid response" severity failure; end if;
        if s_axi_rdata=std_logic_vector(to_unsigned(256+i,64)) then oldbeats:=oldbeats+1; end if;
        if not replay then
          assert s_axi_rresp="00" and s_axi_rdata=std_logic_vector(to_unsigned(value+i,64)) report "control mismatch" severity failure;
        end if;
      end loop;
      report "READ expected=" & integer'image(value) & " replay=" & boolean'image(replay) & " SLVERR=" & integer'image(errors) & " old_data=" & integer'image(oldbeats);
      if replay then rejected:=errors=8; end if;
      idle;
    end;
  begin
    wait until rising_edge(RstxRB); idle;
    store(256); check(256,false);
    snapshot<='1'; tick; snapshot<='0';
    store(512); check(512,false);
    stale<='1'; tick; check(256,true);
    stale<='0'; tick; check(512,false);
    report "CONTROL RESTORED";
    assert rejected report "not all replay beats rejected" severity failure;
    report "REPLAY TEST PASS";
    wait;
  end process;
end Behavioral;
