
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity input_buffer is

    port (
        clk         : in  std_logic;
        rst         : in  std_logic;

        load_start  : in  std_logic;

        input_valid : in  std_logic;
        input_ready : out std_logic;

        input_data  : in  signed(7 downto 0);
        input_full  : out std_logic;

        read_addr   : in  unsigned(5 downto 0);
        read_data   : out signed(7 downto 0)
    );

end entity input_buffer;


architecture rtl of input_buffer is

    -- 64 registers, each 8 bits
    type input_array_t is array (0 to 63)
        of signed(7 downto 0);

    signal mem : input_array_t;

    -- Count accepted input samples: 0 to 64
    signal input_count : integer range 0 to 64 := 0;

    signal full_reg : std_logic := '0';

begin

    -- =====================================
    -- INPUT READY
    -- =====================================

    input_ready <= '1' when input_count < 64
                   else '0';

    -- =====================================
    -- INPUT FULL
    -- =====================================

    input_full <= full_reg;

    -- =====================================
    -- WRITE INPUT BUFFER
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                input_count <= 0;
                full_reg <= '0';

            elsif load_start = '1' then

                -- Prepare to load a new image
                input_count <= 0;
                full_reg <= '0';

            elsif input_valid = '1'
                  and input_count < 64 then

                -- Store incoming pixel
                mem(input_count) <= input_data;

                if input_count = 63 then

                    input_count <= 64;
                    full_reg <= '1';

                else

                    input_count <= input_count + 1;

                end if;

            end if;

        end if;

    end process;

    -- =====================================
    -- ASYNCHRONOUS READ
    -- =====================================

    read_data <= mem(to_integer(read_addr));

end architecture rtl;
