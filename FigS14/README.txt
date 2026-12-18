Supplementary Fig. 14. Subgraph energies with boundary links disconnected on DSIM-2

Experiment
  The design is that of Supplementary Fig. 13 (Pegasus P103, 251,328 spins, 18 FPGAs of DSIM-2).
  The boundary links are disconnected. The subgraph energy of an FPGA is the energy of the couplings inside the four partitions it holds.
  Three p-bit clocks are compared: 0.47 MHz, 0.75 MHz and 1.25 MHz.
  Every point is the mean over 10 instances and 10 runs per instance.

Files
  plot_FigS14.m                                  draws the figure (cut_weights = 1)
  data/subgraph_energy_P103.mat                  the best energy of every run and the plotted values
  partitions/metis_partitions_P103_72parts.mat   partition of every p-bit
  FigS14.csv                                     the plotted values as text

Columns of FigS14.csv
  f_pbit_Hz            p-bit clock frequency in Hz
  fpga                 FPGA number, 1 to 18
  sweeps               number of Monte Carlo sweeps
  E_mean               subgraph energy
  ci_lower, ci_upper   95% bootstrap confidence interval of the mean

Usage
  In MATLAB, change to this folder and run plot_FigS14.
