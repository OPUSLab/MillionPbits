% =====================================================================
% plot_FigS19b.m  -  Supplementary Fig. 19b: energy trace of the planted Ising instance on Zephyr Z50 (DSIM-2).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS19b
% =====================================================================
%% Energy vs Time Plot for P-bit Annealing
clc; clearvars; close all;

graphType = 'Z50'; % graph type (e.g., 'P41', 'Z50', etc.)
partitionTool = 'metis';

%% ============ USER PARAMETERS ============
font_size = 24;
%% =========================================

%% --- load the stored energy trace ---
s19_data_file = sprintf('./data/energy_trace_%s.mat', graphType);
load(s19_data_file, 'all_energies', 'given_solution_ground', 'num_pbits', 'parts_unique');

%% --- plot Energy vs Time ---
figure('Color','w','Position',[100,100,1000,650]);
col_dsim  = [0.00 0.20 0.80];
n_samples = numel(all_energies);
plot(all_energies,'-o','Color',col_dsim,'LineWidth',1.5,'MarkerSize',12, ...
    'MarkerFaceColor',0.6*[1 1 1]+0.4*col_dsim,'MarkerIndices',unique([1:40:n_samples, n_samples])); hold on;
xlabel('Samples','FontSize', font_size);
ylabel('Energy','FontSize', font_size);
grid on; box on;
set(gca,'FontSize', font_size,'FontWeight','bold','FontName','Arial','LineWidth',1.0,'XMinorTick','on','YMinorTick','on');
set(gca, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
xlim([0 n_samples]); xticks(1000:1000:n_samples); xtickangle(0); yticks(-4e4:1e4:0);

%% verifying given solution
fprintf('given solution ground = %f\n', given_solution_ground);

yline(given_solution_ground,'--','Color',[0.3 0.3 0.3],'LineWidth',1.5);

% legend
leg = {'DSIM-2 (exact)'};
leg{end+1} = 'Ground Energy';
legend(leg,'Location','northeast','box','off','FontSize',font_size);

% dynamic title
title(sprintf('%s (%s p-bits)', graphType, regexprep(sprintf('%d', num_pbits), '(\d)(?=(\d{3})+$)', '$1,')), ...
    'FontSize',font_size,'FontWeight','bold');
set(gcf, 'PaperUnits','inches', 'PaperSize',[1000 650]/96, 'PaperPosition',[0 0 1000 650]/96);   % page = figure
print(gcf, 'FigS19b.pdf', '-dpdf');

fprintf('Lowest energy reached = %.4f\n', min(all_energies));
fprintf('Ground energy      = %.4f\n', given_solution_ground);

fprintf('Simulation ended: %s\n', datetime('now'));