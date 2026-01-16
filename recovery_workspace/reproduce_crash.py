import numpy as np
import pandas as pd
from scipy.optimize import least_squares

# Mock data and function to replicate the notebook crash environment
data = pd.DataFrame(
    {
        "t_meas": [12.0, 6.9, 15.3],
        "x_meas": [726.0, 529.0, 618.0],
    }
)


def unpack_parameters(params):
    Cd = params[0]
    thetas = []
    v0s = []
    for i in range(3):
        base_idx = 1 + i * 2
        thetas.append(params[base_idx])
        v0s.append(params[base_idx + 1])
    return Cd, thetas, v0s


def simulate_mock(Cd, theta, v0):
    # Dummy simulator
    return 10.0, 600.0, 0.0, None


def cost_function(params, data_df):
    Cd, thetas, v0s = unpack_parameters(params)
    residuals = []
    for i in range(len(data_df)):
        # Mock residuals
        residuals.append(0.1)  # t residual
        residuals.append(1.0)  # x residual
    return np.array(residuals)


x0 = [0.002, 30, 160, 45, 160, 60, 160]

print("Attempting least_squares with lm method on under-determined system...")
try:
    res_opt = least_squares(cost_function, x0, args=(data,), method="lm")
    print("Success (Unexpected)")
except Exception as e:
    print(f"Caught expected exception: {e}")
