Supplementary Fig. 12a. Residual energy versus sweeps with a geometric schedule

Experiment
  Quasi-two-dimensional spin glass on the Pegasus graph P33 with 25,088 spins, on the six FPGAs of DSIM-1.
  Every point is the mean over 10 instances and 10 runs per instance.
  The geometric schedule uses the beta values 0, 0.5, 1, 1.5, 2, 3, 4.5, 6.5, 10 and 15.5.
  The data cover 75 values of eta from 1e-4 to 1000, together with eta = Inf (exact GPU) and eta = 0 (no communication).

Files
  plot_FigS12a.m   draws the figure
  FigS12a.csv      the plotted values

Columns of FigS12a.csv
  eta                  f_comm / f_p-bit
  sweeps               number of Monte Carlo sweeps
  rho_mean             residual energy per spin, (E - E_ref) / N
  ci_lower, ci_upper   95% confidence interval of the mean

Notes
  E is the energy of the final state and N = 25,088. E_ref is the best-known energy of each instance, the lowest of 10 GPU anneals of 1e7 sweeps.
  The exponent kappa_f of each curve is obtained from a least-squares fit of rho_mean = A * sweeps^(-kappa_f) on logarithmic axes.
  The fits use all nine sweep values, from 1e2 to 1e6.

Usage
  In MATLAB, change to this folder and run plot_FigS12a.
