
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_memory_interface is
end entity;

architecture sim of tb_memory_interface is

    -- Clock and reset
    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Weight memory interface
    signal w_read_req  : std_logic := '0';
    signal w_read_addr : unsigned(10 downto 0)
        := (others => '0');

    signal w_data  : signed(7 downto 0);
    signal w_valid : std_logic;

    -- Bias memory interface
    signal b_read_req  : std_logic := '0';
    signal b_read_addr : unsigned(4 downto 0)
        := (others => '0');

    signal b_data  : signed(31 downto 0);
    signal b_valid : std_logic;

begin

    -- =====================================
    -- CLOCK: 100 MHz
    -- =====================================

    clk <= not clk after 5 ns;

    -- =====================================
    -- WEIGHT MEMORY
    -- =====================================

    U_WEIGHT_MEMORY : entity work.weight_memory
        port map (
            clk         => clk,
            rst         => rst,
            read_req    => w_read_req,
            read_addr   => w_read_addr,
            weight_data => w_data,
            data_valid  => w_valid
        );

    -- =====================================
    -- BIAS MEMORY
    -- =====================================

    U_BIAS_MEMORY : entity work.bias_memory
        port map (
            clk        => clk,
            rst        => rst,
            read_req   => b_read_req,
            read_addr  => b_read_addr,
            bias_data  => b_data,
            data_valid => b_valid
        );

    -- =====================================
    -- TEST SEQUENCE
    -- =====================================

    stimulus : process
    begin

        -- Reset
        wait for 25 ns;
        wait until falling_edge(clk);

        rst <= '0';

        -- =================================
        -- TEST 1: Weight address 1 = -2
        -- Bias address 0 = 2716
        -- =================================

        w_read_req  <= '1';
        w_read_addr <= to_unsigned(1, 11);

        b_read_req  <= '1';
        b_read_addr <= to_unsigned(0, 5);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert w_valid = '1'
            report "ERROR: Weight valid"
            severity error;

        assert b_valid = '1'
            report "ERROR: Bias valid"
            severity error;

        assert to_integer(w_data) = -2
            report "ERROR: Weight address 1"
            severity error;

        assert to_integer(b_data) = 2716
            report "ERROR: Bias address 0"
            severity error;

        report "TEST 1 PASS" severity note;

        -- End request
        wait until falling_edge(clk);

        w_read_req <= '0';
        b_read_req <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert w_valid = '0'
            report "ERROR: Weight valid did not clear"
            severity error;

        assert b_valid = '0'
            report "ERROR: Bias valid did not clear"
            severity error;

        -- =================================
        -- TEST 2: Negative bias
        -- Bias address 16 = -56
        -- =================================

        wait until falling_edge(clk);

        b_read_req  <= '1';
        b_read_addr <= to_unsigned(16, 5);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert b_valid = '1'
            report "ERROR: Bias valid"
            severity error;

        assert to_integer(b_data) = -56
            report "ERROR: Bias address 16"
            severity error;

        report "TEST 2 PASS" severity note;

        wait until falling_edge(clk);
        b_read_req <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- =================================
        -- TEST 3: W2 output 0, hidden 0
        -- Weight address 1024 = -63
        -- =================================

        wait until falling_edge(clk);

        w_read_req  <= '1';
        w_read_addr <= to_unsigned(1024, 11);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert w_valid = '1'
            report "ERROR: Weight valid"
            severity error;

        assert to_integer(w_data) = -63
            report "ERROR: Weight address 1024"
            severity error;

        report "TEST 3 PASS" severity note;

        wait until falling_edge(clk);
        w_read_req <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- =================================
        -- TEST 4: W2 output 1, hidden 0
        -- Weight address 1040 = 118
        -- =================================

        wait until falling_edge(clk);

        w_read_req  <= '1';
        w_read_addr <= to_unsigned(1040, 11);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert w_valid = '1'
            report "ERROR: Weight valid"
            severity error;

        assert to_integer(w_data) = 118
            report "ERROR: Weight address 1040"
            severity error;

        report "TEST 4 PASS" severity note;

        wait until falling_edge(clk);
        w_read_req <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- =================================
        -- TEST 5: Padding values
        -- =================================

        wait until falling_edge(clk);

        w_read_req  <= '1';
        w_read_addr <= to_unsigned(1184, 11);

        b_read_req  <= '1';
        b_read_addr <= to_unsigned(26, 5);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert w_valid = '1' and w_data = to_signed(0, 8)
            report "ERROR: Weight padding"
            severity error;

        assert b_valid = '1' and b_data = to_signed(0, 32)
            report "ERROR: Bias padding"
            severity error;

        report "TEST 5 PASS" severity note;

        report "ALL MEMORY INTERFACE TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture;
