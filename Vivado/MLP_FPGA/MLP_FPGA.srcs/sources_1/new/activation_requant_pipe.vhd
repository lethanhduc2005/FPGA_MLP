library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity activation_requant_pipe is
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;

        -- Input handshake
        in_valid   : in  std_logic;
        acc_in     : in  signed(31 downto 0);

        -- Output handshake
        out_valid  : out std_logic;
        hidden_out : out signed(7 downto 0)
    );
end entity activation_requant_pipe;

architecture rtl of activation_requant_pipe is

    -- Fixed-point parameters
    constant C_M1      : signed(31 downto 0) := to_signed(2678870, 32);
    constant C_ROUND   : signed(63 downto 0) := to_signed(1073741824, 64);
    constant C_ZERO_64 : signed(63 downto 0) := (others => '0');
    constant C_MAX_64  : signed(63 downto 0) := to_signed(127, 64);

    -- Stage 0: Input register (ngắt đường găng từ mac_engine vào DSP48E1)
    signal acc_in_reg  : signed(31 downto 0) := (others => '0');
    signal valid_s0    : std_logic := '0';

    -- Stage 1: Multiplication
    signal product_reg : signed(63 downto 0) := (others => '0');
    signal valid_s1    : std_logic := '0';

    -- Stage 2: Rounding + Shift
    signal shifted_reg : signed(63 downto 0) := (others => '0');
    signal valid_s2    : std_logic := '0';

    -- Stage 3: ReLU + Saturation
    signal hidden_reg  : signed(7 downto 0)  := (others => '0');
    signal valid_s3    : std_logic := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                acc_in_reg  <= (others => '0');
                product_reg <= (others => '0');
                shifted_reg <= (others => '0');
                hidden_reg  <= (others => '0');

                valid_s0 <= '0';
                valid_s1 <= '0';
                valid_s2 <= '0';
                valid_s3 <= '0';
            else
                -- Stage 0: Capture accumulator
                valid_s0 <= in_valid;
                if in_valid = '1' then
                    acc_in_reg <= acc_in;
                end if;

                -- Stage 1: Q31 Multiplication
                valid_s1 <= valid_s0;
                if valid_s0 = '1' then
                    product_reg <= acc_in_reg * C_M1;
                end if;

                -- Stage 2: Rounding + Shift
                valid_s2 <= valid_s1;
                if valid_s1 = '1' then
                    shifted_reg <= shift_right(product_reg + C_ROUND, 31);
                end if;

                -- Stage 3: ReLU + Saturation
                valid_s3 <= valid_s2;
                if valid_s2 = '1' then
                    if shifted_reg < C_ZERO_64 then
                        hidden_reg <= to_signed(0, 8);
                    elsif shifted_reg > C_MAX_64 then
                        hidden_reg <= to_signed(127, 8);
                    else
                        hidden_reg <= resize(shifted_reg, 8);
                    end if;
                end if;
            end if;
        end if;
    end process;

    out_valid  <= valid_s3;
    hidden_out <= hidden_reg;

end architecture rtl;