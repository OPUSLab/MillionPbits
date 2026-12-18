Supplementary Fig. 19b. Energy trace of a planted Ising instance on Zephyr Z50

Experiment
  Zephyr Z50 instance with 80,800 p-bits on 6 FPGAs of DSIM-2, at f_p-bit = 1.67 MHz.
  The run is a simulated anneal, with the state read out at regular intervals.
  The trace is a single run. The dashed line marks the planted ground-state energy, -38498.0.

Files
  plot_FigS19b.m              draws the trace
  data/energy_trace_Z50.mat   the plotted trace and the ground-state energy
  FigS19b.csv                 the plotted trace as text

Columns of FigS19b.csv
  sample   index of the read-out sample
  energy   energy of the sampled state, E = -(1/2) m' J m - h' m

Usage
  In MATLAB, change to this folder and run plot_FigS19b.
