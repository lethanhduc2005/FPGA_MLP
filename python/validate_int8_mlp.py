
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

float_data = np.load(MODELS_DIR / "mlp_weights_float.npz")

W1_float = float_data["W1"]
b1_float = float_data["b1"]

W2_float = float_data["W2"]
b2_float = float_data["b2"]

# ==========================================
# 3. LOAD INT8 WEIGHTS
# ==========================================

int8_data = np.load(MODELS_DIR / "mlp_weights_int8.npz")

W1_int8 = int8_data["W1"]
W2_int8 = int8_data["W2"]

S_W1 = float(int8_data["S_W1"])
S_W2 = float(int8_data["S_W2"])

# ==========================================
# 4. LOAD CALIBRATION PARAMETERS
# ==========================================

params = np.load(MODELS_DIR / "mlp_activation_params.npz")

S_X = float(params["S_X"])
S_H = float(params["S_H"])

b1_int32 = params["b1_int32"]

S_B1 = S_X * S_W1
S_B2 = S_H * S_W2

# Quantize output-layer bias
b2_int32 = np.rint(
    b2_float / S_B2
).astype(np.int32)

print("===== QUANTIZATION PARAMETERS =====")
print("S_X :", S_X)
print("S_W1:", S_W1)
print("S_B1:", S_B1)
print("S_H :", S_H)
print("S_W2:", S_W2)
print("S_B2:", S_B2)

print("\nBias 2 INT32 range:",
      b2_int32.min(), "to", b2_int32.max())

# ==========================================
# 5. FLOAT32 INFERENCE - REFERENCE
# ==========================================

z1_float = X_test @ W1_float + b1_float

h_float = np.maximum(z1_float, 0.0)

logits_float = h_float @ W2_float + b2_float

pred_float = np.argmax(logits_float, axis=1)

accuracy_float = np.mean(pred_float == y_test)

# ==========================================
# 6. INT8 INPUT QUANTIZATION
# ==========================================

X_test_int8 = np.clip(
    np.rint(X_test / S_X),
    0,
    127
).astype(np.int8)

# ==========================================
# 7. INT8 HIDDEN LAYER
# ==========================================

acc1 = (
    X_test_int8.astype(np.int32)
    @ W1_int8.astype(np.int32)
)

acc1 += b1_int32

# Convert INT32 accumulator to real scale
z1_quant = acc1.astype(np.float32) * S_B1

# ReLU
h1 = np.maximum(z1_quant, 0.0)

# Check activation clipping on TEST data
clipped_count = np.count_nonzero(h1 > 127.0 * S_H)
total_activations = h1.size

# Requantize to INT8
H_int8 = np.clip(
    np.rint(h1 / S_H),
    0,
    127
).astype(np.int8)

# ==========================================
# 8. INT8 OUTPUT LAYER
# ==========================================

acc2 = (
    H_int8.astype(np.int32)
    @ W2_int8.astype(np.int32)
)

acc2 += b2_int32

# All 10 logits have the same positive scale S_B2.
# Therefore, Argmax can operate directly on INT32.

pred_int8 = np.argmax(acc2, axis=1)

accuracy_int8 = np.mean(pred_int8 == y_test)

# ==========================================
# 9. COMPARE RESULTS
# ==========================================

agreement = np.mean(pred_float == pred_int8)

print("\n===== TEST RESULTS =====")

print("FLOAT accuracy:",
      accuracy_float * 100, "%")

print("INT8 accuracy:",
      accuracy_int8 * 100, "%")

print("Prediction agreement:",
      agreement * 100, "%")

print("\n===== ACTIVATION CLIPPING =====")

print("Clipped activations:",
      clipped_count, "/", total_activations)

print("Clipping percentage:",
      clipped_count / total_activations * 100, "%")

# ==========================================
# 10. SAVE COMPLETE INT8 PARAMETERS
# ==========================================

np.savez(
    MODELS_DIR / "mlp_weights_int8_full.npz",
    W1=W1_int8,
    W2=W2_int8,
    b1=b1_int32,
    b2=b2_int32,
    S_X=np.float32(S_X),
    S_W1=np.float32(S_W1),
    S_B1=np.float32(S_B1),
    S_H=np.float32(S_H),
    S_W2=np.float32(S_W2),
    S_B2=np.float32(S_B2)
)

print("\nSaved: mlp_weights_int8_full.npz")
