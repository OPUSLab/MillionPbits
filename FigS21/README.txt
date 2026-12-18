Supplementary Fig. 21. Satisfied clauses versus sweeps on a 3SAT instance with 250,011 p-bits

Experiment
  Invertible 3SAT instance with 55,558 clauses and 250,011 p-bits, on DSIM-2 at f_p-bit = 0.5 MHz.
  The GPU curve is the same instance and schedule on an NVIDIA RTX 6000 Ada.
  Every point is the mean over independent runs. Each run gives the number of satisfied clauses of its final state, after a majority vote over each chain of copies.

Files
  plot_FigS21.m                     draws the figure
  data/satisfied_clauses_3SAT.mat   the plotted values
  FigS21.csv                        the plotted values as text

Columns of FigS21.csv
  series               DSIM-2 or GPU
  sweeps               number of Monte Carlo sweeps
  satisfied_mean       mean number of satisfied clauses over the runs
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Notes
  The values were re-evaluated from the stored final states. Ties in the majority vote are broken at random, so individual values can differ from the published points by a few clauses.

Usage
  In MATLAB, change to this folder and run plot_FigS21.
