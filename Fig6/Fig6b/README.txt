Fig. 6b. Effective exponent kappa_eff versus eta

Experiment
  The system and the runs are those of Fig. 6a (1,000 runs per value of eta).
  The data cover 44 values of eta >= 0.012, together with eta = Inf (exact GPU), shown as the dashed line.

Files
  plot_Fig6b.m   draws Fig. 6b
  Fig6b.csv      the plotted values

Columns of Fig6b.csv
  eta         f_comm / f_p-bit
  t50, t90    sweeps at which the mean |M(t)| reaches 50% and 90% of M_eq, with M_eq = 0.7334
  kappa_eff   ln(5) / ln(t90 / t50)

Usage
  In MATLAB, change to this folder and run plot_Fig6b.
