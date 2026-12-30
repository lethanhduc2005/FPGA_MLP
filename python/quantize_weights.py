
import numpy as np
from pathlib import Path

MODELS_DIR = Path(__file__).resolve().parent.parent / "data" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)

# 1. Load original FLOAT weights
data = np.load(MODELS_DIR / "mlp_weights_float.npz")

W1 = data["W1"]
b1 = data["b1"]
W2 = data["W2"]
b2 = data["b2"]

# 2. Calculate symmetric quantization scales
S_W1 = np.max(np.abs(W1)) / 127.0
S_W2 = np.max(np.abs(W2)) / 127.0

# 3. Quantize weights to INT8
W1_int8 = np.clip(
    np.rint(W1 / S_W1), -127, 127
).astype(np.int8)

W2_int8 = np.clip(
    np.rint(W2 / S_W2), -127, 127
).astype(np.int8)

# 4. Save INT8 weights and their scales
# Biases remain FLOAT32 for now
np.savez(
    MODELS_DIR / "mlp_weights_int8.npz",
    W1=W1_int8,
    W2=W2_int8,
    b1=b1,
    b2=b2,
    S_W1=np.float32(S_W1),
    S_W2=np.float32(S_W2)
)

# 5. Display results
print("W1 scale:", S_W1)
print("W2 scale:", S_W2)

print("\nW1 INT8:", W1_int8.shape, W1_int8.dtype)
print("W2 INT8:", W2_int8.shape, W2_int8.dtype)

print("\nW1 INT8 range:", W1_int8.min(), "to", W1_int8.max())
print("W2 INT8 range:", W2_int8.min(), "to", W2_int8.max())

print("\nSaved: mlp_weights_int8.npz")
