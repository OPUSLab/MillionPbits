Supplementary Fig. 12b. Fitted exponent kappa_f versus eta for the linear and geometric schedules

Experiment
  The linear values are those of Supplementary Fig. 11b, and the geometric values are the fitted exponents of Supplementary Fig. 12a.
  Every point is the mean over 10 instances and 10 runs per instance.
  For each schedule, the reference lines mark eta = Inf (exact GPU) and eta = 0 (no communication).

Files
  plot_FigS12b.m   draws the figure
  FigS12b.csv      the plotted values

Columns of FigS12b.csv
  schedule   linear or geometric
  eta        f_comm / f_p-bit
  kappa_f    fitted exponent

Usage
  In MATLAB, change to this folder and run plot_FigS12b.
