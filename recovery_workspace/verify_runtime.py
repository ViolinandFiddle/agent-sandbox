import matplotlib
matplotlib.use('Agg')
import numpy as np
import matplotlib.pyplot as plt
import pandas as pd
from scipy.integrate import solve_ivp
from scipy.optimize import least_squares
from scipy.optimize import fsolve

# Global Constants
g = 9.81  # Gravity in m/s^2
m = 5.44  # Mass of the cannonball in kg (approx 12 lbs)


def ode_rhs(t, y, Cd):
    """
    Computes the derivatives [dxdt, dzdt, dvxdt, dvzdt] for the ODE solver.
    
    Args:
        t (float): Current time in seconds. (Required by solve_ivp interface)
        y (list): Current state vector [x, z, vx, vz].
        Cd (float): Drag coefficient parameter.
        
    Returns:
        list: Derivatives [v_x, v_z, a_x, a_z].
    """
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
    """
    Event function for solve_ivp. Returns 0 when the cannonball hits the ground (z=0).
    Solve_ivp looks for root(hit_ground(t, y)) = 0.
    """
    # y[1] is the altitude z. We want to stop when z = 0.
    return y[1]

# Stop the integration when hit_ground returns 0
hit_ground.terminal = True
# Only trigger when crossing from positive to negative (falling)
hit_ground.direction = -1


def simulate_experiment(Cd, theta_deg, v0, tmax=100):
    """
    Simulates the flight of a cannonball.
    
    Args:
        Cd (float): Drag coefficient.
        theta_deg (float): Launch angle in degrees.
        v0 (float): Initial velocity in m/s.
        tmax (float): Maximum allowed simulation time (failsafe).
        
    Returns:
        tuple: (final_time, final_x_distance, final_speed, full_solution_object)
               Returns (None, None, None, sol) if it never hits fluid.
    """
    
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
    
    return tf, xf, vf, sol


# DEMO: Visualize the physics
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
plt.show()


# Experimental Data (Provided in problem statement)
# t_meas: Total flight time (s)
# x_meas: Total measured distance (m)

data = pd.DataFrame({
    "t_meas": [12.0, 6.9, 15.3],     # Measured flight time
    "x_meas": [726.0, 529.0, 618.0], # Measured distance
})

print("Experimental Data Loaded:")
print(data)


# Nominal values provided in problem description
theta_nominal = [30, 45, 60]
v0_nominal = 160.0

def unpack_parameters(params):
    """
    Helper to unpack the flat parameter array into meaningful variables.
    params = [Cd, theta1, v0_1, theta2, v0_2, theta3, v0_3]
    """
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
    """
    Calculates residuals for least_squares optimization.
    Returns array of residuals: [res_t1, res_x1, res_t2, res_x2, ...]
    
    Args:
        params: Flat array of optimization variables.
        data_df: DataFrame with experimental data.
    """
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

# Optimization
# method='lm' (Levenberg-Marquardt) is good for unconstrained least squares.
res_opt = least_squares(cost_function, x0, args=(data,), method='lm')

print("Optimization Success:", res_opt.success)
print("Estimated Parameters:", res_opt.x)
print("Cost (Sum of Squared Residuals):", np.sum(res_opt.fun**2))


# 1. Get Jacobian from optimization result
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
print(sigma_params)


target_x = 300.0
# Use the estimated Cd from Ex 4
Cd_est = res_opt.x[0]

def targeting_residuals(theta_guess_list):
    """
    Residual function for fsolve.
    Find theta such that x_final(theta) - 300 = 0.
    """
    theta_guess = theta_guess_list[0]
    
    # Simulate with estimated Cd and nominal v0
    _, xf, _, _ = simulate_experiment(Cd_est, theta_guess, v0_nominal)
    
    if xf is None:
        return 1000.0 # Penalty
        
    return xf - target_x

# Solve for Theta
# Initial guess is important. Try 45 degrees.
theta_solution_deg = fsolve(targeting_residuals, x0=[45.0])[0]

print(f"Required Angle to hit {target_x}m: {theta_solution_deg:.2f} degrees")


# Monte Carlo Prediction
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
print(f"95% Confidence Interval: [{np.percentile(results_x, 2.5):.2f}, {np.percentile(results_x, 97.5):.2f}]")


