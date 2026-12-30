library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bias_memory is
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;

        read_req   : in  std_logic;
        read_addr  : in  unsigned(4 downto 0);

        bias_data  : out signed(31 downto 0);
        data_valid : out std_logic
    );
end entity bias_memory;


architecture rtl of bias_memory is

    -- Khai báo Component chu?n c?a IP bias_rom
    component bias_rom
        port (
            clka  : in std_logic;
            ena   : in std_logic;
            addra : in std_logic_vector(4 downto 0);
            douta : out std_logic_vector(31 downto 0)
        );
    end component;

    signal rom_enable : std_logic;
    signal rom_data   : std_logic_vector(31 downto 0);

    signal valid_reg  : std_logic := '0';

begin

    -- Disable ROM while reset is active
    rom_enable <= read_req and not rst;

    -- Instantiate Bias ROM IP
    U_BIAS_ROM : bias_rom
        port map (
            clka  => clk,
            ena   => rom_enable,
            addra => std_logic_vector(read_addr),
            douta => rom_data
        );

    -- Interpret ROM output as signed INT32
    bias_data <= signed(rom_data);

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