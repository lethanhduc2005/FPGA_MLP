
import numpy as np
from pathlib import Path

MODELS_DIR = Path(__file__).resolve().parent.parent / "data" / "models"

# Load calibration data
params = np.load(MODELS_DIR / "mlp_activation_params.npz")

S_B1 = float(params["S_B1"])
S_H = float(params["S_H"])

# Calculate requantization ratio
R1 = S_B1 / S_H

# Q31 fixed-point multiplier
M1 = int(round(R1 * (2**31)))

# Reconstruct ratio from integer multiplier
R1_fixed = M1 / (2**31)

print("===== FIXED-POINT PARAMETERS =====")
print("R1:", R1)
print("M1:", M1)
print("R1 reconstructed:", R1_fixed)

print("Relative error:",
      abs(R1 - R1_fixed) / R1 * 100, "%")
