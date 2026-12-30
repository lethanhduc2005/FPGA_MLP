
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_argmax is
end entity;

architecture sim of tb_argmax is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Output Buffer
    signal clear : std_logic := '0';

    signal write_en : std_logic := '0';

    signal write_addr : unsigned(3 downto 0)
        := (others => '0');

    signal write_data : signed(31 downto 0)
        := (others => '0');

    signal output_full : std_logic;

    signal read_addr : unsigned(3 downto 0);
    signal read_data : signed(31 downto 0);

    -- Argmax
    signal start : std_logic := '0';

    signal busy : std_logic;
    signal done : std_logic;

    signal class_index : unsigned(3 downto 0);
    signal max_logit : signed(31 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- =====================================
    -- OUTPUT BUFFER
    -- =====================================

    U_OUTPUT_BUFFER : entity work.output_buffer
        port map (
            clk => clk,
            rst => rst,

            clear => clear,

            write_en => write_en,
            write_addr => write_addr,
            write_data => write_data,

            buffer_full => output_full,

            read_addr => read_addr,
            read_data => read_data
        );

    -- =====================================
    -- ARGMAX
    -- =====================================

    U_ARGMAX : entity work.argmax
        port map (
            clk => clk,
            rst => rst,

            start => start,
            output_full => output_full,

            read_addr => read_addr,
            read_data => read_data,

            busy => busy,
            done => done,

            class_index => class_index,
            max_logit => max_logit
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
        -- TEST 2: WRITE 10 LOGITS
        -- =================================

        for i in 0 to 9 loop

            wait until falling_edge(clk);

            write_en <= '1';
            write_addr <= to_unsigned(i, 4);

            case i is

                when 0 =>
                    write_data <= to_signed(-119, 32);

                when 1 =>
                    write_data <= to_signed(-532, 32);

                when 2 =>
                    write_data <= to_signed(-257, 32);

                when 3 =>
                    write_data <= to_signed(13, 32);

                when 4 =>
                    write_data <= to_signed(15, 32);

                when 5 =>
                    write_data <= to_signed(277, 32);

                when 6 =>
                    write_data <= to_signed(-117, 32);

                when 7 =>
                    write_data <= to_signed(-95, 32);

                when 8 =>
                    write_data <= to_signed(-262, 32);

                when 9 =>
                    write_data <= to_signed(510, 32);

                when others =>
                    write_data <= (others => '0');

            end case;

            wait until rising_edge(clk);
            wait for 1 ns;

        end loop;

        wait until falling_edge(clk);
        write_en <= '0';

        assert output_full = '1'
            report "ERROR: Output buffer not full"
            severity error;

        report "TEST 2 PASS: 10 logits loaded"
            severity note;


        -- =================================
        -- TEST 3: START ARGMAX
        -- =================================

        wait until falling_edge(clk);

        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';


        -- =================================
        -- WAIT FOR RESULT
        -- =================================

        wait until done = '1' for 5 us;

        assert done = '1'
            report "ERROR: Argmax timeout"
            severity failure;

        wait for 1 ns;


        -- =================================
        -- TEST 4: CHECK PREDICTION
        -- =================================

        assert class_index = to_unsigned(9, 4)
            report "ERROR: Expected class 9"
            severity error;

        assert max_logit = to_signed(510, 32)
            report "ERROR: Expected maximum logit 510"
            severity error;

        report "TEST 3 PASS: Prediction = 9"
            severity note;

        report "Maximum logit = 510"
            severity note;


        report "ALL ARGMAX TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
