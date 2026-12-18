# MillionPbits

Companion code and data for A programmable probabilistic computer with one million p-bits.

This repository contains the data behind the figures of the paper, the MATLAB scripts that reproduce each figure from those data, and the spin-glass instances used in the main experiments.

> N. A. Aadit, X. Zhang, S. Chowdhury, K. Callahan-Coray, K. Lee, S. Bunaiyan, S. Seshan, C. Thomas, J. Twigg, A. Seawright, F. Brewer, T. Srimani and K. Y. Çamsarı, "A programmable probabilistic computer with one million p-bits", *Nature*. Preprint: [arXiv:2606.25313](https://doi.org/10.48550/arXiv.2606.25313)

## Contents

Each figure has its own folder, which contains the following.

| Item | Description |
|---|---|
| Plotting script | A MATLAB script that reproduces the figure from the data in its folder |
| Data | The plotted values with their confidence intervals, as `.csv` text files and, for several figures, as the `.mat` file read by the script, kept in a `data` subfolder |
| `README.txt` | The experimental setup and a description of every data column |

The power-law fits shown in the figures are computed by the scripts from the plotted values.

The `instances` folder contains the spin-glass instances of the main experiments, their putative ground-state energies and the code that generated them.

## Requirements

MATLAB R2019b or later with the Statistics and Machine Learning Toolbox, which provides the bootstrap confidence intervals.

## Usage

To reproduce a single figure, change to its folder and run its script.

```matlab
cd Fig4
plot_Fig4
```

To reproduce all figures, run the following from the top-level folder.

```matlab
plot_all
```

`plot_all` saves every panel as a PDF in a folder named `figures`, for example `figures/Fig4a.pdf` and `figures/Fig4b.pdf`. A script that is run on its own saves its panels in its own folder. Panel letters, schematic insets and arrows in the published figures were added during figure layout.

## Figures

| Figure | Folder | Script | Content |
|---|---|---|---|
| Fig. 2b, 2c | `Fig2` | `plot_Fig2.m` | Final residual energy versus p-bit frequency and versus η = f_comm / f_p-bit, DSIM-1, L = 37 |
| Fig. 3a, 3b | `Fig3/Fig3ab` | `plot_Fig3ab.m` | DSIM-1 residual energy versus sweeps for 71 values of η, and fitted exponent κ_f versus η with its inset |
| Fig. 3c | `Fig3/Fig3c` | `plot_Fig3c.m` | Cluster mean-field theory (CMFT) residual energy versus sweeps |
| Fig. 3d | `Fig3/Fig3d` | `plot_Fig3d.m` | CMFT exponent κ_f versus sweeps per iteration S, main panel and inset |
| Fig. 4a, 4b | `Fig4` | `plot_Fig4.m` | Residual energy versus sweeps and versus annealing time at 50,653 p-bits, with the projected ASIC |
| Fig. 5a, 5b | `Fig5` | `plot_Fig5.m` | Residual energy versus sweeps and versus annealing time at one million p-bits on DSIM-2, with the projected ASIC |
| Fig. 6a | `Fig6/Fig6a` | `plot_Fig6a.m` | Magnetization relaxation of a Pegasus ferromagnet on DSIM-1 |
| Fig. 6b | `Fig6/Fig6b` | `plot_Fig6b.m` | Effective exponent κ_eff versus η |
| Supplementary Fig. 2 | `FigS2` | `plot_FigS2a.m`, `plot_FigS2b.m` | Alignment of the CMFT and DSIM-1 exponents and the mapping between S and η |
| Supplementary Fig. 4 | `FigS4` | `plot_FigS4a.m`, `plot_FigS4b.m` | Communication cost C_tot for all 360 orderings of the six clusters on the FPGA chain, METIS and Potts |
| Supplementary Fig. 6 | `FigS6` | `plot_FigS6.m` | Distance distribution of cut edges for METIS and Potts partitions |
| Supplementary Fig. 7 | `FigS7` | `plot_FigS7.m` | Residual energy versus sweeps for METIS and Potts partitions, DSIM-1 |
| Supplementary Fig. 10 | `FigS10` | `plot_FigS10.m` | Subgraph energies of the six partitions with boundary links disconnected, DSIM-1 |
| Supplementary Fig. 11 | `FigS11` | `plot_FigS11a.m`, `plot_FigS11b.m` | Quasi-two-dimensional Pegasus spin glass on DSIM-1, linear schedule |
| Supplementary Fig. 12 | `FigS12` | `plot_FigS12a.m`, `plot_FigS12b.m` | Quasi-two-dimensional Pegasus spin glass on DSIM-1, geometric schedule |
| Supplementary Fig. 13 | `FigS13` | `plot_FigS13.m` | Residual energy versus sweeps for the 251,328-spin Pegasus spin glass on DSIM-2 |
| Supplementary Fig. 14 | `FigS14` | `plot_FigS14.m` | Subgraph energies of the 18 FPGAs with boundary links disconnected, DSIM-2 |
| Supplementary Fig. 15 | `FigS15` | `plot_FigS15a.m`, `plot_FigS15b.m` | Residual energy versus annealing time, each DSIM against the GPU |
| Supplementary Fig. 17b | `FigS17` | `plot_FigS17b.m` | Distribution of the best cut on the G81 Max-Cut instance |
| Supplementary Fig. 19 | `FigS19` | `plot_FigS19a.m`, `plot_FigS19b.m` | Energy traces of planted Ising instances on Pegasus P41 and Zephyr Z50, DSIM-2 |
| Supplementary Fig. 21 | `FigS21` | `plot_FigS21.m` | Satisfied clauses versus sweeps on a 3SAT instance with 250,011 p-bits, DSIM-2 and GPU |

Fig. 1 and Fig. 2a are schematics and photographs and have no associated data.

## Instances

| Folder | Content |
|---|---|
| `instances/EA_L37` | The ten L = 37 instances (50,653 p-bits) of Figs 2, 3 and 4 |
| `instances/EA_L100` | The ten L = 100 instances (one million p-bits) of Fig. 5 |
| `instances/ground_energies` | Putative ground-state energy of every instance |
| `instances/generation_code` | The MATLAB scripts that generated the instances |

The file format is described in `instances/README.txt`.

## Definitions

- **Residual energy per spin:** ρ_E^f = (E^f − E_ground) / N, where E^f is the final energy of a run, E_ground is the putative ground-state energy of the instance and N is the number of p-bits.
- **Sweep:** one update of every p-bit.
- **Frequency ratio:** η = f_comm / f_p-bit, the communication frequency divided by the p-bit update frequency. η = 0 denotes no communication between partitions, and η = Inf denotes the unpartitioned GPU reference.
- **Error bars:** 95% bootstrap confidence intervals, given in the columns `ci_lower` and `ci_upper`.
- **Fits:** power laws fitted by least squares on logarithmic axes to all points of a series.

## License

The data are released under CC BY 4.0 and the code under the MIT License. See `LICENSE`.

## Contact

Questions about the data and code: Navid Anjum Aadit, navidanj@stanford.edu

Corresponding author: Kerem Y. Çamsarı, camsari@ucsb.edu
