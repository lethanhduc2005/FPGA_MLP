library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity weight_memory is
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;

        read_req   : in  std_logic;
        read_addr  : in  unsigned(10 downto 0);

        weight_data  : out signed(7 downto 0);
        data_valid   : out std_logic
    );
end entity weight_memory;


architecture rtl of weight_memory is

    -- Khai báo Component chu?n c?a IP weight_rom
    component weight_rom
        port (
            clka  : in std_logic;
            ena   : in std_logic;
            addra : in std_logic_vector(10 downto 0);
            douta : out std_logic_vector(7 downto 0)
        );
    end component;

    signal rom_enable : std_logic;
    signal rom_data   : std_logic_vector(7 downto 0);

    signal valid_reg  : std_logic := '0';

begin

    -- Disable ROM while reset is active
    rom_enable <= read_req and not rst;

    -- Instantiate Weight ROM IP
    U_WEIGHT_ROM : weight_rom
        port map (
            clka  => clk,
            ena   => rom_enable,
            addra => std_logic_vector(read_addr),
            douta => rom_data
        );

    -- Interpret ROM output as signed INT8
    weight_data <= signed(rom_data);

    -- Track the one-cycle read latency
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then
                valid_reg <= '0';
            else
                valid_reg <= read_req;
            end if;

        end if;
    end process;

    data_valid <= valid_reg;

end architecture rtl;