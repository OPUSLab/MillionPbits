Fig. 6a. Magnetization relaxation of a Pegasus ferromagnet on DSIM-1

Experiment
  Pegasus P25 ferromagnet with 14,208 p-bits, J = +1 and no field, at beta = 0.09375 on six FPGAs.
  In the initial state three partitions are at +1 and three at -1, so that M = 0.
  Every point is the mean over 1,000 runs.
  The data cover 71 values of eta from 1e-4 to 200, together with eta = Inf (exact GPU) and eta = 0 (disconnected partitions).

Files
  plot_Fig6a.m   draws Fig. 6a
  Fig6a.csv      the plotted values

Columns of Fig6a.csv
  eta                    f_comm / f_p-bit
  f_comm_Hz, f_pbit_Hz   clock frequencies in Hz, empty for the GPU rows
  sweeps                 read-out time in sweeps
  M_abs_mean             mean of |M(t)| over the 1,000 runs
  ci_lower, ci_upper     95% confidence interval of the mean

Notes
  The figure shows the gap M_eq - M_abs_mean, with M_eq = 0.7334.

Usage
  In MATLAB, change to this folder and run plot_Fig6a.
