
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_output_buffer is
end entity;

architecture sim of tb_output_buffer is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal clear : std_logic := '0';

    signal write_en : std_logic := '0';

    signal write_addr : unsigned(3 downto 0)
        := (others => '0');

    signal write_data : signed(31 downto 0)
        := (others => '0');

    signal buffer_full : std_logic;

    signal read_addr : unsigned(3 downto 0)
        := (others => '0');

    signal read_data : signed(31 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- DUT
    U_OUTPUT_BUFFER : entity work.output_buffer
        port map (
            clk => clk,
            rst => rst,

            clear => clear,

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
            report "ERROR: Buffer should be empty"
            severity error;

        report "TEST 1 PASS: Reset"
            severity note;


        -- =================================
        -- TEST 2: WRITE 10 LOGITS
        -- L[i] = i * 100 - 500
        -- =================================

        for i in 0 to 9 loop

            wait until falling_edge(clk);

            write_en <= '1';

            write_addr <= to_unsigned(i, 4);

            write_data <= to_signed(i * 100 - 500, 32);

            wait until rising_edge(clk);
            wait for 1 ns;

            if i < 9 then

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

        report "TEST 2 PASS: 10 logits written"
            severity note;


        -- =================================
        -- TEST 3: READ LOGIT 0
        -- Expected = -500
        -- =================================

        read_addr <= to_unsigned(0, 4);

        wait for 1 ns;

        assert read_data = to_signed(-500, 32)
            report "ERROR: Logit 0"
            severity error;

        report "TEST 3 PASS: Logit[0] = -500"
            severity note;


        -- =================================
        -- TEST 4: READ LOGIT 5
        -- Expected = 0
        -- =================================

        read_addr <= to_unsigned(5, 4);

        wait for 1 ns;

        assert read_data = to_signed(0, 32)
            report "ERROR: Logit 5"
            severity error;

        report "TEST 4 PASS: Logit[5] = 0"
            severity note;


        -- =================================
        -- TEST 5: READ LOGIT 9
        -- Expected = 400
        -- =================================

        read_addr <= to_unsigned(9, 4);

        wait for 1 ns;

        assert read_data = to_signed(400, 32)
            report "ERROR: Logit 9"
            severity error;

        report "TEST 5 PASS: Logit[9] = 400"
            severity note;


        -- =================================
        -- TEST 6: INVALID ADDRESS
        -- Address 10 is not valid
        -- =================================

        read_addr <= to_unsigned(10, 4);

        wait for 1 ns;

        assert read_data = to_signed(0, 32)
            report "ERROR: Invalid address handling"
            severity error;

        report "TEST 6 PASS: Invalid address"
            severity note;


        -- =================================
        -- TEST 7: CLEAR
        -- =================================

        wait until falling_edge(clk);

        clear <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert buffer_full = '0'
            report "ERROR: Buffer clear"
            severity error;

        report "TEST 7 PASS: Clear buffer"
            severity note;


        report "ALL OUTPUT BUFFER TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
