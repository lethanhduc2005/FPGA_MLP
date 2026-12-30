library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mlp_axi_lite_wrapper is
    generic (
        C_S_AXI_DATA_WIDTH : integer := 32;
        C_S_AXI_ADDR_WIDTH : integer := 5   -- ?? ??a ch? 0x00 .. 0x1F (8 thanh ghi 32-bit)
    );
    port (
        -- Clock và Reset chu?n AXI4-Lite (Active-Low)
        s_axi_aclk    : in  std_logic;
        s_axi_aresetn : in  std_logic;

        -- Kênh ghi ??a ch? (Write Address Channel)
        s_axi_awaddr  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0);
        s_axi_awprot  : in  std_logic_vector(2 downto 0);
        s_axi_awvalid : in  std_logic;
        s_axi_awready : out std_logic;

        -- Kênh ghi d? li?u (Write Data Channel)
        s_axi_wdata   : in  std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
        s_axi_wstrb   : in  std_logic_vector((C_S_AXI_DATA_WIDTH / 8) - 1 downto 0);
        s_axi_wvalid  : in  std_logic;
        s_axi_wready  : out std_logic;

        -- Kênh ph?n h?i ghi (Write Response Channel)
        s_axi_bresp   : out std_logic_vector(1 downto 0);
        s_axi_bvalid  : out std_logic;
        s_axi_bready  : in  std_logic;

        -- Kênh ??c ??a ch? (Read Address Channel)
        s_axi_araddr  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0);
        s_axi_arprot  : in  std_logic_vector(2 downto 0);
        s_axi_arvalid : in  std_logic;
        s_axi_arready : out std_logic;

        -- Kênh ??c d? li?u (Read Data Channel)
        s_axi_rdata   : out std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
        s_axi_rresp   : out std_logic_vector(1 downto 0);
        s_axi_rvalid  : out std_logic;
        s_axi_rready  : in  std_logic
    );
end entity mlp_axi_lite_wrapper;


architecture rtl of mlp_axi_lite_wrapper is

    -- =========================================================================
    -- TÍN HI?U N?I B? CHU?N AXI4-LITE
    -- =========================================================================
    signal axi_awaddr  : std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0) := (others => '0');
    signal axi_awready : std_logic := '0';
    signal axi_wready  : std_logic := '0';
    signal axi_bresp   : std_logic_vector(1 downto 0) := "00";
    signal axi_bvalid  : std_logic := '0';
    signal aw_en       : std_logic := '1';

    signal axi_araddr  : std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0) := (others => '0');
    signal axi_arready : std_logic := '0';
    signal axi_rdata   : std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0) := (others => '0');
    signal axi_rresp   : std_logic_vector(1 downto 0) := "00";
    signal axi_rvalid  : std_logic := '0';

    signal slv_reg_wren : std_logic;
    signal slv_reg_rden : std_logic;
    signal reg_data_out : std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);

    -- =========================================================================
    -- TÍN HI?U GIAO TI?P V?I LÕI MLP_TOP
    -- =========================================================================
    signal mlp_rst          : std_logic;
    signal soft_rst_pulse   : std_logic := '0';
    signal load_start_pulse : std_logic := '0';
    signal start_pulse      : std_logic := '0';

    signal pixel_valid_reg  : std_logic := '0';
    signal pixel_data_reg   : signed(7 downto 0) := (others => '0');

    signal mlp_input_ready  : std_logic;
    signal mlp_input_full   : std_logic;
    signal mlp_busy         : std_logic;
    signal mlp_done         : std_logic;
    signal mlp_pred_class   : unsigned(3 downto 0);
    signal mlp_max_logit    : signed(31 downto 0);

    -- Thanh ghi ch?t tr?ng thái & k?t qu? ?? MicroBlaze ??c an toàn
    signal done_latched     : std_logic := '0';
    signal pred_class_reg   : unsigned(3 downto 0) := (others => '0');
    signal max_logit_reg    : signed(31 downto 0)  := (others => '0');

begin

    -- =========================================================================
    -- 1. GÁN C?NG RA AXI4-LITE
    -- =========================================================================
    s_axi_awready <= axi_awready;
    s_axi_wready  <= axi_wready;
    s_axi_bresp   <= axi_bresp;
    s_axi_bvalid  <= axi_bvalid;
    s_axi_arready <= axi_arready;
    s_axi_rdata   <= axi_rdata;
    s_axi_rresp   <= axi_rresp;
    s_axi_rvalid  <= axi_rvalid;

    -- Chuy?n ??i reset Active-Low c?a AXI sang Active-High cho mlp_top
    mlp_rst <= (not s_axi_aresetn) or soft_rst_pulse;

    -- =========================================================================
    -- 2. KH?I T?O LÕI T?NG T?C MLP_TOP
    -- L?U Ý: Ki?m tra l?i ?úng tên c?ng ??u ra 4-bit (predicted_class)
    -- trong file mlp_top.vhd c?a b?n tr??c khi Synthesis!
    -- =========================================================================
    U_MLP_TOP : entity work.mlp_top
        port map (
            clk             => s_axi_aclk,
            rst             => mlp_rst,

            load_start      => load_start_pulse,
            input_valid     => pixel_valid_reg,
            input_ready     => mlp_input_ready,
            input_data      => pixel_data_reg,
            input_full      => mlp_input_full,

            start           => start_pulse,
            busy            => mlp_busy,
            done            => mlp_done,

            prediction  => mlp_pred_class,  -- <-- ??i tên này n?u mlp_top.vhd ??t khác
            max_logit       => mlp_max_logit
        );

    -- =========================================================================
    -- 3. HANDSHAKE KÊNH GHI AXI4-LITE (AW, W, B)
    -- =========================================================================
    process(s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                axi_awready <= '0';
                axi_awaddr  <= (others => '0');
                axi_wready  <= '0';
                aw_en       <= '1';
            else
                -- Ch?p nh?n ??a ch? ghi khi c? AWVALID và WVALID cùng s?n sàng
                if (axi_awready = '0' and s_axi_awvalid = '1' and s_axi_wvalid = '1' and aw_en = '1') then
                    axi_awready <= '1';
                    axi_wready  <= '1';
                    axi_awaddr  <= s_axi_awaddr;
                    aw_en       <= '0';
                elsif (s_axi_bready = '1' and axi_bvalid = '1') then
                    aw_en       <= '1';
                    axi_awready <= '0';
                    axi_wready  <= '0';
                else
                    axi_awready <= '0';
                    axi_wready  <= '0';
                end if;
            end if;
        end if;
    end process;

    -- Kênh ph?n h?i ghi (Write Response)
    process(s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                axi_bvalid <= '0';
                axi_bresp  <= "00";
            else
                if (axi_awready = '1' and s_axi_awvalid = '1' and axi_wready = '1' and s_axi_wvalid = '1' and axi_bvalid = '0') then
                    axi_bvalid <= '1';
                    axi_bresp  <= "00"; -- OKAY
                elsif (s_axi_bready = '1' and axi_bvalid = '1') then
                    axi_bvalid <= '0';
                end if;
            end if;
        end if;
    end process;

    slv_reg_wren <= axi_wready and s_axi_wvalid and axi_awready and s_axi_awvalid;

    -- =========================================================================
    -- 4. LOGIC GHI THANH GHI & CH?T K?T QU? T? MLP_TOP
    -- =========================================================================
    process(s_axi_aclk)
        variable loc_addr : std_logic_vector(2 downto 0);
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                soft_rst_pulse   <= '0';
                load_start_pulse <= '0';
                start_pulse      <= '0';
                pixel_valid_reg  <= '0';
                pixel_data_reg   <= (others => '0');
                done_latched     <= '0';
                pred_class_reg   <= (others => '0');
                max_logit_reg    <= (others => '0');
            else
                -- M?c ??nh t? xóa các xung ?i?u khi?n sau ?úng 1 chu k? clock (W1P)
                soft_rst_pulse   <= '0';
                load_start_pulse <= '0';
                start_pulse      <= '0';
                pixel_valid_reg  <= '0';

                -- Ch?t c? done và k?t qu? ngay khi mlp_top phát xung hoàn thành
                if mlp_done = '1' then
                    done_latched   <= '1';
                    pred_class_reg <= mlp_pred_class;
                    max_logit_reg  <= mlp_max_logit;
                end if;

                -- X? lý l?nh ghi t? MicroBlaze qua bus AXI4-Lite
                if slv_reg_wren = '1' then
                    loc_addr := axi_awaddr(4 downto 2);

                    case loc_addr is
                        -- Offset 0x00: CTRL (Write-1-to-Pulse)
                        -- Bit 0: load_start | Bit 1: start | Bit 2: soft_rst
                        when "000" =>
                            if s_axi_wstrb(0) = '1' then
                                if s_axi_wdata(2) = '1' then
                                    soft_rst_pulse <= '1';
                                    done_latched   <= '0';
                                    pred_class_reg <= (others => '0');
                                    max_logit_reg  <= (others => '0');
                                else
                                    if s_axi_wdata(0) = '1' then
                                        load_start_pulse <= '1';
                                        done_latched     <= '0';
                                    end if;
                                    if s_axi_wdata(1) = '1' then
                                        start_pulse  <= '1';
                                        done_latched <= '0';
                                    end if;
                                end if;
                            end if;

                        -- Offset 0x04: PIXEL_IN (Ghi 1 byte ?nh INT8 -> phát 1 xung input_valid)
                        when "001" =>
                            if s_axi_wstrb(0) = '1' then
                                pixel_data_reg  <= signed(s_axi_wdata(7 downto 0));
                                pixel_valid_reg <= '1';
                            end if;

                        when others =>
                            null;
                    end case;
                end if;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- 5. HANDSHAKE & LOGIC ??C THANH GHI AXI4-LITE (AR, R)
    -- =========================================================================
    process(s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                axi_arready <= '0';
                axi_araddr  <= (others => '0');
            else
                if (axi_arready = '0' and s_axi_arvalid = '1') then
                    axi_arready <= '1';
                    axi_araddr  <= s_axi_araddr;
                else
                    axi_arready <= '0';
                end if;
            end if;
        end if;
    end process;

    process(s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                axi_rvalid <= '0';
                axi_rresp  <= "00";
            else
                if (axi_arready = '1' and s_axi_arvalid = '1' and axi_rvalid = '0') then
                    axi_rvalid <= '1';
                    axi_rresp  <= "00"; -- OKAY
                elsif (axi_rvalid = '1' and s_axi_rready = '1') then
                    axi_rvalid <= '0';
                end if;
            end if;
        end if;
    end process;

    slv_reg_rden <= axi_arready and s_axi_arvalid and (not axi_rvalid);

    -- B? d?n kênh ??c thanh ghi (Address Decoding: bits 4 downto 2)
    process(axi_araddr, pixel_data_reg, mlp_input_full, mlp_input_ready, done_latched, mlp_busy, pred_class_reg, max_logit_reg)
        variable loc_addr : std_logic_vector(2 downto 0);
    begin
        loc_addr := axi_araddr(4 downto 2);
        case loc_addr is
            -- 0x00: CTRL (các bit ??u t? xóa nên ??c v? 0)
            when "000" =>
                reg_data_out <= (others => '0');

            -- 0x04: PIXEL_IN (cho phép ??c l?i pixel cu?i v?a ghi ?? d? debug)
            when "001" =>
                reg_data_out <= std_logic_vector(resize(pixel_data_reg, 32));

            -- 0x08: STATUS (Bit 3: input_full | Bit 2: input_ready | Bit 1: done_latched | Bit 0: busy)
            when "010" =>
                reg_data_out <= (31 downto 4 => '0') & mlp_input_full & mlp_input_ready & done_latched & mlp_busy;

            -- 0x0C: PRED_CLASS (Bits 3..0: nhãn ch? s? 0..9)
            when "011" =>
                reg_data_out <= (31 downto 4 => '0') & std_logic_vector(pred_class_reg);

            -- 0x10: MAX_LOGIT (32-bit signed INT32)
            when "100" =>
                reg_data_out <= std_logic_vector(max_logit_reg);

            when others =>
                reg_data_out <= (others => '0');
        end case;
    end process;

    process(s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                axi_rdata <= (others => '0');
            elsif slv_reg_rden = '1' then
                axi_rdata <= reg_data_out;
            end if;
        end if;
    end process;

end architecture rtl;