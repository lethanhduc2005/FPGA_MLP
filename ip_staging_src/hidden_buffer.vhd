
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hidden_buffer is

    port (
        clk       : in std_logic;
        rst       : in std_logic;

        clear     : in std_logic;

        write_en   : in std_logic;
        write_addr : in unsigned(3 downto 0);
        write_data : in signed(7 downto 0);

        buffer_full : out std_logic;

        read_addr : in unsigned(3 downto 0);
        read_data : out signed(7 downto 0)
    );

end entity hidden_buffer;


architecture rtl of hidden_buffer is

    -- 16 registers, each 8 bits
    type hidden_array_t is array (0 to 15)
        of signed(7 downto 0);

    signal mem : hidden_array_t;

    -- Track which neurons have been written
    signal valid_map : std_logic_vector(15 downto 0)
        := (others => '0');

begin

    -- =====================================
    -- WRITE MEMORY
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                valid_map <= (others => '0');

            elsif clear = '1' then

                valid_map <= (others => '0');

            elsif write_en = '1' then

                mem(to_integer(write_addr)) <= write_data;

                valid_map(to_integer(write_addr)) <= '1';

            end if;

        end if;

    end process;


    -- =====================================
    -- BUFFER FULL
    -- =====================================

    buffer_full <= '1' when valid_map = x"FFFF"
                   else '0';


    -- =====================================
    -- ASYNCHRONOUS READ
    -- =====================================

    read_data <= mem(to_integer(read_addr));

end architecture rtl;
