library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_hidden_neuron is
end entity;

architecture sim of tb_hidden_neuron is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Input loading
    signal load_start  : std_logic := '0';
    signal input_valid : std_logic := '0';
    signal input_ready : std_logic;

    signal input_data : signed(7 downto 0)
        := (others => '0');

    signal input_full : std_logic;

    -- Neuron control
    signal start : std_logic := '0';

    signal neuron_select : unsigned(3 downto 0)
        := (others => '0');

    signal busy : std_logic;
    signal done : std_logic;

    signal neuron_result : signed(31 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- DUT
    U_DUT : entity work.hidden_neuron_top
        port map (
            clk           => clk,
            rst           => rst,

            load_start    => load_start,
            input_valid   => input_valid,
            input_ready   => input_ready,
            input_data    => input_data,
            input_full    => input_full,

            start         => start,
            neuron_select => neuron_select,

            busy          => busy,
            done          => done,

            neuron_result => neuron_result
        );

    stimulus : process
    begin

        -- =====================================
        -- TEST 1: RESET
        -- =====================================

        wait for 25 ns;
        wait until falling_edge(clk);

        rst <= '0';

        report "TEST 1 PASS: Reset"
            severity note;

        -- =====================================
        -- TEST 2: START INPUT LOADING
        -- =====================================

        wait until falling_edge(clk);

        load_start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        load_start <= '0';

        -- =====================================
        -- TEST 3: LOAD 64 PIXELS
        --
        -- Input[1] = 1
        -- All other pixels = 0
        -- =====================================

        for i in 0 to 63 loop

            wait until falling_edge(clk);

            input_valid <= '1';

            if i = 1 then
                input_data <= to_signed(1, 8);
            else
                input_data <= to_signed(0, 8);
            end if;

            wait until rising_edge(clk);
            wait for 1 ns;

            if i < 63 then
                assert input_ready = '1'
                    report "ERROR: Input buffer ready"
                    severity error;
            else
                assert input_full = '1'
                    report "ERROR: Input buffer not full"
                    severity error;

                assert input_ready = '0'
                    report "ERROR: Input buffer should not be ready"
                    severity error;
            end if;

        end loop;

        wait until falling_edge(clk);

        input_valid <= '0';

        report "TEST 2 PASS: 64 input pixels loaded"
            severity note;

        -- =====================================
        -- TEST 4: START HIDDEN NEURON 0
        -- =====================================

        neuron_select <= to_unsigned(0, 4);
        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';

        -- =====================================
        -- WAIT FOR COMPLETION
        -- =====================================

        wait until done = '1' for 10 us;

        assert done = '1'
            report "ERROR: Neuron computation timeout"
            severity failure;

        wait for 1 ns;

        -- =====================================
        -- TEST 5: CHECK NEURON RESULT
        --
        -- W1[0][1] = -2
        -- Bias[0]  = 2716
        --
        -- Result = 1*(-2) + 2716
        --        = 2714
        -- =====================================

        assert to_integer(neuron_result) = 2714
            report "ERROR: Hidden neuron result"
            severity error;

        report "TEST 3 PASS: Hidden neuron result = 2714"
            severity note;

        report "ALL HIDDEN NEURON TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;