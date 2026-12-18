Supplementary Fig. 7. Residual energy versus sweeps for METIS and Potts partitions

Experiment
  Three-dimensional spin glass with L = 37 (50,653 p-bits) on the six FPGAs of DSIM-1, at f_p-bit = 15 MHz.
  The same instances are run with two partitions, METIS and topology-aware Potts.
  Every point is the mean over 10 instances and 10 runs per instance.

Files
  plot_FigS7.m                           draws the figure
  data/Potts_vs_METIS_L37_15.00MHz.mat   the plotted values
  FigS7.csv                              the plotted values as text

Columns of FigS7.csv
  partition            Potts or METIS
  sweeps               number of Monte Carlo sweeps
  rho_mean             residual energy per spin, (E - E_ground) / N
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Usage
  In MATLAB, change to this folder and run plot_FigS7.
