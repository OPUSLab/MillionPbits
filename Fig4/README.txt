Fig. 4a and 4b. Residual energy versus sweeps and versus annealing time on DSIM-1

Experiment
  Three-dimensional spin glass with L = 37 (50,653 p-bits).
  Every point is the mean over 10 instances and 10 runs per instance.
  The curves are the unpartitioned GPU (exact), DSIM-1 at 0.10 MHz (conservative) and DSIM-1 at 50 MHz (overclocked).
  The annealing time is the number of sweeps divided by f_p-bit. The green dashed line is the projected ASIC with a 100 MHz p-bit clock.

Files
  plot_Fig4.m                    draws Fig. 4a and Fig. 4b
  data/residual_energy_L37.mat   the plotted values
  Fig4a.csv, Fig4b.csv           the plotted values as text

Columns of Fig4a.csv and Fig4b.csv
  series               name of the curve
  f_pbit_Hz            p-bit clock frequency in Hz
  sweeps               number of Monte Carlo sweeps
  time_s               annealing time in seconds
  rho_mean             residual energy per spin, (E - E_ground) / N
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Usage
  In MATLAB, change to this folder and run plot_Fig4.
