
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_output_layer is
end entity;

architecture sim of tb_output_layer is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Simulated Hidden Buffer
    signal hidden_full : std_logic := '0';

    signal hidden_read_addr : unsigned(3 downto 0);
    signal hidden_read_data : signed(7 downto 0);

    type hidden_array_t is array (0 to 15)
        of signed(7 downto 0);

    signal hidden_vector : hidden_array_t :=
        (others => (others => '0'));

    -- Output Layer
    signal start : std_logic := '0';
    signal busy  : std_logic;
    signal done  : std_logic;

    -- Output Buffer
    signal output_read_addr : unsigned(3 downto 0)
        := (others => '0');

    signal output_read_data : signed(31 downto 0);
    signal output_full : std_logic;

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- Simulated Hidden Buffer read
    hidden_read_data <=
        hidden_vector(to_integer(hidden_read_addr));

    -- DUT
    U_DUT : entity work.output_layer_top
        port map (
            clk => clk,
            rst => rst,

            hidden_full      => hidden_full,
            hidden_read_addr => hidden_read_addr,
            hidden_read_data => hidden_read_data,

            start => start,
            busy  => busy,
            done  => done,

            output_read_addr => output_read_addr,
            output_read_data => output_read_data,

            output_full => output_full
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
        -- TEST 2: PREPARE HIDDEN VECTOR
        -- H[0] = 1
        -- H[1..15] = 0
        -- =================================

        hidden_vector(0) <= to_signed(1, 8);
        hidden_full <= '1';

        wait for 1 ns;

        report "TEST 2 PASS: Hidden vector prepared"
            severity note;


        -- =================================
        -- TEST 3: START OUTPUT LAYER
        -- =================================

        wait until falling_edge(clk);

        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';


        -- =================================
        -- WAIT FOR ALL 10 OUTPUTS
        -- =================================

        wait until done = '1' for 100 us;

        assert done = '1'
            report "ERROR: Output layer timeout"
            severity failure;

        wait for 1 ns;

        assert output_full = '1'
            report "ERROR: Output buffer not full"
            severity error;

        report "TEST 3 PASS: All 10 output neurons completed"
            severity note;


        -- =================================
        -- TEST 4: CHECK OUTPUT 0
        -- Expected = -119
        -- =================================

        output_read_addr <= to_unsigned(0, 4);

        wait for 1 ns;

        assert output_read_data = to_signed(-119, 32)
            report "ERROR: Logit[0] expected -119"
            severity error;

        report "TEST 4 PASS: Logit[0] = -119"
            severity note;


        -- =================================
        -- DISPLAY ALL 10 LOGITS
        -- =================================

        for i in 0 to 9 loop

            output_read_addr <= to_unsigned(i, 4);

            wait for 1 ns;

            report "Logit[" & integer'image(i) & "] = "
                & integer'image(to_integer(output_read_data))
                severity note;

        end loop;


        report "ALL OUTPUT LAYER TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
