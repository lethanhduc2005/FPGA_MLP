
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
# 2. LOAD FLOAT BIASES
# ==========================================

float_data = np.load(MODELS_DIR / "mlp_weights_float.npz")

b1 = float_data["b1"]

# ==========================================
# 3. LOAD INT8 WEIGHTS
# ==========================================

int8_data = np.load(MODELS_DIR / "mlp_weights_int8.npz")

W1_int8 = int8_data["W1"]
S_W1 = float(int8_data["S_W1"])

# ==========================================
# 4. QUANTIZE INPUT
# ==========================================

S_X = 1.0 / 127.0

X_int8 = np.clip(
    np.rint(X_train / S_X),
    0,
    127
).astype(np.int8)

# ==========================================
# 5. QUANTIZE BIAS LAYER 1 TO INT32
# ==========================================

S_B1 = S_X * S_W1

b1_int32 = np.rint(
    b1 / S_B1
).astype(np.int32)

# ==========================================
# 6. INTEGER MAC - HIDDEN LAYER
# ==========================================

acc_hidden = (
    X_int8.astype(np.int32)
    @ W1_int8.astype(np.int32)
)

acc_hidden += b1_int32

# Convert accumulator back to FLOAT
z_hidden = acc_hidden.astype(np.float32) * S_B1

# Apply ReLU
h_float = np.maximum(z_hidden, 0.0)

# ==========================================
# 7. CALIBRATE HIDDEN ACTIVATION SCALE
# ==========================================

max_hidden = float(np.max(h_float))

S_H = max_hidden / 127.0

# Quantize hidden activation
h_int8 = np.clip(
    np.rint(h_float / S_H),
    0,
    127
).astype(np.int8)

# Reconstruct hidden activation
h_reconstructed = h_int8.astype(np.float32) * S_H

# Calculate activation error
activation_error = np.abs(
    h_float - h_reconstructed
)

# ==========================================
# 8. SAVE QUANTIZATION PARAMETERS
# ==========================================

np.savez(
    MODELS_DIR / "mlp_activation_params.npz",
    S_X=np.float32(S_X),
    S_H=np.float32(S_H),
    S_B1=np.float32(S_B1),
    b1_int32=b1_int32
)

# ==========================================
# 9. DISPLAY RESULTS
# ==========================================

print("===== INPUT QUANTIZATION =====")
print("S_X:", S_X)
print("Input INT8 range:", X_int8.min(), "to", X_int8.max())

print("\n===== BIAS LAYER 1 =====")
print("S_B1:", S_B1)
print("Bias INT32 range:", b1_int32.min(), "to", b1_int32.max())

print("\n===== HIDDEN ACTIVATION =====")
print("Maximum activation:", max_hidden)
print("S_H:", S_H)

print("Hidden INT8 range:",
      h_int8.min(), "to", h_int8.max())

print("Max activation error:",
      np.max(activation_error))

print("Mean activation error:",
      np.mean(activation_error))

print("\nSaved: mlp_activation_params.npz")
