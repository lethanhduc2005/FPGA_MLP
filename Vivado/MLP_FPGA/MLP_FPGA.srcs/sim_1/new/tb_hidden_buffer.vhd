
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_hidden_buffer is
end entity;

architecture sim of tb_hidden_buffer is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal clear : std_logic := '0';

    signal write_en   : std_logic := '0';
    signal write_addr : unsigned(3 downto 0)
        := (others => '0');

    signal write_data : signed(7 downto 0)
        := (others => '0');

    signal buffer_full : std_logic;

    signal read_addr : unsigned(3 downto 0)
        := (others => '0');

    signal read_data : signed(7 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- DUT
    U_HIDDEN_BUFFER : entity work.hidden_buffer
        port map (
            clk         => clk,
            rst         => rst,

            clear       => clear,

            write_en   => write_en,
            write_addr => write_addr,
            write_data => write_data,

            buffer_full => buffer_full,

            read_addr => read_addr,
            read_data => read_data
        );


    stimulus : process
    begin

        -- =================================
        -- TEST 1: RESET
        -- =================================

        wait for 25 ns;

        wait until falling_edge(clk);

        rst <= '0';

        wait for 1 ns;

        assert buffer_full = '0'
            report "ERROR: Buffer should not be full"
            severity error;

        report "TEST 1 PASS: Reset"
            severity note;


        -- =================================
        -- TEST 2: WRITE 16 ACTIVATIONS
        --
        -- H[i] = i - 8
        -- =================================

        for i in 0 to 15 loop

            wait until falling_edge(clk);

            write_en <= '1';

            write_addr <= to_unsigned(i, 4);

            write_data <= to_signed(i - 8, 8);

            wait until rising_edge(clk);
            wait for 1 ns;

            if i < 15 then

                assert buffer_full = '0'
                    report "ERROR: Buffer full too early"
                    severity error;

            else

                assert buffer_full = '1'
                    report "ERROR: Buffer not full"
                    severity error;

            end if;

        end loop;

        wait until falling_edge(clk);

        write_en <= '0';

        report "TEST 2 PASS: 16 activations written"
            severity note;


        -- =================================
        -- TEST 3: READ H[0]
        -- Expected = -8
        -- =================================

        read_addr <= to_unsigned(0, 4);

        wait for 1 ns;

        assert read_data = to_signed(-8, 8)
            report "ERROR: H[0]"
            severity error;

        report "TEST 3 PASS: H[0] = -8"
            severity note;


        -- =================================
        -- TEST 4: READ H[8]
        -- Expected = 0
        -- =================================

        read_addr <= to_unsigned(8, 4);

        wait for 1 ns;

        assert read_data = to_signed(0, 8)
            report "ERROR: H[8]"
            severity error;

        report "TEST 4 PASS: H[8] = 0"
            severity note;


        -- =================================
        -- TEST 5: READ H[15]
        -- Expected = 7
        -- =================================

        read_addr <= to_unsigned(15, 4);

        wait for 1 ns;

        assert read_data = to_signed(7, 8)
            report "ERROR: H[15]"
            severity error;

        report "TEST 5 PASS: H[15] = 7"
            severity note;


        -- =================================
        -- TEST 6: CLEAR BUFFER
        -- =================================

        wait until falling_edge(clk);

        clear <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert buffer_full = '0'
            report "ERROR: Buffer clear"
            severity error;

        report "TEST 6 PASS: Clear buffer"
            severity note;


        -- =================================
        -- FINISH
        -- =================================

        report "ALL HIDDEN BUFFER TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
