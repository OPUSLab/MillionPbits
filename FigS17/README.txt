Supplementary Fig. 17b. Distribution of the best cut on the G81 Max-Cut instance

Experiment
  Gset instance G81, a toroidal grid with 20,000 nodes whose certified optimal cut is 14,060.
  APT+ICM is run with 40 replicas (10 temperatures and 4 replicas each) in 100 independent trials.
  The Cosm percentages are those reported in the reference cited in the paper.

Files
  plot_FigS17b.m       draws the figure
  FigS17b.csv          the plotted values
  FigS17b_trials.csv   best cut of every APT+ICM trial

Columns of FigS17b.csv
  series              Cosm or APT+ICM
  cut_value           best cut found in a trial
  percent_of_trials   share of the trials that ended at this cut value, in percent

Columns of FigS17b_trials.csv
  trial      trial number, 1 to 100
  best_cut   best cut found in that trial

Usage
  In MATLAB, change to this folder and run plot_FigS17b.
