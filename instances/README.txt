Spin-glass instances of the main experiments

Contents
  EA_L37/instance_0000.mat ... instance_0009.mat                  the ten L = 37 instances (50,653 p-bits) of Figs 2, 3 and 4
  EA_L100/instance_0000.mat ... instance_0009.mat                 the ten L = 100 instances (1,000,000 p-bits) of Fig. 5
  ground_energies/ground_energy_L37.txt, ground_energy_L100.txt   putative ground-state energy of every instance
  generation_code/                                                the MATLAB scripts that generated the instances

Instance files
  Each file holds one sparse symmetric matrix J of size N x N with entries +1 and -1.
  The lattice is a cube with open boundaries along x and y and a periodic boundary along z.
  The energy of a state m, with entries +1 and -1, is E = -(1/2) m' J m.

Ground-state energies
  Each line gives the instance number and its putative ground-state energy.
  The residual energy per spin of a run is (E - E_ground) / N.

Generation code
  generate_coin_flips.m      draws the coin flips of instance 0
  generate_instances_txt.m   builds the lattice and writes one text file per instance
  convert_txt_to_mat.m       converts the text files into the instance_*.mat files
  The stored instance_*.mat files are the reference instances.
