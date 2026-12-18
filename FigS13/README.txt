Supplementary Fig. 13. Residual energy versus sweeps for a 251,328-spin quasi-two-dimensional spin glass on DSIM-2

Experiment
  +/-1 spin glass on the Pegasus graph P103 with 251,328 spins, in 72 partitions on the 18 FPGAs of DSIM-2.
  Three p-bit clocks are compared: 0.47 MHz (conservative), 0.75 MHz and 1.25 MHz (overclocked).
  The GPU curve is the unpartitioned run of the same instances and schedule.
  Every point is the mean over 10 instances and 10 runs per instance.

Files
  plot_FigS13.m                                  draws the figure (cut_weights = 0)
  data/residual_energy_P103.mat                  the best energy of every run and the plotted values
  partitions/metis_partitions_P103_72parts.mat   partition of every p-bit
  FigS13.csv                                     the plotted values as text

Columns of FigS13.csv
  series               GPU, DSIM-2 0.47 MHz, DSIM-2 0.75 MHz or DSIM-2 1.25 MHz
  f_pbit_Hz            p-bit clock frequency in Hz, empty for the GPU rows
  sweeps               number of Monte Carlo sweeps
  rho_mean             residual energy per spin
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Notes
  The exponent kappa_f of each curve is obtained from a least-squares fit of rho_mean = A * sweeps^(-kappa_f) on logarithmic axes.

Usage
  In MATLAB, change to this folder and run plot_FigS13.
