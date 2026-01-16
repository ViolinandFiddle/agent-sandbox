import numpy as np
import pandas as pd
from scipy.integrate import solve_ivp
from scipy.optimize import least_squares

# Define Gravity and Mass from notebook
g = 9.81
m = 5.44


# Define the ODE as in the notebook
def ode_rhs(t, y, Cd):
    x, z, vx, vz = y
    v_mag = np.sqrt(vx**2 + vz**2)
    dvxdt = -(Cd / m) * v_mag * vx
    dvzdt = -(Cd / m) * v_mag * vz - g
    return [dxdt, dzdt, dvxdt, dvzdt] if "dxdt" in locals() else [vx, vz, dvxdt, dvzdt]


# Correction: The previous script had a typo in ode_rhs return logic (dxdt/vx).
# Let's be explicit and clear.
def ode_rhs_corrected(t, y, Cd):
    x, z, vx, vz = y
    v_mag = np.sqrt(vx**2 + vz**2)
    dxdt = vx
    dzdt = vz
    dvxdt = -(Cd / m) * v_mag * vx
    dvzdt = -(Cd / m) * v_mag * vz - g
    return [dxdt, dzdt, dvxdt, dvzdt]


def hit_ground(t, y, Cd):
    return y[1]


hit_ground.terminal = True
hit_ground.direction = -1


def simulate(Cd, theta, v0):
    theta_rad = np.radians(theta)
    y0 = [0, 0, v0 * np.cos(theta_rad), v0 * np.sin(theta_rad)]
    # Use a safe t_span and error handling
    try:
        sol = solve_ivp(
            ode_rhs_corrected,
            [0, 100],
            y0,
            args=(Cd,),
            events=hit_ground,
            rtol=1e-9,
            atol=1e-9,
        )
        if sol.t_events[0].size > 0:
            return sol.t_events[0][0], sol.y_events[0][0][0]  # tf, xf
    except Exception:
        pass
    return None, None


# Experimental Data from Notebook
data = pd.DataFrame(
    {
        "t_meas": [12.0, 6.9, 15.3],
        "x_meas": [726.0, 529.0, 618.0],
    }
)

# Nominal Initial Guesses
x0 = np.array([0.002, 30.0, 160.0, 45.0, 160.0, 60.0, 160.0])


def cost_global(params):
    # params: [Cd, theta1, v0_1, theta2, v0_2, theta3, v0_3]
    Cd = params[0]
    res = []

    # 1. Prediction Errors
    for i in range(3):
        th = params[1 + i * 2]
        v = params[2 + i * 2]
        tm = data.at[i, "t_meas"]
        xm = data.at[i, "x_meas"]

        tf, xf = simulate(Cd, th, v)
        if tf is None:
            # Huge penalty if simulation fails
            res.append(100.0)
            res.append(100.0)
        else:
            # Weighted residuals
            res.append((tf - tm) / 1.0)
            res.append((xf - xm) / 10.0)

    # 2. Regularization (Priors)
    # We add residuals for deviation from nominal values.
    # This prevents the solver from drifting too far and makes the system over-determined.
    # Weighting:
    # Cd: expected ~0.002. Deviation of 0.001 is significant. Weight ~ 1/0.001 = 1000?
    # Theta: Deviation of 5 deg is significant. Weight ~ 1/5 = 0.2?
    # v0: Deviation of 10 m/s is significant. Weight ~ 1/10 = 0.1?

    # Let's just use a modest weight to ensure existence of a solution close to x0.
    reg_weight = 0.1

    diff = (params - x0) * reg_weight
    res.extend(diff)

    return np.array(res)


# Now len(res) = 6 (data) + 7 (params) = 13.
# Unknowns = 7.
# 13 >= 7, so LM should work.

print("Running optimization with regularization...")
res_opt = least_squares(cost_global, x0, method="lm")
print("Success:", res_opt.success)
print("Cost:", res_opt.cost)
print("Optimized Params:", res_opt.x)

Cd_est = res_opt.x[0]
print(f"Estimated Cd: {Cd_est:.6f}")

# Check physical validation of the fit
for i in range(3):
    th = res_opt.x[1 + i * 2]
    v = res_opt.x[2 + i * 2]
    tf, xf = simulate(Cd_est, th, v)
    tm = data.at[i, "t_meas"]
    xm = data.at[i, "x_meas"]
    print(
        f"Exp {i}: Ang={th:.1f}, v0={v:.1f} | Time: {tf:.2f} (Meas {tm}), Dist: {xf:.1f} (Meas {xm})"
    )

    # Simple check: Are they close?
    if abs(tf - tm) > 1.0 or abs(xf - xm) > 20.0:
        print(f"  WARNING: exp {i} fit assumes large error.")
    else:
        print(f"  OK: exp {i} fits data well.")
