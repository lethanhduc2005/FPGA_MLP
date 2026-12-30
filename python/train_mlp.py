
import numpy as np
from pathlib import Path

MODELS_DIR = Path(__file__).resolve().parent.parent / "data" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)

from sklearn.datasets import load_digits
from sklearn.model_selection import train_test_split
from sklearn.neural_network import MLPClassifier
from sklearn.metrics import accuracy_score

# ==========================================
# 1. LOAD DATASET
# ==========================================

digits = load_digits()

X = digits.data.astype(np.float32)
y = digits.target

print("Dataset shape:", X.shape)
print("Label shape:", y.shape)
print("Pixel range:", X.min(), "to", X.max())

# ==========================================
# 2. NORMALIZATION
# ==========================================

X = X / 16.0

print("Normalized range:", X.min(), "to", X.max())

# ==========================================
# 3. TRAIN / TEST SPLIT
# ==========================================

X_train, X_test, y_train, y_test = train_test_split(
    X,
    y,
    test_size=0.2,
    random_state=42,
    stratify=y
)

print("Training samples:", len(X_train))
print("Testing samples:", len(X_test))

# ==========================================
# 4. CREATE MLP MODEL
# ==========================================

model = MLPClassifier(
    hidden_layer_sizes=(16,),
    activation="relu",
    solver="adam",
    max_iter=1500,
    random_state=42
)

# ==========================================
# 5. TRAIN MODEL
# ==========================================

model.fit(X_train, y_train)

print("\nTraining completed.")
print("Iterations:", model.n_iter_)

# ==========================================
# 6. EVALUATE MODEL
# ==========================================

y_pred = model.predict(X_test)

accuracy = accuracy_score(y_test, y_pred)

print("Test Accuracy:", accuracy)

# ==========================================
# 7. EXTRACT WEIGHTS AND BIASES
# ==========================================

W1 = model.coefs_[0]
b1 = model.intercepts_[0]

W2 = model.coefs_[1]
b2 = model.intercepts_[1]

print("\nPARAMETER SHAPES")

print("W1:", W1.shape)
print("b1:", b1.shape)

print("W2:", W2.shape)
print("b2:", b2.shape)

# ==========================================
# 8. CHECK PARAMETER COUNT
# ==========================================

total_weights = W1.size + W2.size
total_biases = b1.size + b2.size

print("\nTotal weights:", total_weights)
print("Total biases:", total_biases)
print("Total parameters:", total_weights + total_biases)
# ==========================================
#  SAVE FLOAT WEIGHTS
# ==========================================

np.savez(
    MODELS_DIR / "mlp_weights_float.npz",
    W1=W1,
    b1=b1,
    W2=W2,
    b2=b2
)

print("\nWeights saved successfully!")
print("File:", MODELS_DIR / "mlp_weights_float.npz")