
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_activation_requant_pipe is
end entity;

architecture sim of tb_activation_requant_pipe is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal in_valid : std_logic := '0';

    signal acc_in : signed(31 downto 0)
        := (others => '0');

    signal out_valid : std_logic;
    signal hidden_out : signed(7 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    U_DUT : entity work.activation_requant_pipe
        port map (
            clk => clk,
            rst => rst,

            in_valid => in_valid,
            acc_in   => acc_in,

            out_valid  => out_valid,
            hidden_out => hidden_out
        );


    stimulus : process
    begin

        -- =================================
        -- RESET
        -- =================================

        wait for 20 ns;
        wait until falling_edge(clk);

        rst <= '0';


        -- =================================
        -- TEST 1: ACC = 2714
        -- Expected output = 3
        -- =================================

        wait until falling_edge(clk);

        acc_in <= to_signed(2714, 32);
        in_valid <= '1';

        -- Stage 0: Capture ACC
        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '0'
            report "ERROR: Valid asserted too early"
            severity error;

        -- Remove input valid
        wait until falling_edge(clk);

        in_valid <= '0';

        -- Stage 1: Multiplication
        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '0'
            report "ERROR: Stage 1 latency"
            severity error;

        -- Stage 2: Rounding + Shift
        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '0'
            report "ERROR: Stage 2 latency"
            severity error;

        -- Stage 3: ReLU + Saturation
        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '1'
            report "ERROR: Output valid missing"
            severity error;

        assert hidden_out = to_signed(3, 8)
            report "ERROR: 2714 should produce 3"
            severity error;

        report "TEST 1 PASS: 2714 -> 3, latency = 4 stages"
            severity note;


        -- =================================
        -- TEST 2: NEGATIVE INPUT
        -- Expected = 0
        -- =================================

        wait until falling_edge(clk);

        acc_in <= to_signed(-100, 32);
        in_valid <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '0'
            report "ERROR: Negative stage 0"
            severity error;

        wait until falling_edge(clk);
        in_valid <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '0'
            report "ERROR: Negative stage 1"
            severity error;

        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '0'
            report "ERROR: Negative stage 2"
            severity error;

        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '1'
            report "ERROR: Negative output valid"
            severity error;

        assert hidden_out = to_signed(0, 8)
            report "ERROR: Negative input must become zero"
            severity error;

        report "TEST 2 PASS: Negative input -> 0"
            severity note;


        -- =================================
        -- TEST 3: SATURATION
        -- Expected = 127
        -- =================================

        wait until falling_edge(clk);

        acc_in <= to_signed(2147483647, 32);
        in_valid <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        wait until falling_edge(clk);
        in_valid <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        wait until rising_edge(clk);
        wait for 1 ns;

        wait until rising_edge(clk);
        wait for 1 ns;

        assert out_valid = '1'
            report "ERROR: Saturation output valid"
            severity error;

        assert hidden_out = to_signed(127, 8)
            report "ERROR: Saturation expected 127"
            severity error;

        report "TEST 3 PASS: Saturation = 127"
            severity note;


        report "ALL PIPELINE TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
