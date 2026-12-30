
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity output_buffer is

    port (
        clk : in std_logic;
        rst : in std_logic;

        clear : in std_logic;

        write_en   : in std_logic;
        write_addr : in unsigned(3 downto 0);
        write_data : in signed(31 downto 0);

        buffer_full : out std_logic;

        read_addr : in unsigned(3 downto 0);
        read_data : out signed(31 downto 0)
    );

end entity output_buffer;


architecture rtl of output_buffer is

    -- 10 registers, each 32 bits
    type output_array_t is array (0 to 9)
        of signed(31 downto 0);

    signal mem : output_array_t;

    -- Track which logits have been written
    signal valid_map : std_logic_vector(9 downto 0)
        := (others => '0');

begin

    -- =====================================
    -- WRITE OUTPUT BUFFER
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                valid_map <= (others => '0');

            elsif clear = '1' then

                valid_map <= (others => '0');

            elsif write_en = '1' then

                if to_integer(write_addr) <= 9 then

                    mem(to_integer(write_addr))
                        <= write_data;

                    valid_map(to_integer(write_addr))
                        <= '1';

                end if;

            end if;

        end if;

    end process;


    -- =====================================
    -- BUFFER FULL
    -- =====================================

    buffer_full <= '1' when valid_map = "1111111111"
                   else '0';


    -- =====================================
    -- ASYNCHRONOUS READ
    -- =====================================
-- ASYNCHRONOUS READ

process(read_addr, mem)
begin

    if to_integer(read_addr) <= 9 then

        read_data <= mem(to_integer(read_addr));

    else

        read_data <= (others => '0');

    end if;

end process;

end architecture rtl;
