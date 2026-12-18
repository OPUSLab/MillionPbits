Fig. 3d. CMFT exponent kappa_f versus sweeps per iteration S

Experiment
  The runs are those of Fig. 3c (L = 37, 10 instances and 10 runs per instance).
  kappa_f is the fitted exponent of each curve of Fig. 3c.
  The dashed lines mark the exact GPU value (S = 0) and the value without communication (S = Inf).
  The inset shows the points with S <= 10 and marks the conservative value S = 1/3.

Files
  plot_Fig3d.m   draws Fig. 3d and its inset
  Fig3d.csv      the plotted values

Columns of Fig3d.csv
  S         sweeps per iteration, where 0.67 and 0.33 stand for 2/3 and 1/3
  kappa_f   fitted exponent

Usage
  In MATLAB, change to this folder and run plot_Fig3d.
