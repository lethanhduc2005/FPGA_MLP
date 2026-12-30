
import numpy as np
from pathlib import Path

MODELS_DIR = Path(__file__).resolve().parent.parent / "data" / "models"

# Load FLOAT weights
float_data = np.load(MODELS_DIR / "mlp_weights_float.npz")

W1_float = float_data["W1"]
W2_float = float_data["W2"]

# Load INT8 weights
int8_data = np.load(MODELS_DIR / "mlp_weights_int8.npz")

W1_int8 = int8_data["W1"]
W2_int8 = int8_data["W2"]

S_W1 = float(int8_data["S_W1"])
S_W2 = float(int8_data["S_W2"])

# Reconstruct FLOAT weights from INT8
W1_reconstructed = W1_int8.astype(np.float32) * S_W1
W2_reconstructed = W2_int8.astype(np.float32) * S_W2

# Calculate absolute errors
error_W1 = np.abs(W1_float - W1_reconstructed)
error_W2 = np.abs(W2_float - W2_reconstructed)

# Display results
print("===== QUANTIZATION ERROR =====")

print("\nW1:")
print("Scale:", S_W1)
print("Max error:", np.max(error_W1))
print("Mean error:", np.mean(error_W1))

print("\nW2:")
print("Scale:", S_W2)
print("Max error:", np.max(error_W2))
print("Mean error:", np.mean(error_W2))

print("\n===== VERIFICATION =====")
print("W1 shape:", W1_int8.shape)
print("W2 shape:", W2_int8.shape)

print("W1 dtype:", W1_int8.dtype)
print("W2 dtype:", W2_int8.dtype)
