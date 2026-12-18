Fig. 3a and 3b. Residual energy versus sweeps and fitted exponent versus eta on DSIM-1

Experiment
  Three-dimensional spin glass with L = 37 (50,653 p-bits) on the six FPGAs of DSIM-1.
  Every point is the mean over 10 instances and 10 runs per instance.
  The data cover 71 values of eta = f_comm / f_p-bit, together with eta = 0 (no communication) and eta = Inf (unpartitioned GPU).
  kappa_f is the exponent of the power law rho = A * sweeps^(-kappa_f) fitted to each curve.

Files
  plot_Fig3ab.m                         draws Fig. 3a, Fig. 3b and the inset of Fig. 3b
  data/residual_energy_vs_eta_L37.mat   the plotted values
  Fig3a.csv, Fig3b.csv                  the plotted values as text

Columns of Fig3a.csv
  eta                  f_comm / f_p-bit
  sweeps               number of Monte Carlo sweeps
  rho_mean             residual energy per spin, (E - E_ground) / N
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Columns of Fig3b.csv
  eta       f_comm / f_p-bit
  kappa_f   fitted exponent

Usage
  In MATLAB, change to this folder and run plot_Fig3ab.
