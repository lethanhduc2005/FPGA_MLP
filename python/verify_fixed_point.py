
import numpy as np
from pathlib import Path
from sklearn.datasets import load_digits
from sklearn.model_selection import train_test_split

MODELS_DIR = Path(__file__).resolve().parent.parent / "data" / "models"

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
# 2. LOAD INT8 MODEL PARAMETERS
# ==========================================

weights = np.load(MODELS_DIR / "mlp_weights_int8_full.npz")

W1 = weights["W1"].astype(np.int32)
b1 = weights["b1"].astype(np.int32)

S_X = float(weights["S_X"])
S_W1 = float(weights["S_W1"])
S_B1 = float(weights["S_B1"])
S_H = float(weights["S_H"])

# ==========================================
# 3. QUANTIZE INPUT
# ==========================================

X_int8 = np.clip(
    np.rint(X_test / S_X),
    0,
    127
).astype(np.int8)

# ==========================================
# 4. CALCULATE INT32 ACCUMULATOR
# ==========================================

acc1 = (
    X_int8.astype(np.int32)
    @ W1
)

acc1 += b1

# ==========================================
# 5. FLOAT-BASED REQUANTIZATION
# Reference result
# ==========================================

acc1_relu = np.maximum(acc1, 0)

H_float_method = np.clip(
    np.rint(
        acc1_relu.astype(np.float64)
        * S_B1 / S_H
    ),
    0,
    127
).astype(np.int32)

# ==========================================
# 6. FIXED-POINT Q31 REQUANTIZATION
# ==========================================

R1 = S_B1 / S_H

M1 = int(round(R1 * (2**31)))

acc64 = acc1_relu.astype(np.int64)

# Multiply using 64-bit arithmetic
product = acc64 * M1

# Round to nearest for nonnegative values
rounded_product = product + (2**30)

# Divide by 2^31 using right shift
H_fixed = rounded_product >> 31

# Saturate to INT8 range
H_fixed = np.clip(
    H_fixed,
    0,
    127
).astype(np.int32)

# ==========================================
# 7. COMPARE BOTH METHODS
# ==========================================

difference = np.abs(
    H_float_method - H_fixed
)

print("===== FIXED-POINT VERIFICATION =====")

print("Q31 multiplier:", M1)

print("Float method range:",
      H_float_method.min(),
      "to",
      H_float_method.max())

print("Fixed-point range:",
      H_fixed.min(),
      "to",
      H_fixed.max())

print("\nMismatched activations:",
      np.count_nonzero(difference))

print("Total activations:",
      difference.size)

print("Maximum integer difference:",
      difference.max())

print("Mean integer difference:",
      difference.mean())

print("\nProduct maximum:",
      product.max())

print("INT64 maximum:",
      np.iinfo(np.int64).max)

# ==========================================
# 8. FINAL CHECK
# ==========================================

if np.count_nonzero(difference) == 0:
    print("\nPASS: Fixed-point matches reference!")
else:
    print("\nWARNING: Some values are different.")
