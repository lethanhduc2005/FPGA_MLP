library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mac_engine is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;

        clear_acc : in  std_logic;
        mac_en    : in  std_logic;

        bias_en   : in  std_logic;
        bias_in   : in  signed(31 downto 0);

        x_in      : in  signed(7 downto 0);
        w_in      : in  signed(7 downto 0);

        acc_out   : out signed(31 downto 0)
    );
end entity mac_engine;

architecture rtl of mac_engine is

    signal acc_reg : signed(31 downto 0) := (others => '0');

    -- Ép Vivado tổng hợp phép nhân cộng vào DSP48E1 thay vì LUT + CARRY4
    attribute use_dsp : string;
    attribute use_dsp of acc_reg : signal is "yes";

begin

    process(clk)
        variable product_v : signed(15 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc_reg <= (others => '0');
            elsif clear_acc = '1' then
                acc_reg <= (others => '0');
            elsif bias_en = '1' then
                acc_reg <= acc_reg + bias_in;
            elsif mac_en = '1' then
                product_v := x_in * w_in;
                acc_reg <= acc_reg + resize(product_v, 32);
            end if;
        end if;
    end process;

    acc_out <= acc_reg;

end architecture rtl;