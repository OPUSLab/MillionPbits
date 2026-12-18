Supplementary Fig. 4. Communication cost for every ordering of six clusters on the FPGA chain

Experiment
  Three-dimensional spin-glass lattice with L = 37 (50,653 p-bits), partitioned into six clusters.
  Panel a uses the METIS partition and panel b the topology-aware Potts partition.
  The six FPGAs form a chain. Its five links have 54, 30, 54, 26 and 54 data pins, from FPGA 1-2 to FPGA 5-6.
  An ordering places cluster k on FPGA order(k). There are 6!/2 = 360 orderings up to reversal.
  The cost of an ordering is the communication cost C_tot shown in the figure, which sums b_ab * d_ab / P_ab over the cluster pairs.
    b_ab   boundary p-bits of cluster a that have a neighbour in cluster b
    d_ab   number of links between the two FPGAs
    P_ab   number of pins of the narrowest link on the path

Files
  plot_FigS4a.m, plot_FigS4b.m                               draw the two panels
  calculate_weighted_cost.m                                  computes C_tot of one ordering
  data/communication_cost_metis.mat                          C_tot of the 360 orderings, METIS
  data/communication_cost_potts.mat                          C_tot of the 360 orderings, Potts
  lattice/lattice_L37.mat                                    adjacency matrix W of the lattice
  partitions/metis_partitions_L37_6parts_default_order.mat   cluster of every p-bit as returned by METIS
  partitions/potts_partitions_L37_6parts_cut5139.mat         cluster of every p-bit for Potts
  FigS4a.csv, FigS4b.csv                                     the plotted values as text

Columns of FigS4a.csv and FigS4b.csv
  permutation_index                             position of the ordering after sorting by cost
  communication_cost                            C_tot
  slot_of_partition_1 ... slot_of_partition_6   FPGA on which each cluster is placed

Notes
  The scripts read the stored costs. The costs can be recomputed from the lattice and the partition by removing the two files in the data folder and running the scripts again.
  The METIS partition in the folder FigS6 is the same partition with its clusters renumbered according to the optimal ordering found here, [5 1 2 3 4 6].

Usage
  In MATLAB, change to this folder and run plot_FigS4a and plot_FigS4b.
