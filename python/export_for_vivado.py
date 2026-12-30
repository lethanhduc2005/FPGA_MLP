
import numpy as np
from pathlib import Path

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
MODELS_DIR = DATA_DIR / "models"
MEMORY_DIR = DATA_DIR / "memory"
MODELS_DIR.mkdir(parents=True, exist_ok=True)
MEMORY_DIR.mkdir(parents=True, exist_ok=True)

# ==========================================
# 1. LOAD QUANTIZED MODEL
# ==========================================

data = np.load(MODELS_DIR / "mlp_weights_int8_full.npz")
fixed = np.load(MODELS_DIR / "mlp_fixed_point_params.npz")

W1 = data["W1"]
W2 = data["W2"]

b1 = data["b1"]
b2 = data["b2"]

M1 = int(fixed["M1"])
SHIFT = int(fixed["SHIFT"])

# ==========================================
# 2. CHECK SHAPES AND DATA TYPES
# ==========================================

assert W1.shape == (64, 16)
assert W2.shape == (16, 10)

assert b1.shape == (16,)
assert b2.shape == (10,)

assert W1.dtype == np.int8
assert W2.dtype == np.int8

assert b1.dtype == np.int32
assert b2.dtype == np.int32

# ==========================================
# 3. REORDER WEIGHTS
# ==========================================

# W1: input-major -> neuron-major
W1_hw = W1.T.reshape(-1)

# W2: hidden-major -> output-major
W2_hw = W2.T.reshape(-1)

# Combine both layers
weights_hw = np.concatenate(
    (W1_hw, W2_hw)
).astype(np.int8)

# Combine biases
biases_hw = np.concatenate(
    (b1, b2)
).astype(np.int32)

# ==========================================
# 4. CHECK MEMORY ORGANIZATION
# ==========================================

assert len(W1_hw) == 1024
assert len(W2_hw) == 160

assert len(weights_hw) == 1184
assert len(biases_hw) == 26

# Verify address mapping
assert np.array_equal(W1_hw[:64], W1[:, 0])
assert np.array_equal(W2_hw[:16], W2[:, 0])

# ==========================================
# 5. CONVERT SIGNED INTEGER TO HEX
# ==========================================

def to_hex(value, bits):
    mask = (1 << bits) - 1
    return f"{int(value) & mask:0{bits // 4}X}"


# ==========================================
# 6. WRITE .MEM AND .COE FILES
# ==========================================

def export_memory(filename, values, bits):

    hex_values = [
        to_hex(value, bits)
        for value in values
    ]

    # Plain HEX: one memory word per line
    (MEMORY_DIR / (filename + ".mem")).write_text(
        "\n".join(hex_values) + "\n",
        encoding="ascii"
    )

    # Vivado Block Memory Generator COE
    coe_content = (
        "memory_initialization_radix=16;\n"
        "memory_initialization_vector=\n"
        + ",\n".join(hex_values)
        + ";\n"
    )

    (MEMORY_DIR / (filename + ".coe")).write_text(
        coe_content,
        encoding="ascii"
    )


export_memory(
    "weights_int8",
    weights_hw,
    8
)

export_memory(
    "biases_int32",
    biases_hw,
    32
)

# ==========================================
# 7. SAVE FIXED-POINT CONSTANTS
# ==========================================

constants = f"""
MLP Architecture: 64-16-10

W1 weights: 1024
W2 weights: 160
Total weights: 1184

Bias 1: 16
Bias 2: 10
Total biases: 26

Q31 multiplier M1: {M1}
Requantization shift: {SHIFT}

W1 address = neuron * 64 + input
W2 address = 1024 + output * 16 + hidden

Bias 1 address = neuron
Bias 2 address = 16 + output
"""

(MODELS_DIR / "mlp_hw_constants.txt").write_text(
    constants.strip() + "\n",
    encoding="utf-8"
)

# ==========================================
# 8. DISPLAY RESULTS
# ==========================================

print("===== VIVADO MEMORY EXPORT =====")

print("Weight memory entries:", len(weights_hw))
print("Weight memory width: 8 bits")

print("Bias memory entries:", len(biases_hw))
print("Bias memory width: 32 bits")

print("\nW1 first 8 HEX values:")
print([to_hex(x, 8) for x in W1_hw[:8]])

print("\nW2 first 8 HEX values:")
print([to_hex(x, 8) for x in W2_hw[:8]])

print("\nBias 1 first 4 HEX values:")
print([to_hex(x, 32) for x in b1[:4]])

print("\nQ31 multiplier:", M1)
print("Q31 shift:", SHIFT)

print("\nExport completed successfully!")
