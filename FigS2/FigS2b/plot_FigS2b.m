% =====================================================================
% plot_FigS2b.m  -  Supplementary Fig. S2b: mapping between S and eta
% Reads only FigS2b.csv (same folder).
% Each row pairs one S (CMFT) and one eta (DSIM-1) with the same kappa_f
% (within 5e-3); the pairs are recomputed from FigS2a.csv by plot_FigS2a.m.
% Run:  cd to this folder, then  >> plot_FigS2b
% =====================================================================
clear; close all;
T = readtable('FigS2b.csv');
[S, o] = sort(T.S); eta = T.eta(o);

blue_col = [52,128,185]/255;
figure('Color','w','Position',[180 180 950 650]); ax = gca; hold(ax,'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
plot(ax, S, eta, '-o', 'Color',blue_col, 'MarkerFaceColor',blue_col, 'MarkerEdgeColor',blue_col, ...
     'MarkerSize',9, 'LineWidth',1.5);
set(ax,'XScale','log','YScale','log','XDir','reverse','FontSize',18,'FontWeight','bold', ...
       'LineWidth',1.0,'FontName','Arial');
xlim(ax,[min(S)*0.85, max(S)*1.15]); ylim(ax,[min(eta)*0.85, max(eta)*1.15]);
grid(ax,'on'); box(ax,'on');
xlabel(ax,'Sweeps per iteration, S'); ylabel(ax,'\eta = f_{comm} / f_{p-bit}');
set(gcf, 'PaperUnits','inches', 'PaperSize',[950 650]/96, 'PaperPosition',[0 0 950 650]/96);   % page = figure
print(gcf, 'FigS2b.pdf', '-dpdf');
fprintf('Fig S2b: %d pairs, S from %.3g to %.3g, eta from %.3g to %.3g\n', numel(S), min(S), max(S), min(eta), max(eta));
