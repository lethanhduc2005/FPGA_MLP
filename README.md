# FPGA_MLP — Bộ tăng tốc suy luận MLP lượng tử hóa INT8 trên Artix-7 FPGA

Dự án thiết kế, lượng tử hóa và triển khai phần cứng bộ tăng tốc mạng nơ-ron đa tầng (**Multi-Layer Perceptron — MLP**) sử dụng số nguyên **INT8 / Fixed-Point Q31** trên bo mạch **Digilent Arty A7-35T** (`xc7a35ticsg324-1L`) với công cụ **Xilinx Vivado 2022.2**.

Lõi tăng tốc được viết bằng **VHDL**, đóng gói thành **Custom AXI4-Lite IP** (`mlp_axi_lite_wrapper`) và tích hợp vào hệ thống SoC **MicroBlaze** chạy ở tần số **100 MHz** để phục vụ bài toán phân loại chữ số viết tay `0–9` (tập dữ liệu `load_digits` ảnh `8×8`, `64` pixel đầu vào).

---

## Điểm nổi bật & Kết quả thực nghiệm

| Hạng mục | Thông số / Kết quả |
| :--- | :--- |
| **Kiến trúc mạng** | `64 → 16 (ReLU + Q31 Requant) → 10 (Argmax)` |
| **Số lượng tham số** | `1,184` trọng số (`INT8`: `W1 = 1024`, `W2 = 160`) + `26` bias (`INT32`: `b1 = 16`, `b2 = 10`) |
| **Phép tính cố định (Fixed-Point)** | Tầng ẩn nhân chia lại bằng hệ số Q31 `M1 = 2678870`, dịch phải `31` bit (làm tròn `+ 2^30`) |
| **Độ chính xác Float32 (tập test)** | **97.22%** (`sklearn.neural_network.MLPClassifier`, 360 mẫu kiểm thử) |
| **Độ chính xác Fixed-Point INT8 + Q31** | **97.22%** — **khớp 100.0% dự đoán** với bản Float32 (`0 / 5,760` sai lệch ở tầng ẩn) |
| **FPGA mục tiêu & Xung nhịp** | Digilent Arty A7-35T (`xc7a35ticsg324-1L`) @ **100 MHz** |
| **Timing sau Place & Route (`design_1_wrapper`)** | **WNS = +0.968 ns**, **WHS = +0.042 ns** (`0` vi phạm, đạt 100 MHz) |
| **Tài nguyên toàn SoC (`design_1_wrapper`)** | `1,981` LUTs (`9.52%`), `1,880` FFs (`4.52%`), `34` BRAM (`68.00%`), `6` DSP48E1 (`6.67%`) |
| **Công suất ước tính trên chip** | **0.205 W** (Dynamic: `0.142 W`, Static: `0.063 W`) |

> Ghi chú: Trong báo cáo tổng hợp riêng cho IP (`MLP_IP_PKG`), khối `mlp_axi_lite_wrapper` sử dụng `293` LUTs (`1.41%`), `320` FFs (`0.77%`), `6` DSP48E1 (`6.67%`), trong đó các khối ROM (`weight_rom`, `bias_rom`) được tổng hợp riêng dưới dạng Block RAM.

---

## Cấu trúc thư mục

```text
FPGA_MLP/
├── README.md                              # Tài liệu giới thiệu & hướng dẫn dự án
├── .gitignore                             # Loại trừ môi trường ảo (.venv) và file build/cache nặng của Vivado
│
├── python/                                # Các script huấn luyện, lượng tử hóa, kiểm thử & xuất file ROM
│   ├── train_mlp.py                       # Huấn luyện mô hình MLP 64-16-10 (Float32) trên load_digits
│   ├── quantize_weights.py                # Lượng tử hóa đối xứng trọng số W1, W2 sang INT8
│   ├── check_quantization.py              # Đánh giá sai số lượng tử hóa trọng số
│   ├── calibrate_activation.py            # Hiệu chỉnh scale đầu vào S_X, tầng ẩn S_H và bias b1 (INT32)
│   ├── validate_int8_mlp.py               # Kiểm định suy luận INT8 toàn mạng và lượng tử hóa b2
│   ├── fixed_point_test.py                # Tính hệ số nhân Q31 (M1) và sai số tỷ lệ R1
│   ├── verify_fixed_point.py              # Đối chiếu đầu ra tầng ẩn Q31 với phép tính dấu phẩy động
│   ├── verify_full_fixed_point.py         # Kiểm thử toàn mạng INT8 + Q31 so với mô hình Float32
│   ├── export_for_vivado.py               # Xuất bộ nhớ thô (.coe, .mem) và hằng số phần cứng
│   ├── export_for_vivado_padded.py        # Xuất bộ nhớ ROM có đệm 0 (Weight 2048x8, Bias 32x32)
│   ├── verify_export.py                   # Kiểm tra lại nội dung và mapping địa chỉ file .coe / .mem
│   └── export_real_test_vector.py         # Tạo package VHDL chứa ảnh test thật cho testbench
│
├── data/                                  # Dữ liệu tham số mô hình, ROM khởi tạo & test vector
│   ├── models/                            # Trọng số (.npz) & tóm tắt hằng số (mlp_hw_constants.txt)
│   ├── memory/                            # File nạp Block RAM cho Vivado (.coe, .mem)
│   └── test_vectors/                      # Package test vector ảnh thực cho RTL simulation (mlp_test_vector_pkg.vhd)
│
├── ip_repo/                               # Custom AXI4-Lite IP đã đóng gói sẵn cho Vivado
│   └── mlp_accel_ip/                      # Chứa component.xml, xgui TCL và toàn bộ RTL/XCI/COE đóng gói
│
├── ip_staging_src/                        # Mã nguồn VHDL staging phục vụ đóng gói IP
│
├── Vivado/                                # Các dự án Vivado 2022.2
│   ├── MLP_FPGA/                          # Dự án SoC chính (MicroBlaze + AXI4-Lite MLP IP + UART + Timer)
│   │   ├── MLP_FPGA.xpr                   # File dự án Vivado
│   │   ├── MLP_FPGA.srcs/                 # Nguồn RTL, Block Design (design_1.bd), XDC, 15 testbench VHDL
│   │   ├── MLP_FPGA.gen/.../design_1_wrapper.v
│   │   ├── MLP_FPGA.runs/impl_1/design_1_wrapper.bit
│   │   ├── MLP.xsa & tkhtn_MLP.xsa        # File phần cứng xuất cho Vitis / phần mềm nhúng
│   └── MLP_IP_PKG/                        # Dự án phụ dùng để đóng gói IP mlp_accel_ip
│
└── reports/                               # Báo cáo timing tổng hợp (worst20_setup_synth.rpt)
```

---

## Kiến trúc phần cứng & Giao tiếp AXI4-Lite

### 1. Luồng xử lý bên trong lõi `mlp_top`

```text
[AXI4-Lite PIXEL_IN]
         │
         ▼
  ┌──────────────┐     ┌───────────────────────────┐     ┌───────────────┐
  │ input_buffer │ ──► │     hidden_layer_top      │ ──► │ hidden_buffer │
  │  (64 x INT8) │     │ MAC (DSP48E1) + Requant   │     │  (16 x INT8)  │
  └──────────────┘     │  4-stage Q31 & ReLU Pipe  │     └───────────────┘
                       └───────────────────────────┘             │
                                                                 ▼
  ┌──────────────┐     ┌───────────────┐     ┌───────────────────────────┐
  │    argmax    │ ◄── │ output_buffer │ ◄── │     output_layer_top      │
  │ (10 logits)  │     │ (10 x INT32)  │     │       MAC (DSP48E1)       │
  └──────────────┘     └───────────────┘     └───────────────────────────┘
         │
         ▼
 [PRED_CLASS (0..9) + MAX_LOGIT (INT32)]
```

- **`mac_engine`**: Khai báo thuộc tính `use_dsp = "yes"` để ép tổng hợp phép nhân-cộng `INT8 × INT8` tích lũy `INT32` lên khối `DSP48E1`.
- **`activation_requant_pipe`**: Pipeline 4 tầng đồng bộ xung nhịp (chốt ngõ vào → nhân `M1 = 2678870` trên 64-bit → cộng `2^30` và dịch phải `31` bit → `ReLU` + bão hòa về `[0, 127]`) giúp ngắt đường găng và đạt tần số `100 MHz`.
- **Tổ chức ROM (`weight_rom`: `2048 × 8-bit`, `bias_rom`: `32 × 32-bit`)**:
  - `W1`: địa chỉ `0 .. 1023` theo công thức `neuron * 64 + input`
  - `W2`: địa chỉ `1024 .. 1183` theo công thức `1024 + output * 16 + hidden`
  - `Bias 1`: địa chỉ `0 .. 15` | `Bias 2`: địa chỉ `16 .. 25`

### 2. Bản đồ địa chỉ hệ thống MicroBlaze (`design_1`)

| IP / Khối chức năng | Địa chỉ cơ sở (`Base`) | Địa chỉ kết thúc (`High`) |
| :--- | :--- | :--- |
| Local BRAM (`dlmb` / `ilmb`) | `0x0000_0000` | `0x0001_FFFF` |
| **MLP Accelerator (`mlp_axi_lite_wrapper_0`)** | `0x0002_0000` | `0x0002_0FFF` |
| UART Lite (`axi_uartlite_0`) | `0x4060_0000` | `0x4060_FFFF` |
| AXI Timer (`axi_timer_0`) | `0x41C0_0000` | `0x41C0_FFFF` |

### 3. Bảng thanh ghi AXI4-Lite (`mlp_axi_lite_wrapper`)

| Offset | Tên thanh ghi | Truy cập | Mô tả các bit |
| :--- | :--- | :--- | :--- |
| `0x00` | `CTRL` | W1P (tự xóa sau 1 clock) | `bit[0]`: `load_start` (bắt đầu nhận 64 pixel)<br>`bit[1]`: `start` (chạy suy luận MLP)<br>`bit[2]`: `soft_rst` (reset mềm lõi MLP & cờ chốt) |
| `0x04` | `PIXEL_IN` | R/W | `bit[7:0]`: Pixel đầu vào dạng `INT8` có dấu (ghi vào tự phát 1 xung `input_valid`) |
| `0x08` | `STATUS` | RO | `bit[0]`: `busy` \| `bit[1]`: `done_latched` \| `bit[2]`: `input_ready` \| `bit[3]`: `input_full` |
| `0x0C` | `PRED_CLASS` | RO | `bit[3:0]`: Nhãn chữ số dự đoán (`0..9`) |
| `0x10` | `MAX_LOGIT` | RO | `bit[31:0]`: Giá trị logit lớn nhất dạng `INT32` có dấu |

---

## Hướng dẫn sử dụng

### 1. Chạy lại quy trình Python (Train → Quantize → Export)

Yêu cầu Python 3 đã cài `numpy` và `scikit-learn`. Từ thư mục gốc của repo, chạy lần lượt các script trong [python/](python):

```bash
python python/train_mlp.py
python python/quantize_weights.py
python python/check_quantization.py
python python/calibrate_activation.py
python python/validate_int8_mlp.py
python python/fixed_point_test.py
python python/verify_fixed_point.py
python python/verify_full_fixed_point.py
python python/export_for_vivado.py
python python/export_for_vivado_padded.py
python python/verify_export.py
python python/export_real_test_vector.py
```

Các file kết quả được tự động lưu và đọc thống nhất trong thư mục [data/](data).

### 2. Mở dự án & mô phỏng trên Xilinx Vivado 2022.2

1. Mở [Vivado/MLP_FPGA/MLP_FPGA.xpr](Vivado/MLP_FPGA/MLP_FPGA.xpr) bằng **Vivado 2022.2**.
2. Chạy **Behavioral Simulation** với `tb_mlp_top` hoặc `tb_mlp_real_image` (đọc vector ảnh thực từ [data/test_vectors/mlp_test_vector_pkg.vhd](data/test_vectors/mlp_test_vector_pkg.vhd)) cùng các unit testbench khác trong `MLP_FPGA.srcs/sim_1/new/`.
3. Có thể sử dụng trực tiếp file bitstream [design_1_wrapper.bit](Vivado/MLP_FPGA/MLP_FPGA.runs/impl_1/design_1_wrapper.bit) để nạp xuống bo **Arty A7-35T**, hoặc dùng [MLP.xsa](Vivado/MLP_FPGA/MLP.xsa) / [tkhtn_MLP.xsa](Vivado/MLP_FPGA/tkhtn_MLP.xsa) để lập trình ứng dụng C trên **Vitis**.
