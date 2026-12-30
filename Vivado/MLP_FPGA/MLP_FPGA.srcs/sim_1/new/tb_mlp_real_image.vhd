
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

use work.mlp_test_vector_pkg.all;

entity tb_mlp_real_image is
end entity;

architecture sim of tb_mlp_real_image is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal load_start  : std_logic := '0';
    signal input_valid : std_logic := '0';
    signal input_ready : std_logic;

    signal input_data : signed(7 downto 0)
        := (others => '0');

    signal input_full : std_logic;

    signal start : std_logic := '0';
    signal busy  : std_logic;
    signal done  : std_logic;

    signal prediction : unsigned(3 downto 0);
    signal max_logit  : signed(31 downto 0);

begin

    clk <= not clk after 5 ns;

    -- Full MLP
    U_MLP : entity work.mlp_top
        port map (
            clk => clk,
            rst => rst,

            load_start  => load_start,
            input_valid => input_valid,
            input_ready => input_ready,
            input_data  => input_data,
            input_full  => input_full,

            start => start,
            busy  => busy,
            done  => done,

            prediction => prediction,
            max_logit  => max_logit
        );

    stimulus : process
    begin

        -- =================================
        -- TEST 1: RESET
        -- =================================

        wait for 25 ns;
        wait until falling_edge(clk);

        rst <= '0';

        report "TEST 1 PASS: Reset"
            severity note;

        -- =================================
        -- TEST 2: START INPUT LOADING
        -- =================================

        wait until falling_edge(clk);

        load_start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        load_start <= '0';

        -- =================================
        -- TEST 3: LOAD REAL IMAGE
        -- =================================

        for i in 0 to 63 loop

            wait until falling_edge(clk);

            assert input_ready = '1'
                report "ERROR: Input buffer not ready"
                severity error;

            input_valid <= '1';
            input_data <= TEST_PIXELS(i);

            wait until rising_edge(clk);

        end loop;

        wait until falling_edge(clk);

        input_valid <= '0';

        wait for 1 ns;

        assert input_full = '1'
            report "ERROR: Input buffer not full"
            severity error;

        report "TEST 2 PASS: Real image loaded"
            severity note;

        -- =================================
        -- TEST 4: START FULL MLP
        -- =================================

        wait until falling_edge(clk);

        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';

        report "TEST 3 PASS: Inference started"
            severity note;

        -- =================================
        -- WAIT FOR INFERENCE
        -- =================================

        wait until done = '1' for 100 us;

        assert done = '1'
            report "ERROR: Inference timeout"
            severity failure;

        wait for 1 ns;

        -- =================================
        -- TEST 5: CHECK PREDICTION
        -- =================================

        assert to_integer(prediction) =
               EXPECTED_PREDICTION

            report "ERROR: Prediction mismatch"
            severity error;

        assert max_logit =
               to_signed(EXPECTED_MAX_LOGIT, 32)

            report "ERROR: Maximum logit mismatch"
            severity error;

        report "ACTUAL DIGIT = "
            & integer'image(EXPECTED_LABEL)
            severity note;

        report "PREDICTION = "
            & integer'image(to_integer(prediction))
            severity note;

        report "MAX LOGIT = "
            & integer'image(to_integer(max_logit))
            severity note;

        report "EXPECTED PREDICTION = "
            & integer'image(EXPECTED_PREDICTION)
            severity note;

        report "EXPECTED MAX LOGIT = "
            & integer'image(EXPECTED_MAX_LOGIT)
            severity note;

        report "ALL REAL IMAGE TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
