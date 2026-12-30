
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity argmax is

    port (
        clk : in std_logic;
        rst : in std_logic;

        start       : in std_logic;
        output_full : in std_logic;

        -- Output Buffer read interface
        read_addr : out unsigned(3 downto 0);
        read_data : in signed(31 downto 0);

        busy : out std_logic;
        done : out std_logic;

        -- Prediction
        class_index : out unsigned(3 downto 0);
        max_logit   : out signed(31 downto 0)
    );

end entity argmax;


architecture rtl of argmax is

    type state_t is (
        IDLE,
        ADDR_WAIT,
        SCAN,
        ST_DONE,
        WAIT_START_LOW
    );

    signal state : state_t := IDLE;

    -- Current logit index: 0 to 9
    signal index_reg : unsigned(3 downto 0)
        := (others => '0');

    -- Largest logit found so far
    signal max_value_reg : signed(31 downto 0)
        := (others => '0');

    -- Index of largest logit
    signal max_index_reg : unsigned(3 downto 0)
        := (others => '0');

begin

    -- =====================================
    -- OUTPUT BUFFER INTERFACE
    -- =====================================

    read_addr <= index_reg;

    -- =====================================
    -- OUTPUT RESULT
    -- =====================================

    class_index <= max_index_reg;
    max_logit <= max_value_reg;

    busy <= '0' when state = IDLE
            else '1';

    done <= '1' when state = ST_DONE
            else '0';

    -- =====================================
    -- ARGMAX FSM
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                state <= IDLE;

                index_reg <= (others => '0');

                max_value_reg <= (others => '0');

                max_index_reg <= (others => '0');

            else

                case state is

                    -- ---------------------
                    when IDLE =>

                        if start = '1' and output_full = '1' then

                            index_reg <= (others => '0');

                            state <= ADDR_WAIT;

                        end if;


                    -- ---------------------
                    when ADDR_WAIT =>

                        -- Allow combinational read data
                        -- to settle after address update

                        state <= SCAN;


                    -- ---------------------
                    when SCAN =>

                        if index_reg = to_unsigned(0, 4) then

                            -- Initialize maximum
                            max_value_reg <= read_data;

                            max_index_reg <= (others => '0');

                        elsif read_data > max_value_reg then

                            max_value_reg <= read_data;

                            max_index_reg <= index_reg;

                        end if;


                        if index_reg = to_unsigned(9, 4) then

                            state <= ST_DONE;

                        else

                            index_reg <= index_reg + 1;

                            state <= ADDR_WAIT;

                        end if;


                    -- ---------------------
                    when ST_DONE =>

                        state <= WAIT_START_LOW;


                    -- ---------------------
                    when WAIT_START_LOW =>

                        if start = '0' then

                            state <= IDLE;

                        end if;

                end case;

            end if;

        end if;

    end process;

end architecture rtl;
