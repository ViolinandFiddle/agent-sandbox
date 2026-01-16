import json

# DEFINITIVE BUILDER SCRIPT
# 1. Preserves ALL "Novice-Friendly" comments from recovery_workspace/rebuild_notebook.py
# 2. Includes NEW Professional Visualizations for Ex 3 and Ex 4


def create_notebook_structure():
    return {
        "cells": [],
        "metadata": {
            "kernelspec": {
                "display_name": "Python 3",
                "language": "python",
                "name": "python3",
            },
            "language_info": {
                "codemirror_mode": {"name": "ipython", "version": 3},
                "file_extension": ".py",
                "mimetype": "text/x-python",
                "name": "python",
                "nbconvert_exporter": "python",
                "pygments_lexer": "ipython3",
                "version": "3.8.10",
            },
        },
        "nbformat": 4,
        "nbformat_minor": 5,
    }


def create_markdown_cell(source):
    return {
        "cell_type": "markdown",
        "metadata": {},
        "source": [line + "\n" for line in source.split("\n")],
    }


def create_code_cell(source):
    return {
        "cell_type": "code",
        "execution_count": None,
        "metadata": {},
        "outputs": [],
        "source": [line + "\n" for line in source.split("\n")],
    }


if __name__ == "__main__":
    nb = create_notebook_structure()

    # --- Intro ---
    intro_md = """# TA Guide: Homework 1 - Cannonball Trajectory with Drag

**Topic:** Computing and Data Analysis Review
**Course:** Graduate Physics/Engineering
**Objective:** Model cannonball motion with quadratic drag, check against data, estimate parameters, and perform uncertainty quantification.

---

### **Overview for TAs**
This homework is designed to verify that students can:
1.  Derive equations of motion from physical principles.
2.  Implement numerical integration for ODEs (using `solve_ivp`).
3.  Visualize model predictions vs. experimental data.
4.  Perform parameter estimation using least-squares optimization.
5.  Quantify uncertainties using Covariance Matrices or Monte Carlo methods.
6.  Solve boundary value problems (shooting method).

**Common Student Pitfalls:**
*   **Sign errors in drag:** Students often write $F_d = -C_d v^2$ without handling the direction component properly (using $v|v|$ or vector forms).
*   **Event handling:** Ignoring the `events` parameter in `solve_ivp` leads to "flying underground" or manual interpolation errors.
*   **Initial Conditions:** Mixing up degrees vs radians for trigonometric functions.
*   **Uncertainty:** Confusion between the covariance of *parameters* (Ex 5) and the covariance of *predictions* (Ex 7)."""
    nb["cells"].append(create_markdown_cell(intro_md))

    # --- Imports & Style (Enhanced) ---
    imports_code = """import numpy as np
import matplotlib.pyplot as plt
import pandas as pd
from scipy.integrate import solve_ivp
from scipy.optimize import least_squares
from scipy.optimize import fsolve

# Global Constants
g = 9.81  # Gravity in m/s^2
m = 5.44  # Mass of the cannonball in kg (approx 12 lbs)

# --- VISUALIZATION SETTINGS ---
# Set global plot style for professional consistent legends and labels
plt.rcParams['figure.figsize'] = (10, 6)
plt.rcParams['axes.grid'] = True
plt.rcParams['grid.linestyle'] = '--'
plt.rcParams['grid.alpha'] = 0.6
plt.rcParams['legend.fontsize'] = 10
plt.rcParams['axes.labelsize'] = 12
plt.rcParams['xtick.labelsize'] = 10
plt.rcParams['ytick.labelsize'] = 10"""
    nb["cells"].append(create_code_cell(imports_code))

    # --- Exercise 1 ---
    ex1_intro = """## Exercise 1: Derivation

**Problem:** Derive the system of differential equations derived in the introduction from Newton's second law and the definition of the drag force. Show that:
$$ m \\frac{dv_x}{dt}=-\\bar{C}_D v_x |v | $$
$$ m \\frac{dv_z}{dt} = -mg - \\bar{C}_D v_z | v | $$

### TA Notes: Before You Start
*   **Concept:** Newton's 2nd Law in vector form $\\vec{F} = m\\vec{a}$.
*   **Coordinate System:** Define $x$ as horizontal (positive right), $z$ as vertical (positive up). Gravity acts in $-z$.
*   **Drag Force Direction:** Drag always acts opposite to the velocity vector $\\vec{v}$."""
    nb["cells"].append(create_markdown_cell(ex1_intro))

    ex1_solution = """### Solution Derivation

1.  **Define Vectors:**
    *   Velocity vector: $\\vec{v} = v_x \\hat{i} + v_z \\hat{k}$
    *   Speed (magnitude): $|v| = \\sqrt{v_x^2 + v_z^2}$

2.  **Forces:**
    *   Gravity: $\\vec{F}_g = -mg \\hat{k}$
    *   Quadratic Drag: $\\vec{F}_d = -C_D |v| \\vec{v}$ (Opposite to velocity)
        *   $\\vec{F}_d = -C_D |v| (v_x \\hat{i} + v_z \\hat{k})$
        *   $\\vec{F}_d = (-C_D |v| v_x) \\hat{i} + (-C_D |v| v_z) \\hat{k}$

3.  **Newton's Second Law ($x$-component):**
    $$ m a_x = \\sum F_x $$
    $$ m \\frac{dv_x}{dt} = -C_D |v| v_x $$

4.  **Newton's Second Law ($z$-component):**
    $$ m a_z = \\sum F_z $$
    $$ m \\frac{dv_z}{dt} = -mg - C_D |v| v_z $$

---
### TA Review: Common Mistakes
*   **Missing Modulus:** Students often write $v_x^2$ instead of $v_x |v|$. This is wrong because it changes sign logic.
*   **Sign Errors:** Forgetting the negative sign in the drag term.
*   **Gravity:** Forgetting gravity in the z-term or adding it to x-term."""
    nb["cells"].append(create_markdown_cell(ex1_solution))

    # --- Exercise 2 (WITH FULL COMMENTARY) ---
    ex2_intro = """## Exercise 2: Simulation Function

**Problem:** Write a function `simulate_experiment` that takes parameters ($C_D$, $\\theta$, $v_0$) and returns final time, location, and velocity.

### TA Notes: Before You Start
*   **Goal:** Create a reusable function to simulate the flight.
*   **Tool:** `scipy.integrate.solve_ivp`. It's better than `odeint` for event handling (stopping when hitting the ground).
*   **Events:** We need to stop the simulation exactly when $z(t)=0$."""
    nb["cells"].append(create_markdown_cell(ex2_intro))

    ex2_code = """def ode_rhs(t, y, Cd):
    \"\"\"
    Computes the derivatives [dxdt, dzdt, dvxdt, dvzdt] for the ODE solver.
    
    Args:
        t (float): Current time in seconds. (Required by solve_ivp interface)
        y (list): Current state vector [x, z, vx, vz].
        Cd (float): Drag coefficient parameter.
        
    Returns:
        list: Derivatives [v_x, v_z, a_x, a_z].
    \"\"\"
    # Unpack the state vector for clarity
    x, z, vx, vz = y
    
    # Calculate current speed (magnitude of velocity vector)
    # Why? Drag depends on speed squared, but directed opposite to velocity.
    v_mag = np.sqrt(vx**2 + vz**2)
    
    # 1. Kinematics: derivative of position is velocity
    dxdt = vx
    dzdt = vz
    
    # 2. Dynamics: derivative of velocity is force/mass (a = F/m)
    # Drag force x-component: F_d_x = -Cd * |v| * vx
    dvxdt = -(Cd / m) * v_mag * vx
    
    # Drag force z-component: F_d_z = -Cd * |v| * vz
    # Gravity acts downwards: -g
    dvzdt = -(Cd / m) * v_mag * vz - g
    
    return [dxdt, dzdt, dvxdt, dvzdt]


def hit_ground(t, y, Cd):
    \"\"\"
    Event function for solve_ivp. Returns 0 when the cannonball hits the ground (z=0).
    Solve_ivp looks for root(hit_ground(t, y)) = 0.
    \"\"\"
    # y[1] is the altitude z. We want to stop when z = 0.
    return y[1]

# Stop the integration when hit_ground returns 0
hit_ground.terminal = True
# Only trigger when crossing from positive to negative (falling)
hit_ground.direction = -1


def simulate_experiment(Cd, theta_deg, v0, tmax=100):
    \"\"\"
    Simulates the flight of a cannonball.
    
    Args:
        Cd (float): Drag coefficient.
        theta_deg (float): Launch angle in degrees.
        v0 (float): Initial velocity in m/s.
        tmax (float): Maximum allowed simulation time (failsafe).
        
    Returns:
        tuple: (final_time, final_x_distance, final_speed, full_solution_object)
               Returns (None, None, None, sol) if it never hits fluid.
    \"\"\"
    
    # 1. Convert units: degrees to radians for numpy functions
    theta_rad = np.radians(theta_deg)
    
    # 2. Initial State Vector: [x=0, z=0, vx, vz]
    # vx = v0 * cos(theta)
    # vz = v0 * sin(theta)
    y0 = [0, 0, v0 * np.cos(theta_rad), v0 * np.sin(theta_rad)]
    
    # 3. Solve the ODE
    # We pass 'args=(Cd,)' which are forwarded to ode_rhs and hit_ground
    sol = solve_ivp(
        fun=ode_rhs,
        t_span=[0, tmax],     # Time interval to simulate
        y0=y0,                # Initial conditions
        args=(Cd,),           # Extra arguments for the ODE function
        events=hit_ground,    # Stopping condition
        dense_output=True,    # Allows us to interpolate the solution later
        rtol=1e-6, atol=1e-9  # Error tolerances (keep them tight)
    )
    
    # 4. Check results
    # sol.t_events[0] contains the time(s) where the event triggered
    if sol.t_events[0].size == 0:
        print("Warning: Simulation finished without hitting the ground!")
        return None, None, None, sol
        
    # Extract the exact moment of impact
    tf = sol.t_events[0][0]
    
    # Extract the full state at impact [x, z, vx, vz]
    # y_events is a list of arrays (one for each event type). We have 1 event.
    final_state = sol.y_events[0][0]
    xf = final_state[0]  # Final x distance
    
    # Calculate final speed on impact
    vf = np.sqrt(final_state[2]**2 + final_state[3]**2)
    
    return tf, xf, vf, sol"""
    nb["cells"].append(create_code_cell(ex2_code))

    ex2_review = """### TA Review: Code Check
*   **Radians Conversion:** Did they convert `theta` to radians? `np.cos` takes radians.
*   **Args Tuple:** In `solve_ivp`, `args=(Cd,)` must be a tuple. `(Cd)` is just a float, `(Cd,)` is a tuple.
*   **Event Direction:** `direction=-1` is crucial. Otherwise, it might trigger at $t=0$ because $z=0$ initially."""
    nb["cells"].append(create_markdown_cell(ex2_review))

    # --- Demo Visualization ---
    demo_vis_code = """# DEMO: Visualize the physics
# Now that simulate_experiment is defined, we can verify it.
test_angles = [30, 45, 60]
test_v0 = 160
test_Cd = 0.002

plt.figure(figsize=(10, 6))

for ang in test_angles:
    tf, xf, vf, sol = simulate_experiment(test_Cd, ang, test_v0)
    # Check if sol exists to avoid errors if function returns None
    if sol is not None and hasattr(sol, 'y'):
        plt.plot(sol.y[0], sol.y[1], label=f"Angle={ang} deg (Dist={xf:.1f} m)")

plt.title(f"Trajectory Demo")
plt.xlabel("Distance x (m)")
plt.ylabel("Altitude z (m)")
plt.axhline(0, color="black", linewidth=1)
plt.grid(True, linestyle="--", alpha=0.5)
plt.legend()
plt.axis("equal")
plt.show()"""
    nb["cells"].append(create_code_cell(demo_vis_code))

    # --- Exercise 3 ---
    ex3_intro = """## Exercise 3: Verification with Experimental Data

**Problem:** Compare your simulation against the provided experimental data.

### TA Notes: Before You Start
*   **Data:** Provided in the assignment.
*   **Goal:** Sanity check. If the model doesn't match the data reasonably well, Ex 4 (fitting) will fail."""
    nb["cells"].append(create_markdown_cell(ex3_intro))

    ex3_data_code = """# Experimental Data (Provided in problem statement)
# t_meas: Total flight time (s)
# x_meas: Total measured distance (m)

data = pd.DataFrame({
    "t_meas": [12.0, 6.9, 15.3],     # Measured flight time
    "x_meas": [726.0, 529.0, 618.0], # Measured distance
})

print("Experimental Data Loaded:")
print(data)"""
    nb["cells"].append(create_code_cell(ex3_data_code))

    ex3_review = """### TA Review
*   ensure data is entered correctly."""
    nb["cells"].append(create_markdown_cell(ex3_review))

    # --- NEW: Exercise 3 Visualization ---
    ex3_vis_code = """# Exercise 3: Visualization - Calculated vs Actual
def plot_verification(data_df):
    plt.figure(figsize=(14, 6))
    
    # Subplot 1: Horizontal Distance x(t)
    plt.subplot(1, 2, 1)
    plt.title("Horizontal Position: Model vs Data")
    plt.xlabel("Time (s)")
    plt.ylabel("Distance x (m)")
    
    # Plot Data Points
    # Note: We plot them on the x(t) graph.
    # We suspect the 3 data points correspond to the 3 nominal angles roughly.
    plt.scatter(data_df['t_meas'], data_df['x_meas'], 
                color='red', label='Experimental Data', zorder=5, s=100)
                
    nominal_angles = [30, 45, 60]
    Cd_guess = 0.002
    v0_guess = 160.0
    
    # Use a color map to help distinguish
    colors = ['blue', 'orange', 'green']
    
    for i, ang in enumerate(nominal_angles):
        tf, xf, vf, sol = simulate_experiment(Cd_guess, ang, v0_guess)
        if sol is not None:
             plt.plot(sol.t, sol.y[0], color=colors[i], linestyle='--', label=f'Model ($C_D$={Cd_guess}, $\\theta$={ang})')

    plt.legend()
    plt.grid(True)

    # Subplot 2: Vertical Altitude z(t)
    plt.subplot(1, 2, 2)
    plt.title("Vertical Altitude: Model vs Data")
    plt.xlabel("Time (s)")
    plt.ylabel("Altitude z (m)")
    
    for i, ang in enumerate(nominal_angles):
        tf, xf, vf, sol = simulate_experiment(Cd_guess, ang, v0_guess)
        if sol is not None:
             plt.plot(sol.t, sol.y[1], color=colors[i], linestyle='--', label=f'Model ($\\theta$={ang})')

    # Plot Impact Times (z=0)
    plt.scatter(data_df['t_meas'], np.zeros(len(data_df)), 
                color='red', marker='x', label='Impact Time (z=0)', s=100)

    plt.legend()
    plt.tight_layout()
    plt.show()

plot_verification(data)"""
    nb["cells"].append(create_code_cell(ex3_vis_code))

    # --- Exercise 4 (WITH FULL COMMENTARY) ---
    ex4_intro = """## Exercise 4: Parameter Estimation

**Problem:** Estimate the Drag Coefficient $\\bar{C}_D$ and the actual firing conditions $(\\theta_i, v_{0,i})$ for each of the $N=3$ experiments.
*   **Under-determined System:** We have 7 unknowns ($C_D$ + 3 pairs of $\\theta, v_0$) and 6 data points ($t, x$ for 3 experiments).
*   **Regularization:** We usually assume nominal values as Initial Guesses, and the optimizer finds the "closest" solution.

### TA Notes: The Cost Function
We typically minimize the sum of squared errors (Weighted Residuals):
$$ J = \\sum \\left( \\frac{x_{pred} - x_{meas}}{\\sigma_x} \\right)^2 + \\sum \\left( \\frac{t_{pred} - t_{meas}}{\\sigma_t} \\right)^2 $$"""
    nb["cells"].append(create_markdown_cell(ex4_intro))

    ex4_code = """# Nominal values provided in problem description
theta_nominal = [30, 45, 60]
v0_nominal = 160.0

def unpack_parameters(params):
    \"\"\"
    Helper to unpack the flat parameter array into meaningful variables.
    params = [Cd, theta1, v0_1, theta2, v0_2, theta3, v0_3]
    \"\"\"
    Cd = params[0]
    thetas = []
    v0s = []
    
    # Iterate to extract pairs for each experiment
    for i in range(3):
        base_idx = 1 + i*2
        thetas.append(params[base_idx])
        v0s.append(params[base_idx+1])
        
    return Cd, thetas, v0s

def cost_function(params, data_df):
    \"\"\"
    Calculates residuals for least_squares optimization.
    Returns array of residuals: [res_t1, res_x1, res_t2, res_x2, ...]
    
    Args:
        params: Flat array of optimization variables.
        data_df: DataFrame with experimental data.
    \"\"\"
    Cd, thetas, v0s = unpack_parameters(params)
    
    residuals = []
    
    # Loop over each experiment
    for i in range(len(data_df)):
        # 1. Get Experimental Data
        t_meas = data_df.at[i, "t_meas"]
        x_meas = data_df.at[i, "x_meas"]
        
        # 2. Run Simulation with current parameter estimates
        t_pred, x_pred, _, _ = simulate_experiment(Cd, thetas[i], v0s[i])
        
        # 3. Penalize if simulation failed (returned None)
        if t_pred is None:
            # Return a large penalty to steer optimizer away
            return np.ones(len(data_df) * 2) * 1e6
            
        # 4. Calculate Residuals (weighted)
        # Weighting is critical because Time (~10s) and Dist (~600m) have different scales.
        # We assume sigma_t approx 1s and sigma_x approx 10m for weighting.
        res_t = (t_pred - t_meas) / 1.0 
        res_x = (x_pred - x_meas) / 10.0
        
        residuals.append(res_t)
        residuals.append(res_x)
        
    return np.array(residuals)

# Initial Guesses
# [Cd_guess, theta1, v0_1, theta2, v0_2, theta3, v0_3]
x0 = [0.002] # Initial Cd guess
for ang in theta_nominal:
    x0.append(ang)         # Theta
    x0.append(v0_nominal)  # v0

print("Initial Guess:", x0)

# Optimization with BOUNDS
# Physics constraints: Cd > 0, v0 > 0, 0 < theta < 90
# Bounds format: (lower_array, upper_array)
# Lower: [0, 0, 0, 0, 0, 0, 0]
# Upper: [inf, 90, inf, 90, inf, 90, inf]

lower_bounds = [0.0] + [0.0, 0.0] * 3
upper_bounds = [np.inf] + [90.0, np.inf] * 3

# We switch to 'trf' (Trust Region Reflective) which supports bounds
res_opt = least_squares(cost_function, x0, args=(data,), bounds=(lower_bounds, upper_bounds), method='trf')

print("Optimization Success:", res_opt.success)
print("Estimated Parameters:", res_opt.x)
print("Cost (Sum of Squared Residuals):", np.sum(res_opt.fun**2))"""
    nb["cells"].append(create_code_cell(ex4_code))

    # --- NEW: Exercise 4 Visualization ---
    ex4_vis_cell = """# Visualization of Fit Results (Calculated vs Actual)
plt.figure(figsize=(12, 8))
plt.title("Final Model Fit: Trajectory Comparison")
plt.xlabel("Distance x (m)")
plt.ylabel("Altitude z (m)")

# Unpack the BEST FIT parameters
Cd_est, theta_est, v0_est = unpack_parameters(res_opt.x)
colors = ['blue', 'orange', 'green']

for i in range(3):
    # Simulate with best fit parameters
    tf, xf, vf, sol = simulate_experiment(Cd_est, theta_est[i], v0_est[i])
    
    if sol is not None:
        label_txt = f"Exp {i+1}: Est. Angle={theta_est[i]:.1f}, v0={v0_est[i]:.1f}"
        plt.plot(sol.y[0], sol.y[1], color=colors[i], label=label_txt)
        # Overlay experimental impact point (Height = 0)
        plt.scatter(data.at[i, 'x_meas'], 0, color=colors[i], marker='o', s=150, edgecolors='black', label=f'Data Exp {i+1}')

plt.axhline(0, color='black', linewidth=1.5)
plt.legend(loc='best', frameon=True, shadow=True)
plt.grid(True, linestyle=':', linewidth=1)
plt.show()"""
    nb["cells"].append(create_code_cell(ex4_vis_cell))

    ex4_review = """### TA Review: Interpretation
*   **Degrees of Freedom:** We have 7 unknowns and 6 data points. Mathematically this system has infinite solutions (under-determined).
*   **Is the result valid?** The solver finds *a* solution, but it might not be the *true* physical reality without more info (like measuring $v_0$ directly)."""
    nb["cells"].append(create_markdown_cell(ex4_review))

    # --- Exercise 5 (WITH FULL COMMENTARY) ---
    ex5_intro = """## Exercise 5: Uncertainty in Parameter Estimation

**Problem:** Calculate the covariance of the estimated parameters.

### TA Notes: Before You Start
*   **Covariance Matrix:** $\\mathrm{Cov} = (J^T J)^{-1} \\sigma^2$ (approx).
*   **Jacobian ($J$):** `least_squares` returns this in `res_opt.jac`.
*   **MSE:** We estimate the error variance $\\sigma^2$ from the residuals: $MSE = \\frac{\\sum r^2}{N - p}$."""
    nb["cells"].append(create_markdown_cell(ex5_intro))

    ex5_code = """# 1. Get Jacobian from optimization result
J = res_opt.jac

# 2. Calculate MSE (Mean Squared Error) of residuals
n_data = len(res_opt.fun)
n_params = len(res_opt.x)
dof = n_data - n_params

print(f"Data points: {n_data}, Parameters: {n_params}, DOF: {dof}")

if dof > 0:
    mse = np.sum(res_opt.fun**2) / dof
else:
    print("Warning: DOF <= 0! Cannot calculate error variance statistically (Under-determined system).")
    # Fallback: Assume a standard measurement error variance of 1.0 (since we weighted residuals)
    mse = 1.0 

# 3. Covariance Matrix
# Cov = MSE * inv(J.T @ J)
# Use pseudo-inverse (pinv) because J.T @ J is likely singular/ill-conditioned due to negative DOF.
Cov = mse * np.linalg.pinv(J.T @ J)

# 4. Standard Errors (Uncertainty)
# Diagonal elements are variances
sigma_params = np.sqrt(np.diag(Cov))

print("Parameter Uncertainties (1-sigma):")
print(sigma_params)"""
    nb["cells"].append(create_code_cell(ex5_code))

    # --- Exercise 6 (WITH FULL COMMENTARY) ---
    ex6_intro = """## Exercise 6: Targeting

**Problem:** Determine firing angle $\\theta$ and initial velocity $v_0$ to hit a target at $x=300$ m.

### TA Notes: Before You Start
*   **Inverse Problem:** Given $x_{target}$, find $\\theta$.
*   **Constraint:** Assume $v_0$ is fixed ($160$ m/s) and use the estimated $C_D$ from Ex 4."""
    nb["cells"].append(create_markdown_cell(ex6_intro))

    ex6_code = """target_x = 300.0
# Use the estimated Cd from Ex 4
Cd_est = res_opt.x[0]

def targeting_residuals(theta_guess_list):
    \"\"\"
    Residual function for fsolve.
    Find theta such that x_final(theta) - 300 = 0.
    \"\"\"
    theta_guess = theta_guess_list[0]
    
    # Simulate with estimated Cd and nominal v0
    _, xf, _, _ = simulate_experiment(Cd_est, theta_guess, v0_nominal)
    
    if xf is None:
        return 1000.0 # Penalty
        
    return xf - target_x

# Solve for Theta
# Initial guess is important. Try 45 degrees.
theta_solution_deg = fsolve(targeting_residuals, x0=[45.0])[0]

print(f"Required Angle to hit {target_x}m: {theta_solution_deg:.2f} degrees")"""
    nb["cells"].append(create_code_cell(ex6_code))

    # --- Exercise 7 (WITH FULL COMMENTARY) ---
    ex7_intro = """## Exercise 7: Prediction Uncertainty

**Problem:** Quantify uncertainty in the prediction (Time, Distance, Velocity) at the target using the covariance from Exercise 5.

### TA Notes: Before You Start
*   **Method:** Monte Carlo Sampling.
*   **Idea:** Generate random parameters consistent with the uncertainty from Ex 5, re-run Ex 6 simulation, see spread of impact points."""
    nb["cells"].append(create_markdown_cell(ex7_intro))

    ex7_code = """# Monte Carlo Prediction
n_samples = 100
# Mean parameters (from optimization)
mean_params = res_opt.x

# Sample parameters from multivariate normal distribution
# Covariance matrix calculated in Ex 5
samples = np.random.multivariate_normal(mean_params, Cov, n_samples)

results_x = []

print(f"Running {n_samples} Monte Carlo simulations...")

for i in range(n_samples):
    p = samples[i]
    # Unpack current parameter set
    # p = [Cd, theta1, v0_1, theta2, v0_2, theta3, v0_3]
    # We only care about uncertainty in Cd for the NEW shot.
    # What about uncertainty in aiming (theta, v0)?
    # For now, let's propagate the uncertainty in Cd we found, and assume perfect aim for the rest.
    
    cd_sample = p[0]
    
    # Run simulation with the SOLUTION angle from Ex 6, but perturbed Cd
    _, xf, _, _ = simulate_experiment(cd_sample, theta_solution_deg, v0_nominal)
    
    if xf is not None:
        results_x.append(xf)

results_x = np.array(results_x)
print(f"Target Distance: {target_x} m")
print(f"Prediction Mean: {np.mean(results_x):.2f} m")
print(f"Prediction Std Dev: {np.std(results_x):.2f} m")
print(f"95% Confidence Interval: [{np.percentile(results_x, 2.5):.2f}, {np.percentile(results_x, 97.5):.2f}]")"""
    nb["cells"].append(create_code_cell(ex7_code))

    ex7_review = """### TA Review
*   **Interpretation:** The standard deviation tells us how much the landing spot varies just because we aren't sure about $C_D$.
*   **Consistency:** The mean prediction should be close to 300m (since we targeted 300m)."""
    nb["cells"].append(create_markdown_cell(ex7_review))

    # --- Save ---
    output_path = (
        "/workspaces/agent-sandbox/recovery_workspace/TA_Guide_Homework_1.ipynb"
    )
    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(nb, f, indent=1)

    print("Notebook rebuilt: Full Pedagogy + New Visuals confirmed.")
