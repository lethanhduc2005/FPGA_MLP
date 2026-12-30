
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity output_layer_top is

    port (
        clk : in std_logic;
        rst : in std_logic;

        -- Hidden Buffer interface
        hidden_full      : in  std_logic;
        hidden_read_addr : out unsigned(3 downto 0);
        hidden_read_data : in  signed(7 downto 0);

        -- Output Layer control
        start : in std_logic;
        busy  : out std_logic;
        done  : out std_logic;

        -- Output Buffer read interface
        output_read_addr : in  unsigned(3 downto 0);
        output_read_data : out signed(31 downto 0);

        output_full : out std_logic
    );

end entity output_layer_top;


architecture rtl of output_layer_top is

    -- =====================================
    -- FSM
    -- =====================================

    type state_t is (
        IDLE,
        CLEAR_OUTPUT,
        START_OUTPUT,
        WAIT_OUTPUT,
        STORE_OUTPUT,
        NEXT_OUTPUT,
        ST_DONE,
        WAIT_START_LOW
    );

    signal state : state_t := IDLE;

    -- =====================================
    -- OUTPUT NEURON CONTROL
    -- =====================================

    signal output_index : unsigned(3 downto 0)
        := (others => '0');

    signal neuron_start : std_logic;
    signal neuron_busy  : std_logic;
    signal neuron_done  : std_logic;

    signal neuron_logit : signed(31 downto 0);

    -- =====================================
    -- HIDDEN BUFFER CONNECTION
    -- =====================================

    -- =====================================
    -- OUTPUT BUFFER CONNECTION
    -- =====================================

    signal output_clear    : std_logic;
    signal output_write_en : std_logic;

    signal output_buffer_full : std_logic;
    signal output_write_addr  : unsigned(3 downto 0);

begin

    -- =====================================
    -- 1. OUTPUT NEURON ENGINE
    -- =====================================

    U_OUTPUT_NEURON : entity work.output_neuron_top
        port map (
            clk => clk,
            rst => rst,

            hidden_full      => hidden_full,
            hidden_read_addr => hidden_read_addr,
            hidden_read_data => hidden_read_data,

            start         => neuron_start,
            output_select => output_index,

            busy => neuron_busy,
            done => neuron_done,

            output_logit => neuron_logit
        );


    -- =====================================
    -- 2. OUTPUT BUFFER
    -- =====================================

    U_OUTPUT_BUFFER : entity work.output_buffer
        port map (
            clk => clk,
            rst => rst,

            clear => output_clear,

            write_en   => output_write_en,
            write_addr => output_write_addr,
            write_data => neuron_logit,

            buffer_full => output_buffer_full,

            read_addr => output_read_addr,
            read_data => output_read_data
        );


    -- =====================================
    -- 3. FSM OUTPUT CONTROL
    -- =====================================

    neuron_start <= '1' when state = START_OUTPUT
                    else '0';

    output_clear <= '1' when state = CLEAR_OUTPUT
                    else '0';

    output_write_en <= '1' when state = STORE_OUTPUT
                       else '0';

    output_write_addr <= output_index;

    busy <= '0' when state = IDLE
            else '1';

    done <= '1' when state = ST_DONE
            else '0';

    output_full <= output_buffer_full;


    -- =====================================
    -- 4. FSM
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                state <= IDLE;
                output_index <= (others => '0');

            else

                case state is

                    when IDLE =>

                        if start = '1' and hidden_full = '1' then

                            output_index <= (others => '0');

                            state <= CLEAR_OUTPUT;

                        end if;


                    when CLEAR_OUTPUT =>

                        state <= START_OUTPUT;


                    when START_OUTPUT =>

                        state <= WAIT_OUTPUT;


                    when WAIT_OUTPUT =>

                        if neuron_done = '1' then

                            state <= STORE_OUTPUT;

                        end if;


                    when STORE_OUTPUT =>

                        state <= NEXT_OUTPUT;


                    when NEXT_OUTPUT =>

                        if output_index = to_unsigned(9, 4) then

                            state <= ST_DONE;

                        else

                            output_index <= output_index + 1;

                            state <= START_OUTPUT;

                        end if;


                    when ST_DONE =>

                        state <= WAIT_START_LOW;


                    when WAIT_START_LOW =>

                        if start = '0' then

                            state <= IDLE;

                        end if;

                end case;

            end if;

        end if;

    end process;

end architecture rtl;
