
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_input_buffer is
end entity;

architecture sim of tb_input_buffer is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal load_start  : std_logic := '0';

    signal input_valid : std_logic := '0';
    signal input_ready : std_logic;

    signal input_data : signed(7 downto 0)
        := (others => '0');

    signal input_full : std_logic;

    signal read_addr : unsigned(5 downto 0)
        := (others => '0');

    signal read_data : signed(7 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- DUT
    U_INPUT_BUFFER : entity work.input_buffer
        port map (
            clk         => clk,
            rst         => rst,

            load_start  => load_start,

            input_valid => input_valid,
            input_ready => input_ready,

            input_data  => input_data,
            input_full  => input_full,

            read_addr   => read_addr,
            read_data   => read_data
        );

    stimulus : process
    begin

        -- =================================
        -- TEST 1: RESET
        -- =================================

        wait for 25 ns;
        wait until falling_edge(clk);

        rst <= '0';

        assert input_ready = '1'
            report "ERROR: Input buffer not ready"
            severity error;

        report "TEST 1 PASS: Reset and ready"
            severity note;

        -- =================================
        -- TEST 2: START NEW IMAGE
        -- =================================

        wait until falling_edge(clk);

        load_start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        wait until falling_edge(clk);

        load_start <= '0';

        report "TEST 2 PASS: Load start"
            severity note;

        -- =================================
        -- TEST 3: LOAD 64 INPUTS
        -- Store values 0 to 63
        -- =================================

        for i in 0 to 63 loop

            wait until falling_edge(clk);

            input_valid <= '1';
            input_data <= to_signed(i, 8);

            wait until rising_edge(clk);
            wait for 1 ns;

            assert input_ready = '1'
                or i = 63
                report "ERROR: Input ready"
                severity error;

        end loop;

        wait until falling_edge(clk);

        input_valid <= '0';

        wait for 1 ns;

        assert input_full = '1'
            report "ERROR: Buffer not full"
            severity error;

        assert input_ready = '0'
            report "ERROR: Ready should be low"
            severity error;

        report "TEST 3 PASS: Loaded 64 inputs"
            severity note;

        -- =================================
        -- TEST 4: READ INPUT[0]
        -- Expected = 0
        -- =================================

        read_addr <= to_unsigned(0, 6);

        wait for 1 ns;

        assert read_data = to_signed(0, 8)
            report "ERROR: Input address 0"
            severity error;

        report "TEST 4 PASS: Input[0]"
            severity note;

        -- =================================
        -- TEST 5: READ INPUT[1]
        -- Expected = 1
        -- =================================

        read_addr <= to_unsigned(1, 6);

        wait for 1 ns;

        assert read_data = to_signed(1, 8)
            report "ERROR: Input address 1"
            severity error;

        -- =================================
        -- TEST 6: READ INPUT[63]
        -- Expected = 63
        -- =================================

        read_addr <= to_unsigned(63, 6);

        wait for 1 ns;

        assert read_data = to_signed(63, 8)
            report "ERROR: Input address 63"
            severity error;

        report "TEST 6 PASS: Input[63]"
            severity note;

        -- =================================
        -- TEST 7: LOAD NEW IMAGE
        -- =================================

        wait until falling_edge(clk);

        load_start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert input_full = '0'
            report "ERROR: Buffer full after restart"
            severity error;

        assert input_ready = '1'
            report "ERROR: Buffer not ready after restart"
            severity error;

        report "TEST 7 PASS: Buffer reset for new image"
            severity note;

        report "ALL INPUT BUFFER TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
