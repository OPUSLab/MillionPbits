Supplementary Fig. 10. Subgraph energies with boundary links disconnected on DSIM-1

Experiment
  Three-dimensional spin glass with L = 37 (50,653 p-bits), in six partitions on the six FPGAs of DSIM-1.
  The boundary links are disconnected, so each partition anneals its own subgraph.
  Three p-bit clocks are compared: 0.10 MHz, 15 MHz and 50 MHz.
  Every point is the mean over 10 instances and 10 runs per instance.

Files
  plot_FigS10.m                  draws the figure
  data/subgraph_energy_L37.mat   the plotted values
  FigS10.csv                     the plotted values as text

Columns of FigS10.csv
  f_pbit_Hz            p-bit clock frequency in Hz
  partition            partition number, 1 to 6
  sweeps               number of Monte Carlo sweeps
  E_mean               subgraph energy, mean over the 10 instances of the mean of the 10 runs
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean (1,000 resamples of the 10 instance means)

Usage
  In MATLAB, change to this folder and run plot_FigS10.
