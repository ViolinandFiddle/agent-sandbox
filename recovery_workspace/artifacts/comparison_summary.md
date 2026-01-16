# Notebook Comparison

TA Guide: 23 cells
Student HW: 36 cells

## Cell-by-Cell Comparison

| Index | TA Type | TA Preview | Student Type | Student Preview |
|-------|---------|------------|--------------|-----------------|
| 0 | markdown | # TA Guide: Homework 1 - Cannonball Trajectory with Drag<br><br>**Topic:** Computing and Data Analysis Rev... | markdown | # Homework 1: Computing and Data Analysis Review<br><br>--- BEGIN HIDDEN NOTE<br><br>© Alexander Dowling, Jeremi... |
| 1 | code | import numpy as np<br>import matplotlib.pyplot as plt<br>import pandas as pd<br>from scipy.integrate import s... | markdown | ## Learning Objectives<br><br>In this homework assignment, you will review and practice the following skil... |
| 2 | code | # DEMO: Visualize the physics<br>test_angles = [30, 45, 60]<br>test_v0 = 160<br>test_Cd = 0.002<br><br>plt.figure(f... | markdown | ## Deadlines<br><br>Because this is a long assignment and each exercise builds on the previous one, we are... |
| 3 | code | from IPython.display import HTML<br><br>display(<br>    HTML("""<br><style><br>    @media print {<br>        @page { m... | markdown | ## Introduction |
| 4 | markdown | ## Exercise 1: Derivation<br><br>**Problem:** Derive the system of differential equations derived in the i... | markdown | This homework problem is inspired, in part, by a [Wired blog post](https://www.wired.com/2011/12/can... |
| 5 | markdown | ## Exercise 2: Simulation Function<br><br>**Problem:** Write a function `simulate_experiment` that takes p... | markdown | ## Exercise 1 |
| 6 | code | # Global Constants<br>g = 9.81  # Gravity in m/s^2<br>m = 5.44  # Mass of the cannonball in kg (approx 12 ... | markdown | On paper, derive the above ordinary differential equation model from first principles, similar to Ph... |
| 7 | code | # DEMO: Visualize the physics<br># We will simulate 3 different angles to verify the code works.<br>test_a... | markdown | ## Exercise 2 |
| 8 | markdown | ### Pedagogical Notes: Exercise 2<br><br>**1. The Why:**<br>We use `solve_ivp` instead of writing our own Eul... | markdown | Write a Python function to numerical simulate a cannon ball experiment. The inputs to your function ... |
| 9 | markdown | ## Exercise 3: Verification with Experimental Data<br><br>**Problem:** Compare your simulation against the... | code | import numpy as np<br>import matplotlib.pyplot as plt<br>import scipy.integrate as integrate<br><br>%matplotlib ... |
| 10 | code | # Experimental Data<br>data = pd.DataFrame(<br>    {<br>        "t_meas": [12.0, 6.9, 15.3],<br>        "x_meas"... | markdown | ## Exercise 3<br><br>Test your function by simulating the provided data for the cannonball experiments. Fo... |
| 11 | markdown | ### Pedagogical Notes: Exercise 3\n<br>\n<br>**1. The Why:**\n<br>Visual verification is a mandatory sanity c... | code | import pandas as pd<br><br>data = {}<br>data["time"] = [12.0, 6.9, 15.3]<br>data["distance"] = [726.0, 529.0, 61... |
| 12 | markdown | ## Exercise 4: Parameter Estimation<br><br>**Problem:** Estimate $C_D$ and the actual $(\theta_i, v_{0,i})... | code | # Confirm your plots show both the simulation results (lines)<br># and experimental data (symbols)<br>for ... |
| 13 | code | def cost_function(params, experimental_data):<br>    """Calculates weighted residuals for the cannonbal... | markdown | ## Exercise 4 |
| 14 | markdown | ### Pedagogical Notes: Exercise 4\n<br>\n<br>**1. The Why:**\n<br>We use `weighted residuals` because velocit... | markdown | Perform nonlinear regression to estimate $\bar{C}_D$, $\theta_1$, ..., $\theta_n$, $v_{0,1}$, ..., $... |
| 15 | markdown | ## Exercise 5: Uncertainty in Parameter Estimation<br><br>**Problem:** Calculate the covariance of the est... | code | from scipy.optimize import least_squares<br><br><br>def unpack(param):<br>    """Unpacks the vector "param"<br><br>   ... |
| 16 | code | jac = res_opt.jac<br>cov_params = np.linalg.pinv(jac.T @ jac)<br><br># Extract Uncertainties<br>sigma_params = n... | code | # Perform nonlinear regression<br><br>### BEGIN SOLUTION<br><br># Specify bounds for the parameters<br>lower_bound ... |
| 17 | markdown | ### Pedagogical Notes: Exercise 5\n<br>\n<br>**Concept Check:**\n<br>The covariance matrix tells us how the p... | markdown | ## Exercise 5 |
| 18 | markdown | ## Exercise 6: Targeting<br><br>**Problem:** Determine firing angle $\theta$ and initial velocity $v_0$ to... | markdown | Quantify the uncertainty in your parameter estimates. *Hint:* Calculate the covariance matrix and co... |
| 19 | code | target_x = 300.0<br>target_v = 80.0<br><br><br>def targeting_func(guess):<br>    theta, v0 = guess<br>    tf, xf, vf, ... | code | ### BEGIN SOLUTION<br><br>""" Let's start with Monte Carlo error propagation as we already assumed an erro... |
| 20 | markdown | ## Exercise 7: Prediction Uncertainty<br><br>**Problem:** Quantify uncertainty in the prediction (Time, Di... | code | ### BEGIN SOLUTION<br><br># Add names to the columns (makes the dataframe easier to read)<br>cnames = ["Cd", ... |
| 21 | code | # 1. Input Covariance<br>cov_in = np.zeros((3, 3))<br>cov_in[0, 0] = Cd_est_var<br>cov_in[1, 1] = 1.0**2<br>cov_... | code | ### BEGIN SOLUTION<br># Calculate and print the correlation matrix<br>print("Correlation matrix:")<br>mc.corr... |
| 22 | markdown | ### Pedagogical Notes: Exercise 7\n<br>\n<br>**Parameter vs. Prediction Uncertainty:**\n<br>*   **Ex 5 (Param... | code | ### BEGIN SOLUTION<br><br>""" Error propagation with linearize model<br>"""<br><br># Extract the Jacobian of the re... |
| 23 | N/A | N/A | code | ### BEGIN SOLUTION<br><br># Calculate the correlation matrix by normalizing the covariance matrix<br>cor = co... |
| 24 | N/A | N/A | markdown | Interpret your uncertianty estimate in a few sentences.<br><br>--- BEGIN SOLUTION<br><br>Based on the simulation... |
| 25 | N/A | N/A | markdown | In a few sentences, describe and justify your choice of uncertainty quantification method. In other ... |
| 26 | N/A | N/A | markdown | ## Exercise 6 |
| 27 | N/A | N/A | markdown | Determine the firing angle $\theta_j$ and intial velocity $v_{0,j}$ to hit a target at 300 m with an... |
| 28 | N/A | N/A | code | from scipy.optimize import fsolve<br><br><br>def firing_residuals(guess):<br>    """Residuals for the firing exp... |
| 29 | N/A | N/A | markdown | ## Exercise 7 |
| 30 | N/A | N/A | markdown | Quantify and interpret the uncertainty in your prediction (distance, time, velocity) from the previo... |
| 31 | N/A | N/A | code | ### BEGIN SOLUTION<br># Assemble the covariance matrix for the inputs (Cd, theta, v0)<br>cov_input = np.ze... |
| 32 | N/A | N/A | markdown | Please interpret the uncertainty in your predictions. How do these results compare to the measuremen... |
| 33 | N/A | N/A | markdown | ## Submission Instructions<br><br>Please submit your answer to Exercise 1, neatly written on paper, to Gra... |
| 34 | N/A | N/A | markdown | ## Declarations<br><br>**Collaboration**: If you worked with any classmates, please give their names here.... |
| 35 | N/A | N/A | markdown |  |
