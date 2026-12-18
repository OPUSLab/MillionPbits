Fig. 3c. Residual energy versus sweeps from cluster mean-field theory (CMFT)

Experiment
  Three-dimensional spin glass with L = 37 (50,653 spins), simulated with CMFT on a GPU.
  Every point is the mean over 10 instances and 10 runs per instance.
  S is the number of sweeps per iteration, that is, the number of sweeps between two boundary exchanges.
  Two reference curves are included. S = 0 denotes the exact GPU run and S = Inf the run without communication.

Files
  plot_Fig3c.m   draws Fig. 3c
  Fig3c.csv      the plotted values

Columns of Fig3c.csv
  S                    sweeps per iteration, where 0.67 and 0.33 stand for 2/3 and 1/3
  sweeps               number of Monte Carlo sweeps
  rho_mean             residual energy per spin, (E - E_ref) / N
  ci_lower, ci_upper   95% confidence interval of the mean

Notes
  The exponent kappa_f of each curve is obtained from a least-squares fit of rho_mean = A * sweeps^(-kappa_f) on logarithmic axes.

Usage
  In MATLAB, change to this folder and run plot_Fig3c.
