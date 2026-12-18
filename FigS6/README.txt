Supplementary Fig. 6. Distance distribution of cut edges for six clusters on a chain

Experiment
  Three-dimensional spin-glass lattice with L = 37 (50,653 p-bits), partitioned into six clusters.
  Two partitions are compared, METIS and topology-aware Potts.
  The distance of a cut edge is |a - b| for the two clusters a and b that it connects, with the clusters placed in order on the chain.

Files
  plot_FigS6.m              draws the figure from the lattice and the two partitions
  lattice/lattice_L37.mat   adjacency matrix W of the lattice
  partitions/*.mat          cluster (1 to 6) of every p-bit, for METIS and for Potts
  FigS6.csv                 the plotted values as text

Columns of FigS6.csv
  partition        METIS or Potts
  distance         1 to 5
  cut_edges        number of cut edges at that distance
  percent_of_cut   share of all cut edges, in percent

Usage
  In MATLAB, change to this folder and run plot_FigS6.
