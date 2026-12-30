
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hidden_layer_top is

    port (
        clk : in std_logic;
        rst : in std_logic;

        -- Input loading
        load_start  : in  std_logic;
        input_valid : in  std_logic;
        input_ready : out std_logic;
        input_data  : in  signed(7 downto 0);
        input_full  : out std_logic;

        -- Hidden layer control
        start : in  std_logic;
        busy  : out std_logic;
        done  : out std_logic;

        -- Hidden buffer read
        hidden_read_addr : in  unsigned(3 downto 0);
        hidden_read_data : out signed(7 downto 0);
        hidden_full      : out std_logic
    );

end entity hidden_layer_top;


architecture rtl of hidden_layer_top is

    -- =====================================
    -- FSM
    -- =====================================

    type state_t is (
        IDLE,
        CLEAR_HIDDEN,
        START_NEURON,
        WAIT_NEURON,
        WAIT_ACTIVATION,
        STORE_HIDDEN,
        NEXT_NEURON,
        ST_DONE,
        WAIT_START_LOW
    );

    signal state : state_t := IDLE;

    -- =====================================
    -- NEURON CONTROL
    -- =====================================

    signal neuron_index : unsigned(3 downto 0)
        := (others => '0');

    signal neuron_start : std_logic;
    signal neuron_done  : std_logic;
    signal neuron_busy  : std_logic;

    signal neuron_result : signed(31 downto 0);

    -- =====================================
    -- INPUT INTERFACE
    -- =====================================

    signal input_full_i  : std_logic;
    signal input_ready_i : std_logic;

    -- =====================================
    -- PIPELINED ACTIVATION
    -- =====================================

    signal activation_in_valid  : std_logic;
    signal activation_out_valid : std_logic;

    signal activation_data : signed(7 downto 0);

    -- =====================================
    -- HIDDEN BUFFER
    -- =====================================

    signal hidden_clear    : std_logic;
    signal hidden_write_en : std_logic;

    signal hidden_buffer_full : std_logic;

    signal hidden_write_addr : unsigned(3 downto 0);

begin

    -- =====================================
    -- 1. HIDDEN NEURON
    -- =====================================

    U_HIDDEN_NEURON : entity work.hidden_neuron_top
        port map (
            clk => clk,
            rst => rst,

            load_start  => load_start,
            input_valid => input_valid,
            input_ready => input_ready_i,
            input_data  => input_data,
            input_full  => input_full_i,

            start         => neuron_start,
            neuron_select => neuron_index,

            busy => neuron_busy,
            done => neuron_done,

            neuron_result => neuron_result
        );

    input_ready <= input_ready_i;
    input_full <= input_full_i;


    -- =====================================
    -- 2. PIPELINED ACTIVATION
    -- =====================================

    -- Accept the neuron result only when
    -- neuron_done is valid in WAIT_NEURON.

    activation_in_valid <=
        '1' when state = WAIT_NEURON
        and neuron_done = '1'
        else '0';

    U_ACTIVATION_PIPE : entity work.activation_requant_pipe
        port map (
            clk => clk,
            rst => rst,

            in_valid => activation_in_valid,
            acc_in   => neuron_result,

            out_valid  => activation_out_valid,
            hidden_out => activation_data
        );


    -- =====================================
    -- 3. HIDDEN BUFFER
    -- =====================================

    U_HIDDEN_BUFFER : entity work.hidden_buffer
        port map (
            clk => clk,
            rst => rst,

            clear => hidden_clear,

            write_en   => hidden_write_en,
            write_addr => hidden_write_addr,
            write_data => activation_data,

            buffer_full => hidden_buffer_full,

            read_addr => hidden_read_addr,
            read_data => hidden_read_data
        );

    hidden_full <= hidden_buffer_full;


    -- =====================================
    -- 4. FSM OUTPUT CONTROL
    -- =====================================

    neuron_start <=
        '1' when state = START_NEURON
        else '0';

    hidden_clear <=
        '1' when state = CLEAR_HIDDEN
        else '0';

    hidden_write_en <=
        '1' when state = STORE_HIDDEN
        else '0';

    hidden_write_addr <= neuron_index;

    busy <=
        '0' when state = IDLE
        else '1';

    done <=
        '1' when state = ST_DONE
        else '0';


    -- =====================================
    -- 5. FSM STATE REGISTER
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                state <= IDLE;
                neuron_index <= (others => '0');

            else

                case state is

                    when IDLE =>

                        if start = '1'
                           and input_full_i = '1' then

                            neuron_index <= (others => '0');

                            state <= CLEAR_HIDDEN;

                        end if;


                    when CLEAR_HIDDEN =>

                        state <= START_NEURON;


                    when START_NEURON =>

                        state <= WAIT_NEURON;


                    when WAIT_NEURON =>

                        if neuron_done = '1' then

                            -- Capture neuron result
                            -- into activation pipeline

                            state <= WAIT_ACTIVATION;

                        end if;


                    when WAIT_ACTIVATION =>

                        -- Wait for all activation
                        -- pipeline stages to finish

                        if activation_out_valid = '1' then

                            state <= STORE_HIDDEN;

                        end if;


                    when STORE_HIDDEN =>

                        -- Hidden Buffer writes on
                        -- the next rising clock edge

                        state <= NEXT_NEURON;


                    when NEXT_NEURON =>

                        if neuron_index = to_unsigned(15, 4) then

                            state <= ST_DONE;

                        else

                            neuron_index <= neuron_index + 1;

                            state <= START_NEURON;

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
