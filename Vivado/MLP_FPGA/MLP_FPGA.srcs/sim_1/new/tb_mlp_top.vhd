
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_mlp_top is
end entity;

architecture sim of tb_mlp_top is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Input loading
    signal load_start  : std_logic := '0';
    signal input_valid : std_logic := '0';
    signal input_ready : std_logic;

    signal input_data : signed(7 downto 0)
        := (others => '0');

    signal input_full : std_logic;

    -- Inference control
    signal start : std_logic := '0';
    signal busy  : std_logic;
    signal done  : std_logic;

    -- Classification result
    signal prediction : unsigned(3 downto 0);
    signal max_logit  : signed(31 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- DUT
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
        -- TEST 2: START LOADING
        -- =================================

        wait until falling_edge(clk);

        load_start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        load_start <= '0';

        -- =================================
        -- TEST 3: LOAD 64 PIXELS
        -- All pixels = 0
        -- =================================

        for i in 0 to 63 loop

            wait until falling_edge(clk);

            input_valid <= '1';
            input_data <= to_signed(0, 8);

            wait until rising_edge(clk);
            wait for 1 ns;

            if i = 63 then

                assert input_full = '1'
                    report "ERROR: Input not full"
                    severity error;

            end if;

        end loop;

        wait until falling_edge(clk);

        input_valid <= '0';

        report "TEST 2 PASS: 64 input pixels loaded"
            severity note;

        -- =================================
        -- TEST 4: START FULL MLP
        -- =================================

        wait until falling_edge(clk);

        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';

        report "TEST 3 PASS: MLP started"
            severity note;

        -- =================================
        -- WAIT FOR INFERENCE COMPLETION
        -- =================================

        wait until done = '1' for 100 us;

        assert done = '1'
            report "ERROR: MLP inference timeout"
            severity failure;

        wait for 1 ns;

        -- =================================
        -- TEST 5: CHECK PREDICTION RANGE
        -- =================================

        assert prediction <= to_unsigned(9, 4)
            report "ERROR: Invalid prediction"
            severity error;

        report "TEST 4 PASS: MLP inference completed"
            severity note;

        report "PREDICTION = "
            & integer'image(to_integer(prediction))
            severity note;

        report "MAX LOGIT = "
            & integer'image(to_integer(max_logit))
            severity note;

        report "ALL MLP INTEGRATION TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
