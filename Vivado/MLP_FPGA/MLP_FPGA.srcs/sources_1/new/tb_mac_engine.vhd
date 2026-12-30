
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_mac_engine is
end entity;

architecture sim of tb_mac_engine is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal clear_acc : std_logic := '0';
    signal mac_en    : std_logic := '0';

    signal bias_en : std_logic := '0';

    signal bias_in : signed(31 downto 0)
        := (others => '0');

    signal x_in : signed(7 downto 0)
        := (others => '0');

    signal w_in : signed(7 downto 0)
        := (others => '0');

    signal acc_out : signed(31 downto 0);

begin

    clk <= not clk after 5 ns;

    U_MAC : entity work.mac_engine
        port map (
            clk       => clk,
            rst       => rst,
            clear_acc => clear_acc,
            mac_en    => mac_en,
            bias_en   => bias_en,
            bias_in   => bias_in,
            x_in      => x_in,
            w_in      => w_in,
            acc_out   => acc_out
        );

    stimulus : process
    begin

        -- RESET
        wait for 25 ns;
        wait until falling_edge(clk);

        rst <= '0';

        -- TEST 1: CLEAR
        clear_acc <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert acc_out = to_signed(0, 32)
            report "ERROR: Clear accumulator"
            severity error;

        report "TEST 1 PASS: Clear"
            severity note;

        -- TEST 2: 64 MAC operations
        wait until falling_edge(clk);

        clear_acc <= '0';
        mac_en <= '1';

        x_in <= to_signed(1, 8);
        w_in <= to_signed(2, 8);

        for i in 0 to 63 loop
            wait until rising_edge(clk);
            wait for 1 ns;
        end loop;

        assert acc_out = to_signed(128, 32)
            report "ERROR: 64 MAC"
            severity error;

        report "TEST 2 PASS: 64 MAC = 128"
            severity note;

        -- TEST 3: NEGATIVE MULTIPLICATION
        wait until falling_edge(clk);

        mac_en <= '0';
        clear_acc <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        clear_acc <= '0';
        mac_en <= '1';

        x_in <= to_signed(-5, 8);
        w_in <= to_signed(3, 8);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert acc_out = to_signed(-15, 32)
            report "ERROR: Negative multiplication"
            severity error;

        report "TEST 3 PASS: -5 * 3 = -15"
            severity note;

        -- TEST 4: ADD POSITIVE PRODUCT
        wait until falling_edge(clk);

        x_in <= to_signed(4, 8);
        w_in <= to_signed(2, 8);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert acc_out = to_signed(-7, 32)
            report "ERROR: Signed accumulation"
            severity error;

        report "TEST 4 PASS: Signed accumulation"
            severity note;

        -- TEST 5: CLEAR AND ADD BIAS
        wait until falling_edge(clk);

        mac_en <= '0';
        clear_acc <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        clear_acc <= '0';
        bias_en <= '1';

        bias_in <= to_signed(2716, 32);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert acc_out = to_signed(2716, 32)
            report "ERROR: Bias addition"
            severity error;

        report "TEST 5 PASS: Bias addition"
            severity note;

        -- TEST 6: COMPLETE NEURON SUM
        -- -6 + 2716 = 2710

        wait until falling_edge(clk);

        bias_en <= '0';
        clear_acc <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        clear_acc <= '0';
        mac_en <= '1';

        x_in <= to_signed(3, 8);
        w_in <= to_signed(-2, 8);

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        mac_en <= '0';
        bias_en <= '1';
        bias_in <= to_signed(2716, 32);

        wait until rising_edge(clk);
        wait for 1 ns;

        assert acc_out = to_signed(2710, 32)
            report "ERROR: Complete neuron sum"
            severity error;

        report "TEST 6 PASS: Dot product + Bias = 2710"
            severity note;

        report "ALL MAC ENGINE TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
