
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_hidden_layer is
end entity;

architecture sim of tb_hidden_layer is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Input loading
    signal load_start  : std_logic := '0';
    signal input_valid : std_logic := '0';
    signal input_ready : std_logic;

    signal input_data : signed(7 downto 0)
        := (others => '0');

    signal input_full : std_logic;

    -- Hidden layer control
    signal start : std_logic := '0';
    signal busy  : std_logic;
    signal done  : std_logic;

    -- Hidden buffer read
    signal hidden_read_addr : unsigned(3 downto 0)
        := (others => '0');

    signal hidden_read_data : signed(7 downto 0);
    signal hidden_full : std_logic;

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- DUT
    U_DUT : entity work.hidden_layer_top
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

            hidden_read_addr => hidden_read_addr,
            hidden_read_data => hidden_read_data,
            hidden_full      => hidden_full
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
        -- TEST 3: LOAD 64 INPUT PIXELS
        -- Input[1] = 1
        -- Other inputs = 0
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

            if i = 63 then

                assert input_full = '1'
                    report "ERROR: Input buffer not full"
                    severity error;

            end if;

        end loop;

        wait until falling_edge(clk);
        input_valid <= '0';

        report "TEST 2 PASS: 64 input pixels loaded"
            severity note;

        -- =====================================
        -- TEST 4: START COMPLETE HIDDEN LAYER
        -- =====================================

        wait until falling_edge(clk);

        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';

        -- =====================================
        -- WAIT FOR ALL 16 NEURONS
        -- =====================================

        wait until done = '1' for 100 us;

        assert done = '1'
            report "ERROR: Hidden layer timeout"
            severity failure;

        wait for 1 ns;

        assert hidden_full = '1'
            report "ERROR: Hidden buffer not full"
            severity error;

        report "TEST 3 PASS: All 16 hidden neurons completed"
            severity note;

        -- =====================================
        -- TEST 5: READ HIDDEN[0]
        -- Expected = 3
        -- =====================================

        hidden_read_addr <= to_unsigned(0, 4);

        wait for 1 ns;

        assert hidden_read_data = to_signed(3, 8)
            report "ERROR: Hidden H[0] expected 3"
            severity error;

        report "TEST 4 PASS: H[0] = 3"
            severity note;

        -- =====================================
        -- DISPLAY ALL 16 ACTIVATIONS
        -- =====================================

        for i in 0 to 15 loop

            hidden_read_addr <= to_unsigned(i, 4);

            wait for 1 ns;

            report "H[" & integer'image(i) & "] = "
                & integer'image(to_integer(hidden_read_data))
                severity note;

        end loop;

        -- =====================================
        -- FINISH
        -- =====================================

        report "ALL HIDDEN LAYER TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
