
import numpy as np
from pathlib import Path

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
MODELS_DIR = DATA_DIR / "models"
MEMORY_DIR = DATA_DIR / "memory"

# ==========================================
# 1. LOAD ORIGINAL EXPORTED ARRAYS
# ==========================================

data = np.load(MODELS_DIR / "mlp_weights_int8_full.npz")

W1 = data["W1"]
W2 = data["W2"]
b1 = data["b1"]
b2 = data["b2"]

# ==========================================
# 2. EXPECTED MEMORY ARRAYS
# ==========================================

expected_weights = np.concatenate([
    W1.T.reshape(-1),
    W2.T.reshape(-1)
]).astype(np.int32)

expected_biases = np.concatenate([
    b1,
    b2
]).astype(np.int64)

# ==========================================
# 3. HEX TO SIGNED INTEGER
# ==========================================

def hex_to_signed(value, bits):

    unsigned_value = int(value, 16)

    sign_bit = 1 << (bits - 1)
    full_range = 1 << bits

    if unsigned_value & sign_bit:
        return unsigned_value - full_range

    return unsigned_value


def read_mem(filename, bits):

    lines = Path(filename).read_text(
        encoding="ascii"
    ).splitlines()

    values = []

    for line in lines:

        line = line.strip()

        if not line:
            continue

        values.append(
            hex_to_signed(line, bits)
        )

    return np.array(values, dtype=np.int64)


# ==========================================
# 4. READ MEM FILES
# ==========================================

actual_weights = read_mem(MEMORY_DIR / "weights_int8.mem", 8)
actual_biases = read_mem(MEMORY_DIR / "biases_int32.mem", 32)

# ==========================================
# 5. CHECK MEMORY DEPTH
# ==========================================

print("===== MEMORY DEPTH CHECK =====")

print("Weight ROM:", len(actual_weights))
print("Bias ROM:", len(actual_biases))

assert len(actual_weights) == 1184
assert len(actual_biases) == 26

# ==========================================
# 6. CHECK DATA CONTENT
# ==========================================

print("\n===== DATA CONTENT CHECK =====")

assert np.array_equal(
    actual_weights,
    expected_weights
)

assert np.array_equal(
    actual_biases,
    expected_biases
)

print("Weight ROM: PASS")
print("Bias ROM: PASS")

# ==========================================
# 7. CHECK COE FILES
# ==========================================

def read_coe(filename, bits):

    content = Path(filename).read_text(
        encoding="ascii"
    )

    assert "memory_initialization_radix=16;" in content
    assert "memory_initialization_vector=" in content
    assert content.strip().endswith(";")

    vector = content.split(
        "memory_initialization_vector=", 1
    )[1]

    tokens = [
        item.strip()
        for item in vector.replace(";", "").split(",")
        if item.strip()
    ]

    return np.array(
        [hex_to_signed(x, bits) for x in tokens],
        dtype=np.int64
    )


coe_weights = read_coe(MEMORY_DIR / "weights_int8.coe", 8)
coe_biases = read_coe(MEMORY_DIR / "biases_int32.coe", 32)

assert np.array_equal(coe_weights, expected_weights)
assert np.array_equal(coe_biases, expected_biases)

print("Weight COE: PASS")
print("Bias COE: PASS")

# ==========================================
# 8. DISPLAY ADDRESS EXAMPLES
# ==========================================

print("\n===== ADDRESS VERIFICATION =====")

print("W1 neuron 0, input 0:",
      actual_weights[0])

print("W1 neuron 0, input 1:",
      actual_weights[1])

print("W1 neuron 1, input 0:",
      actual_weights[64])

print("W2 output 0, hidden 0:",
      actual_weights[1024])

print("W2 output 1, hidden 0:",
      actual_weights[1040])

print("Bias 1, neuron 0:",
      actual_biases[0])

print("Bias 2, output 0:",
      actual_biases[16])

print("\nALL EXPORT CHECKS PASSED!")

