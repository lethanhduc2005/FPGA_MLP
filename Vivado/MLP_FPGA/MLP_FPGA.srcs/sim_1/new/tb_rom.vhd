library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_rom is
end entity;

architecture sim of tb_rom is

    -- Khai báo Component chu?n theo m?u .vho c?a Vivado
    component weight_rom
        port (
            clka  : in std_logic;
            ena   : in std_logic;
            addra : in std_logic_vector(10 downto 0);
            douta : out std_logic_vector(7 downto 0)
        );
    end component;

    component bias_rom
        port (
            clka  : in std_logic;
            ena   : in std_logic;
            addra : in std_logic_vector(4 downto 0);
            douta : out std_logic_vector(31 downto 0)
        );
    end component;

    -- Clock and enable
    signal clk : std_logic := '0';

    signal w_ena : std_logic := '0';
    signal b_ena : std_logic := '0';

    -- Weight ROM interface
    signal w_addr : std_logic_vector(10 downto 0) := (others => '0');
    signal w_dout : std_logic_vector(7 downto 0);

    -- Bias ROM interface
    signal b_addr : std_logic_vector(4 downto 0) := (others => '0');
    signal b_dout : std_logic_vector(31 downto 0);

begin

    -- =====================================
    -- CLOCK: 100 MHz (10 ns period)
    -- =====================================
    clk <= not clk after 5 ns;

    -- =====================================
    -- WEIGHT ROM
    -- =====================================
    U_WEIGHT_ROM : weight_rom
        port map (
            clka  => clk,
            ena   => w_ena,
            addra => w_addr,
            douta => w_dout
        );

    -- =====================================
    -- BIAS ROM
    -- =====================================
    U_BIAS_ROM : bias_rom
        port map (
            clka  => clk,
            ena   => b_ena,
            addra => b_addr,
            douta => b_dout
        );

    -- =====================================
    -- TEST SEQUENCE
    -- =====================================
    stimulus : process
    begin

        wait for 17 ns;

        w_ena <= '1';
        b_ena <= '1';

        -- ---------------------------------
        -- TEST 1: Weight[0] and Bias[0]
        -- ---------------------------------
        wait until falling_edge(clk);

        w_addr <= std_logic_vector(to_unsigned(0, 11));
        b_addr <= std_logic_vector(to_unsigned(0, 5));

        wait until rising_edge(clk);
        wait for 1 ns;

        assert to_integer(signed(w_dout)) = 0
            report "ERROR: Weight address 0"
            severity error;

        assert to_integer(signed(b_dout)) = 2716
            report "ERROR: Bias address 0"
            severity error;

        report "TEST 1 PASS: Weight[0], Bias[0]"
            severity note;

        -- ---------------------------------
        -- TEST 2: Negative weight and bias
        -- ---------------------------------
        wait until falling_edge(clk);

        w_addr <= std_logic_vector(to_unsigned(1, 11));
        b_addr <= std_logic_vector(to_unsigned(16, 5));

        wait until rising_edge(clk);
        wait for 1 ns;

        assert to_integer(signed(w_dout)) = -2
            report "ERROR: Weight address 1"
            severity error;

        assert to_integer(signed(b_dout)) = -56
            report "ERROR: Bias address 16"
            severity error;

        report "TEST 2 PASS: Negative Weight and Bias"
            severity note;

        -- Disable Bias ROM for remaining tests
        b_ena <= '0';

        -- ---------------------------------
        -- TEST 3: W1 neuron 1, input 0
        -- Address = 1*64 + 0 = 64
        -- ---------------------------------
        wait until falling_edge(clk);

        w_addr <= std_logic_vector(to_unsigned(64, 11));

        wait until rising_edge(clk);
        wait for 1 ns;

        assert to_integer(signed(w_dout)) = 0
            report "ERROR: Weight address 64"
            severity error;

        report "TEST 3 PASS: W1 address 64"
            severity note;

        -- ---------------------------------
        -- TEST 4: W2 output 0, hidden 0
        -- Address = 1024
        -- ---------------------------------
        wait until falling_edge(clk);

        w_addr <= std_logic_vector(to_unsigned(1024, 11));

        wait until rising_edge(clk);
        wait for 1 ns;

        assert to_integer(signed(w_dout)) = -63
            report "ERROR: Weight address 1024"
            severity error;

        report "TEST 4 PASS: W2 address 1024"
            severity note;

        -- ---------------------------------
        -- TEST 5: W2 output 1, hidden 0
        -- Address = 1024 + 16 = 1040
        -- ---------------------------------
        wait until falling_edge(clk);

        w_addr <= std_logic_vector(to_unsigned(1040, 11));

        wait until rising_edge(clk);
        wait for 1 ns;

        assert to_integer(signed(w_dout)) = 118
            report "ERROR: Weight address 1040"
            severity error;

        report "TEST 5 PASS: W2 address 1040"
            severity note;

        -- ---------------------------------
        -- TEST 6: Padding memory = 0
        -- ---------------------------------
        w_ena <= '1';
        b_ena <= '1';

        wait until falling_edge(clk);

        w_addr <= std_logic_vector(to_unsigned(1184, 11));
        b_addr <= std_logic_vector(to_unsigned(26, 5));

        wait until rising_edge(clk);
        wait for 1 ns;

        assert to_integer(signed(w_dout)) = 0
            report "ERROR: Weight padding"
            severity error;

        assert to_integer(signed(b_dout)) = 0
            report "ERROR: Bias padding"
            severity error;

        report "TEST 6 PASS: Padding values"
            severity note;

        report "ALL ROM TESTS PASSED!"
            severity note;

        stop;
        wait;

    end process;

end architecture;