
import numpy as np
from pathlib import Path

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
MODELS_DIR = DATA_DIR / "models"
MEMORY_DIR = DATA_DIR / "memory"
MEMORY_DIR.mkdir(parents=True, exist_ok=True)

# ==========================================
# 1. LOAD VERIFIED DATA
# ==========================================

data = np.load(MODELS_DIR / "mlp_weights_int8_full.npz")

W1 = data["W1"]
W2 = data["W2"]

b1 = data["b1"]
b2 = data["b2"]

assert W1.shape == (64, 16)
assert W2.shape == (16, 10)
assert b1.shape == (16,)
assert b2.shape == (10,)

# ==========================================
# 2. REORDER WEIGHTS
# ==========================================

W1_hw = W1.T.reshape(-1)
W2_hw = W2.T.reshape(-1)

weights_hw = np.concatenate(
    [W1_hw, W2_hw]
).astype(np.int8)

biases_hw = np.concatenate(
    [b1, b2]
).astype(np.int32)

# ==========================================
# 3. PAD MEMORY DEPTH
# ==========================================

weights_padded = np.zeros(2048, dtype=np.int8)
biases_padded = np.zeros(32, dtype=np.int32)

weights_padded[:1184] = weights_hw
biases_padded[:26] = biases_hw

# ==========================================
# 4. INTEGER TO HEX
# ==========================================

def to_hex(value, bits):
    mask = (1 << bits) - 1
    return f"{int(value) & mask:0{bits // 4}X}"


# ==========================================
# 5. EXPORT MEMORY FILES
# ==========================================

def export_coe(filename, values, bits):

    hex_values = [
        to_hex(x, bits) for x in values
    ]

    content = (
        "memory_initialization_radix=16;\n"
        "memory_initialization_vector=\n"
        + ",\n".join(hex_values)
        + ";\n"
    )

    (MEMORY_DIR / (filename + ".coe")).write_text(
        content, encoding="ascii"
    )

    (MEMORY_DIR / (filename + ".mem")).write_text(
        "\n".join(hex_values) + "\n",
        encoding="ascii"
    )


export_coe(
    "weights_int8_2048",
    weights_padded,
    8
)

export_coe(
    "biases_int32_32",
    biases_padded,
    32
)

# ==========================================
# 6. VERIFY PADDING
# ==========================================

assert len(weights_padded) == 2048
assert len(biases_padded) == 32

assert np.array_equal(
    weights_padded[:1184], weights_hw
)

assert np.array_equal(
    biases_padded[:26], biases_hw
)

assert np.all(weights_padded[1184:] == 0)
assert np.all(biases_padded[26:] == 0)

print("===== PADDED MEMORY EXPORT =====")

print("Weight ROM: 2048 x 8 bits")
print("Bias ROM: 32 x 32 bits")

print("Weight valid entries: 1184")
print("Bias valid entries: 26")

print("Weight padding: PASS")
print("Bias padding: PASS")

print("\nGenerated files:")
print("weights_int8_2048.coe")
print("weights_int8_2048.mem")
print("biases_int32_32.coe")
print("biases_int32_32.mem")

print("\nALL PADDED EXPORT CHECKS PASSED!")
