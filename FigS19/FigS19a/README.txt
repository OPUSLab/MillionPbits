Supplementary Fig. 19a. Energy trace of a planted Ising instance on Pegasus P41

Experiment
  Pegasus P41 instance with 39,040 p-bits on 2 FPGAs of DSIM-2, at f_p-bit = 2.5 MHz.
  The run is a simulated anneal, with the state read out at regular intervals.
  The trace is a single run. The dashed line marks the planted ground-state energy, -18443.2.

Files
  plot_FigS19a.m              draws the trace
  data/energy_trace_P41.mat   the plotted trace and the ground-state energy
  FigS19a.csv                 the plotted trace as text

Columns of FigS19a.csv
  sample   index of the read-out sample
  energy   energy of the sampled state, E = -(1/2) m' J m - h' m

Usage
  In MATLAB, change to this folder and run plot_FigS19a.
