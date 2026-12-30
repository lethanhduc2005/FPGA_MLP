
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mlp_top is

    port (
        clk : in std_logic;
        rst : in std_logic;

        -- Input loading
        load_start  : in  std_logic;
        input_valid : in  std_logic;
        input_ready : out std_logic;
        input_data  : in  signed(7 downto 0);
        input_full  : out std_logic;

        -- Inference control
        start : in std_logic;
        busy  : out std_logic;
        done  : out std_logic;

        -- Classification result
        prediction : out unsigned(3 downto 0);
        max_logit  : out signed(31 downto 0)
    );

end entity mlp_top;


architecture rtl of mlp_top is

    -- =====================================
    -- TOP LEVEL FSM
    -- =====================================

    type state_t is (
        IDLE,
        START_HIDDEN,
        WAIT_HIDDEN,
        START_OUTPUT,
        WAIT_OUTPUT,
        START_ARGMAX,
        WAIT_ARGMAX,
        ST_DONE,
        WAIT_START_LOW
    );

    signal state : state_t := IDLE;

    -- =====================================
    -- HIDDEN LAYER
    -- =====================================

    signal hidden_start : std_logic;
    signal hidden_busy  : std_logic;
    signal hidden_done  : std_logic;

    signal hidden_full_i : std_logic;

    signal hidden_read_addr : unsigned(3 downto 0);
    signal hidden_read_data : signed(7 downto 0);

    -- =====================================
    -- OUTPUT LAYER
    -- =====================================

    signal output_start : std_logic;
    signal output_busy  : std_logic;
    signal output_done  : std_logic;

    signal output_read_addr : unsigned(3 downto 0);
    signal output_read_data : signed(31 downto 0);

    signal output_full_i : std_logic;

    -- =====================================
    -- ARGMAX
    -- =====================================

    signal argmax_start : std_logic;
    signal argmax_busy  : std_logic;
    signal argmax_done  : std_logic;

    signal argmax_class : unsigned(3 downto 0);
    signal argmax_max   : signed(31 downto 0);

    -- =====================================
    -- RESULT REGISTERS
    -- =====================================

    signal prediction_reg : unsigned(3 downto 0)
        := (others => '0');

    signal max_logit_reg : signed(31 downto 0)
        := (others => '0');

    signal input_ready_i : std_logic;
    signal input_full_i  : std_logic;

begin

    -- =====================================
    -- 1. HIDDEN LAYER
    -- =====================================

    U_HIDDEN_LAYER : entity work.hidden_layer_top
        port map (
            clk => clk,
            rst => rst,

            load_start  => load_start,
            input_valid => input_valid,
            input_ready => input_ready_i,
            input_data  => input_data,
            input_full  => input_full_i,

            start => hidden_start,
            busy  => hidden_busy,
            done  => hidden_done,

            hidden_read_addr => hidden_read_addr,
            hidden_read_data => hidden_read_data,
            hidden_full      => hidden_full_i
        );

    input_ready <= input_ready_i;
    input_full  <= input_full_i;

    -- =====================================
    -- 2. OUTPUT LAYER
    -- =====================================

    U_OUTPUT_LAYER : entity work.output_layer_top
        port map (
            clk => clk,
            rst => rst,

            hidden_full      => hidden_full_i,
            hidden_read_addr => hidden_read_addr,
            hidden_read_data => hidden_read_data,

            start => output_start,
            busy  => output_busy,
            done  => output_done,

            output_read_addr => output_read_addr,
            output_read_data => output_read_data,
            output_full      => output_full_i
        );

    -- =====================================
    -- 3. ARGMAX
    -- =====================================

    U_ARGMAX : entity work.argmax
        port map (
            clk => clk,
            rst => rst,

            start       => argmax_start,
            output_full => output_full_i,

            read_addr => output_read_addr,
            read_data => output_read_data,

            busy => argmax_busy,
            done => argmax_done,

            class_index => argmax_class,
            max_logit   => argmax_max
        );

    -- =====================================
    -- 4. TOP FSM OUTPUT CONTROL
    -- =====================================

    hidden_start <= '1' when state = START_HIDDEN
                    else '0';

    output_start <= '1' when state = START_OUTPUT
                     else '0';

    argmax_start <= '1' when state = START_ARGMAX
                    else '0';

    busy <= '0' when state = IDLE
            else '1';

    done <= '1' when state = ST_DONE
            else '0';

    prediction <= prediction_reg;
    max_logit  <= max_logit_reg;

    -- =====================================
    -- 5. TOP FSM
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                state <= IDLE;

                prediction_reg <= (others => '0');
                max_logit_reg <= (others => '0');

            else

                case state is

                    -- ---------------------
                    when IDLE =>

                        if start = '1' and input_full_i = '1' then

                            state <= START_HIDDEN;

                        end if;


                    -- ---------------------
                    when START_HIDDEN =>

                        state <= WAIT_HIDDEN;


                    -- ---------------------
                    when WAIT_HIDDEN =>

                        if hidden_done = '1' then

                            state <= START_OUTPUT;

                        end if;


                    -- ---------------------
                    when START_OUTPUT =>

                        state <= WAIT_OUTPUT;


                    -- ---------------------
                    when WAIT_OUTPUT =>

                        if output_done = '1' then

                            state <= START_ARGMAX;

                        end if;


                    -- ---------------------
                    when START_ARGMAX =>

                        state <= WAIT_ARGMAX;


                    -- ---------------------
                    when WAIT_ARGMAX =>

                        if argmax_done = '1' then

                            prediction_reg <= argmax_class;
                            max_logit_reg <= argmax_max;

                            state <= ST_DONE;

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
