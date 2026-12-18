Supplementary Fig. 11a. Residual energy versus sweeps with a linear schedule

Experiment
  Quasi-two-dimensional spin glass on the Pegasus graph P33 with 25,088 spins, on the six FPGAs of DSIM-1.
  Every point is the mean over 10 instances and 10 runs per instance.
  The linear schedule uses the beta values 0, 1.5, 3.5, 5, 7, 8.5, 10.5, 12, 14 and 15.5.
  The data cover 75 values of eta from 1e-4 to 1000, together with eta = Inf (exact GPU) and eta = 0 (no communication).

Files
  plot_FigS11a.m   draws the figure
  FigS11a.csv      the plotted values

Columns of FigS11a.csv
  eta                  f_comm / f_p-bit
  sweeps               number of Monte Carlo sweeps
  rho_mean             residual energy per spin, (E - E_ref) / N
  ci_lower, ci_upper   95% confidence interval of the mean

Notes
  E is the energy of the final state and N = 25,088. E_ref is the best-known energy of each instance, the lowest of 10 GPU anneals of 1e7 sweeps.
  The exponent kappa_f of each curve is obtained from a least-squares fit of rho_mean = A * sweeps^(-kappa_f) on logarithmic axes.
  The fits use all sweep values, 1e2, 5e2, 1e3, 5e3, 1e4, 5e4, 1e5, 5e5 and 1e6. The curves at eta = 0.1 and eta = 240 were measured at 1e2, 1e3, 1e4, 1e5 and 1e6.

Usage
  In MATLAB, change to this folder and run plot_FigS11a.
