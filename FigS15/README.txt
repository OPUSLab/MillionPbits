Supplementary Fig. 15a and 15b. Residual energy versus annealing time, each DSIM against the GPU

Experiment
  Panel a uses the runs of Fig. 4a (L = 37, DSIM-1) and panel b the runs of Fig. 5a (L = 100, DSIM-2).
  The hardware time is the number of sweeps divided by f_p-bit. The GPU time is the number of sweeps times 9.392 microseconds (L = 37) or 20 microseconds (L = 100).
  The dashed line marks the target residual energy of 0.005.

Files
  plot_FigS15a.m                  draws panel a
  plot_FigS15b.m                  draws panel b
  data/residual_energy_L37.mat    the plotted values of panel a
  data/residual_energy_L100.mat   the plotted values of panel b
  FigS15a.csv, FigS15b.csv        the plotted values as text

Columns of FigS15a.csv and FigS15b.csv
  series               name of the curve
  f_pbit_Hz            p-bit clock frequency in Hz
  sweeps               number of Monte Carlo sweeps
  time_s               annealing time in seconds
  rho_mean             residual energy per spin, (E - E_ground) / N
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Usage
  In MATLAB, change to this folder and run plot_FigS15a or plot_FigS15b.
