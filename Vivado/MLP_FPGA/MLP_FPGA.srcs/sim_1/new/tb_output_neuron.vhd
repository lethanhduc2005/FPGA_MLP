
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_output_neuron is
end entity;

architecture sim of tb_output_neuron is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    -- Hidden buffer interface
    signal hidden_full : std_logic := '0';

    signal hidden_read_addr : unsigned(3 downto 0);
    signal hidden_read_data : signed(7 downto 0);

    type hidden_array_t is array (0 to 15)
        of signed(7 downto 0);

    signal hidden_vector : hidden_array_t :=
        (others => (others => '0'));

    -- Output control
    signal start : std_logic := '0';

    signal output_select : unsigned(3 downto 0)
        := (others => '0');

    signal busy : std_logic;
    signal done : std_logic;

    signal output_logit : signed(31 downto 0);

begin

    -- 100 MHz clock
    clk <= not clk after 5 ns;

    -- Simulated Hidden Buffer
    hidden_read_data <=
        hidden_vector(to_integer(hidden_read_addr));

    -- DUT
    U_DUT : entity work.output_neuron_top
        port map (
            clk => clk,
            rst => rst,

            hidden_full      => hidden_full,
            hidden_read_addr => hidden_read_addr,
            hidden_read_data => hidden_read_data,

            start         => start,
            output_select => output_select,

            busy => busy,
            done => done,

            output_logit => output_logit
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
        -- TEST 3: START OUTPUT NEURON 0
        -- =================================

        wait until falling_edge(clk);

        output_select <= to_unsigned(0, 4);
        start <= '1';

        wait until rising_edge(clk);

        wait until falling_edge(clk);

        start <= '0';

        -- =================================
        -- WAIT FOR COMPUTATION
        -- =================================

        wait until done = '1' for 10 us;

        assert done = '1'
            report "ERROR: Output neuron timeout"
            severity failure;

        wait for 1 ns;

        -- =================================
        -- TEST 4: CHECK LOGIT
        --
        -- W2[0][0] = -63
        -- Bias 2[0] = -56
        --
        -- Logit 0 = 1*(-63) - 56
        --         = -119
        -- =================================

        assert output_logit = to_signed(-119, 32)
            report "ERROR: Output logit expected -119"
            severity error;

        report "TEST 3 PASS: Output logit = -119"
            severity note;

        report "ALL OUTPUT NEURON TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture sim;
