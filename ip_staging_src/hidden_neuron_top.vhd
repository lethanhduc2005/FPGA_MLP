
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hidden_neuron_top is

    port (
        clk : in std_logic;
        rst : in std_logic;

        -- Input loading interface
        load_start  : in  std_logic;
        input_valid : in  std_logic;
        input_ready : out std_logic;
        input_data  : in  signed(7 downto 0);
        input_full  : out std_logic;

        -- Neuron control
        start         : in  std_logic;
        neuron_select : in  unsigned(3 downto 0);

        busy : out std_logic;
        done : out std_logic;

        -- INT32 result before ReLU
        neuron_result : out signed(31 downto 0)
    );

end entity hidden_neuron_top;


architecture rtl of hidden_neuron_top is

    -- =====================================
    -- FSM
    -- =====================================

    type state_t is (
        IDLE,
        CLEAR_ACC,
        ISSUE_WEIGHT,
        WAIT_WEIGHT,
        MAC,
        ISSUE_BIAS,
        WAIT_BIAS,
        ADD_BIAS,
        ST_DONE,
        WAIT_START_LOW
    );

    signal state : state_t := IDLE;

    -- =====================================
    -- INPUT BUFFER
    -- =====================================

    signal ib_ready : std_logic;
    signal ib_full  : std_logic;

    signal input_read_addr : unsigned(5 downto 0);
    signal input_read_data : signed(7 downto 0);

    -- =====================================
    -- NEURON AND INPUT COUNTERS
    -- =====================================

    signal neuron_reg : unsigned(3 downto 0)
        := (others => '0');

    signal term_idx : unsigned(5 downto 0)
        := (others => '0');

    -- =====================================
    -- WEIGHT MEMORY
    -- =====================================

    signal w_read_req  : std_logic;
    signal w_read_addr : unsigned(10 downto 0);

    signal w_data  : signed(7 downto 0);
    signal w_valid : std_logic;

    -- =====================================
    -- BIAS MEMORY
    -- =====================================

    signal b_read_req  : std_logic;
    signal b_read_addr : unsigned(4 downto 0);

    signal b_data  : signed(31 downto 0);
    signal b_valid : std_logic;

    -- =====================================
    -- MAC ENGINE
    -- =====================================

    signal mac_clear       : std_logic;
    signal mac_enable      : std_logic;
    signal mac_bias_enable : std_logic;

    signal mac_acc : signed(31 downto 0);

begin

    -- =====================================
    -- 1. INPUT BUFFER
    -- =====================================

    U_INPUT_BUFFER : entity work.input_buffer
        port map (
            clk         => clk,
            rst         => rst,

            load_start  => load_start,

            input_valid => input_valid,
            input_ready => ib_ready,

            input_data  => input_data,
            input_full  => ib_full,

            read_addr   => input_read_addr,
            read_data   => input_read_data
        );

    input_ready <= ib_ready;
    input_full  <= ib_full;

    -- =====================================
    -- 2. WEIGHT MEMORY
    -- =====================================

    U_WEIGHT_MEMORY : entity work.weight_memory
        port map (
            clk         => clk,
            rst         => rst,
            read_req    => w_read_req,
            read_addr   => w_read_addr,
            weight_data => w_data,
            data_valid  => w_valid
        );

    -- =====================================
    -- 3. BIAS MEMORY
    -- =====================================

    U_BIAS_MEMORY : entity work.bias_memory
        port map (
            clk        => clk,
            rst        => rst,
            read_req   => b_read_req,
            read_addr  => b_read_addr,
            bias_data  => b_data,
            data_valid => b_valid
        );

    -- =====================================
    -- 4. MAC ENGINE
    -- =====================================

    U_MAC_ENGINE : entity work.mac_engine
        port map (
            clk       => clk,
            rst       => rst,

            clear_acc => mac_clear,
            mac_en    => mac_enable,

            bias_en   => mac_bias_enable,
            bias_in   => b_data,

            x_in      => input_read_data,
            w_in      => w_data,

            acc_out   => mac_acc
        );

    -- =====================================
    -- 5. ADDRESS GENERATION
    -- =====================================

    -- W1 address = neuron_index * 64 + term_index
    w_read_addr <=
        shift_left(resize(neuron_reg, 11), 6)
        + resize(term_idx, 11);

    -- Bias address = neuron index
    b_read_addr <= resize(neuron_reg, 5);

    -- Input buffer address = term index
    input_read_addr <= term_idx;

    -- =====================================
    -- 6. FSM OUTPUT CONTROL
    -- =====================================

    mac_clear <= '1' when state = CLEAR_ACC
                 else '0';

    mac_enable <= '1' when state = MAC
                  else '0';

    mac_bias_enable <= '1' when state = ADD_BIAS
                       else '0';

    w_read_req <= '1' when state = ISSUE_WEIGHT
                  else '0';

    b_read_req <= '1' when state = ISSUE_BIAS
                  else '0';

    busy <= '0' when state = IDLE
            else '1';

    done <= '1' when state = ST_DONE
            else '0';

    neuron_result <= mac_acc;

    -- =====================================
    -- 7. FSM STATE REGISTER
    -- =====================================

    process(clk)
    begin

        if rising_edge(clk) then

            if rst = '1' then

                state <= IDLE;

                neuron_reg <= (others => '0');
                term_idx <= (others => '0');

            else

                case state is

                    when IDLE =>

                        if start = '1' and ib_full = '1' then

                            neuron_reg <= neuron_select;
                            term_idx <= (others => '0');

                            state <= CLEAR_ACC;

                        end if;


                    when CLEAR_ACC =>

                        state <= ISSUE_WEIGHT;


                    when ISSUE_WEIGHT =>

                        state <= WAIT_WEIGHT;


                    when WAIT_WEIGHT =>

                        if w_valid = '1' then
                            state <= MAC;
                        end if;


                    when MAC =>

                        if term_idx = to_unsigned(63, 6) then

                            state <= ISSUE_BIAS;

                        else

                            term_idx <= term_idx + 1;
                            state <= ISSUE_WEIGHT;

                        end if;


                    when ISSUE_BIAS =>

                        state <= WAIT_BIAS;


                    when WAIT_BIAS =>

                        if b_valid = '1' then
                            state <= ADD_BIAS;
                        end if;


                    when ADD_BIAS =>

                        state <= ST_DONE;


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
