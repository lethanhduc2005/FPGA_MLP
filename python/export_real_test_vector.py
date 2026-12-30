
import numpy as np
from pathlib import Path

from sklearn.datasets import load_digits
from sklearn.model_selection import train_test_split

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
MODELS_DIR = DATA_DIR / "models"
TEST_VECTOR_DIR = DATA_DIR / "test_vectors"
TEST_VECTOR_DIR.mkdir(parents=True, exist_ok=True)

# ==========================================
# 1. LOAD DATASET
# ==========================================

digits = load_digits()

X = digits.data.astype(np.float32) / 16.0
y = digits.target

X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.2,
    random_state=42,
    stratify=y
)

# ==========================================
# 2. LOAD QUANTIZED MODEL
# ==========================================

q = np.load(MODELS_DIR / "mlp_weights_int8_full.npz")
fixed = np.load(MODELS_DIR / "mlp_fixed_point_params.npz")

W1 = q["W1"].astype(np.int64)
W2 = q["W2"].astype(np.int64)

b1 = q["b1"].astype(np.int64)
b2 = q["b2"].astype(np.int64)

S_X = float(q["S_X"])
M1 = int(fixed["M1"])

assert W1.shape == (64, 16)
assert W2.shape == (16, 10)

assert b1.shape == (16,)
assert b2.shape == (10,)

# ==========================================
# 3. QUANTIZE TEST INPUTS
# ==========================================

X_test_int8 = np.clip(
    np.rint(X_test / S_X),
    0,
    127
).astype(np.int64)

# ==========================================
# 4. FIXED-POINT HIDDEN LAYER
# ==========================================

acc1 = X_test_int8 @ W1 + b1

acc1_relu = np.maximum(acc1, 0)

H_int8 = (
    (acc1_relu * M1 + (1 << 30)) >> 31
)

H_int8 = np.clip(
    H_int8,
    0,
    127
)

# ==========================================
# 5. FIXED-POINT OUTPUT LAYER
# ==========================================

logits = H_int8 @ W2 + b2

predictions = np.argmax(logits, axis=1)

# ==========================================
# 6. SELECT A CORRECTLY CLASSIFIED IMAGE
# ==========================================

correct_indices = np.flatnonzero(
    predictions == y_test
)

if len(correct_indices) == 0:
    raise RuntimeError("No correctly classified test image found.")

sample_pos = int(correct_indices[0])

pixels = X_test_int8[sample_pos]
sample_logits = logits[sample_pos]

expected_prediction = int(predictions[sample_pos])
expected_label = int(y_test[sample_pos])
expected_max_logit = int(sample_logits[expected_prediction])

# ==========================================
# 7. GENERATE VHDL PACKAGE
# ==========================================

lines = []

for i, value in enumerate(pixels):
    lines.append(
        f"        {i} => to_signed({int(value)}, 8)"
    )

pixel_list = ",\n".join(lines)

package_text = f"""
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package mlp_test_vector_pkg is

    type pixel_array_t is array (0 to 63)
        of signed(7 downto 0);

    constant TEST_PIXELS : pixel_array_t := (
{pixel_list}
    );

    constant EXPECTED_LABEL : natural := {expected_label};

    constant EXPECTED_PREDICTION : natural :=
        {expected_prediction};

    constant EXPECTED_MAX_LOGIT : integer :=
        {expected_max_logit};

end package mlp_test_vector_pkg;
"""

(TEST_VECTOR_DIR / "mlp_test_vector_pkg.vhd").write_text(
    package_text.strip() + "\n",
    encoding="utf-8"
)

# ==========================================
# 8. DISPLAY REFERENCE RESULTS
# ==========================================

print("===== REAL IMAGE TEST VECTOR =====")

print("Test sample position:", sample_pos)
print("Actual digit label:", expected_label)

print("Expected prediction:", expected_prediction)
print("Expected max logit:", expected_max_logit)

print("\n64 INT8 INPUT PIXELS:")
print(pixels.tolist())

print("\n===== PYTHON LOGITS =====")

for i, value in enumerate(sample_logits):
    print(f"Logit[{i}] = {int(value)}")

print("\nGenerated: mlp_test_vector_pkg.vhd")
print("ALL PYTHON REFERENCE CHECKS PASSED!")

