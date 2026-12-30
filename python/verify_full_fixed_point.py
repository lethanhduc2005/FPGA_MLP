
import numpy as np
from pathlib import Path
from sklearn.datasets import load_digits
from sklearn.model_selection import train_test_split

MODELS_DIR = Path(__file__).resolve().parent.parent / "data" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)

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
# 2. LOAD FLOAT MODEL
# ==========================================

f = np.load(MODELS_DIR / "mlp_weights_float.npz")

W1_float = f["W1"]
b1_float = f["b1"]
W2_float = f["W2"]
b2_float = f["b2"]

# ==========================================
# 3. LOAD INT8 MODEL
# ==========================================

q = np.load(MODELS_DIR / "mlp_weights_int8_full.npz")

W1 = q["W1"].astype(np.int64)
b1 = q["b1"].astype(np.int64)

W2 = q["W2"].astype(np.int64)
b2 = q["b2"].astype(np.int64)

S_X = float(q["S_X"])
S_B1 = float(q["S_B1"])
S_H = float(q["S_H"])
S_B2 = float(q["S_B2"])

# ==========================================
# 4. FLOAT REFERENCE
# ==========================================

z1 = X_test @ W1_float + b1_float
h = np.maximum(z1, 0.0)

logits_float = h @ W2_float + b2_float

pred_float = np.argmax(logits_float, axis=1)

# ==========================================
# 5. QUANTIZE INPUT
# ==========================================

X_int8 = np.clip(
    np.rint(X_test / S_X),
    0,
    127
).astype(np.int8)

# ==========================================
# 6. LAYER 1 - INT32 ACCUMULATOR
# ==========================================

acc1 = (
    X_int8.astype(np.int64) @ W1
) + b1

# ==========================================
# 7. LAYER 1 - Q31 REQUANTIZATION
# ==========================================

M1 = round((S_B1 / S_H) * (2**31))

acc1_relu = np.maximum(acc1, 0)

product1 = acc1_relu * M1

H_int8 = (
    (product1 + (1 << 30)) >> 31
)

H_int8 = np.clip(
    H_int8,
    0,
    127
).astype(np.int8)

# ==========================================
# 8. LAYER 2 - INT32 ACCUMULATOR
# ==========================================

acc2 = (
    H_int8.astype(np.int64) @ W2
) + b2

# ==========================================
# 9. ARGMAX
# ==========================================

pred_fixed = np.argmax(acc2, axis=1)

# ==========================================
# 10. VALIDATION
# ==========================================

accuracy_float = np.mean(pred_float == y_test)
accuracy_fixed = np.mean(pred_fixed == y_test)

agreement = np.mean(pred_float == pred_fixed)

print("===== FULL FIXED-POINT MLP =====")

print("Q31 multiplier:", M1)

print("\nFLOAT accuracy:",
      accuracy_float * 100, "%")

print("FIXED INT8 accuracy:",
      accuracy_fixed * 100, "%")

print("Prediction agreement:",
      agreement * 100, "%")

print("\nHidden INT8 range:",
      H_int8.min(), "to", H_int8.max())

print("Output accumulator range:",
      acc2.min(), "to", acc2.max())

# ==========================================
# 11. SAVE FIXED-POINT PARAMETERS
# ==========================================

np.savez(
    MODELS_DIR / "mlp_fixed_point_params.npz",
    M1=np.int64(M1),
    SHIFT=np.int32(31),
    S_B2=np.float32(S_B2)
)

print("\nSaved: mlp_fixed_point_params.npz")

if np.array_equal(pred_float, pred_fixed):
    print("\nPASS: Full fixed-point MLP matches FLOAT predictions!")
else:
    print("\nWARNING: Some predictions are different.")
