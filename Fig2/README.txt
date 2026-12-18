Fig. 2b and 2c. Final residual energy versus p-bit frequency and versus the ratio eta

Experiment
  Three-dimensional spin glass with L = 37 (50,653 p-bits) on the six FPGAs of DSIM-1.
  Each run has a fixed budget of 10^6 sweeps. Every point is the mean over 10 instances and 10 runs per instance.
  The panels cover 12 communication frequencies f_comm and 17 p-bit frequencies f_p-bit, with eta = f_comm / f_p-bit.
  The GPU line is the unpartitioned reference at 10^6 sweeps.

Files
  plot_Fig2.m                          draws Fig. 2b and Fig. 2c
  data/final_residual_energy_L37.mat   mean and confidence interval of every curve
  data/residual_energy_L37.mat         GPU reference
  Fig2b.csv, Fig2c.csv                 the plotted values as text

Columns of Fig2b.csv and Fig2c.csv
  f_comm_Hz, f_pbit_Hz   clock frequencies in Hz, empty for the GPU row
  eta                    f_comm / f_p-bit, Inf for the GPU row
  rho_mean               residual energy per spin, (E - E_ground) / N
  ci_lower, ci_upper     95% bootstrap confidence interval of the mean

Usage
  In MATLAB, change to this folder and run plot_Fig2.
