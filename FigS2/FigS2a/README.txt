Supplementary Fig. 2a. Alignment of the CMFT and DSIM-1 exponents

Experiment
  CMFT: L = 37, 10 instances and 10 runs per instance, as in Fig. 3c and Fig. 3d.
  DSIM-1: kappa_f versus eta from the hardware runs.
  S is mapped onto eta by a single shift on the logarithmic axis. Points of the two curves with equal kappa_f (within 0.005) are paired,
  and the shift is the mean of log10(eta) - log10(S) over the pairs. This gives -3.673, or alpha = 2.12e-4, and the CMFT points are drawn at S * alpha.

Files
  plot_FigS2a.m   draws Supplementary Fig. 2a and computes the pairs and the shift
  FigS2a.csv      the plotted values

Columns of FigS2a.csv
  series    CMFT or DSIM-1
  S         sweeps per iteration (CMFT rows)
  eta       f_comm / f_p-bit (DSIM-1 rows)
  kappa_f   fitted exponent

Usage
  In MATLAB, change to this folder and run plot_FigS2a.
