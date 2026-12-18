Fig. 5a and 5b. Residual energy versus sweeps and versus annealing time on DSIM-2

Experiment
  Three-dimensional spin glass with L = 100 (1,000,000 p-bits).
  Every point is the mean over 10 instances and 10 runs per instance.
  The curves are the unpartitioned GPU (exact), DSIM-2 at 1 MHz (exact) and DSIM-2 at 3 MHz (overclocked).
  The annealing time is the number of sweeps divided by f_p-bit. The green dashed line is the projected ASIC with a 100 MHz p-bit clock.

Files
  plot_Fig5.m                     draws Fig. 5a and Fig. 5b
  data/residual_energy_L100.mat   the plotted values
  Fig5a.csv, Fig5b.csv            the plotted values as text

Columns of Fig5a.csv and Fig5b.csv
  series               name of the curve
  f_pbit_Hz            p-bit clock frequency in Hz
  sweeps               number of Monte Carlo sweeps
  time_s               annealing time in seconds
  rho_mean             residual energy per spin, (E - E_ground) / N
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Usage
  In MATLAB, change to this folder and run plot_Fig5.
