% =====================================================================
% plot_FigS12a.m  -  Supplementary Fig. S12a: residual energy per spin vs sweeps
% 25,088-spin quasi-2D spin glass (Pegasus P33) on the six FPGAs of DSIM-1,
% GEOMETRIC schedule (beta = 0, 0.5, 1, 1.5, 2, 3, 4.5, 6.5, 10, 15.5),
% each beta held for an equal share of the sweep budget.
% Reads only FigS12a.csv (same folder).
% Rows with eta = Inf: exact GPU reference; eta = 0: no-communication GPU reference.
% Each point: mean over 10 instances x 10 runs; error bar: 95% CI of the mean.
% Dashed lines: power law rho_E^f = A * sweeps^(-kappa_f), fitted here by least
% squares on log10(rho_mean) vs log10(sweeps) through all points of the series.
% The fitted kappa_f are printed in the command window; they equal the values
% in FigS12b.csv.
% Run:  cd to this folder, then  >> plot_FigS12a
% =====================================================================
clear; close all;
T = readtable('FigS12a.csv');

font_size = 20; legend_fs = 6; marker_size = 8; line_width = 1.2; thin_lw = 0.62; cap_size = 3;
FPGA_colors = [0.00 0.20 0.80; 0.50 0.00 0.60; 0.00 0.60 0.35; 0.70 0.20 0.20; ...
               0.25 0.25 0.25; 0.30 0.30 0.70; 0.20 0.60 0.80];
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
style_offset = 1;                  % style #1 (blue circle) is used by eta = 0
tint = @(c, a) (1-a)*[1 1 1] + a*c;

eta_fpga = unique(T.eta(isfinite(T.eta) & T.eta > 0));      % 75 values, sorted
eta_all  = [0; eta_fpga; Inf];
kap = nan(numel(eta_all), 1); npt = zeros(numel(eta_all), 1);
figure('Color', 'w', 'Position', [80 80 800 620]); ax = gca; hold(ax, 'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
H = gobjects(0); L = {};
for s = 1:numel(eta_all)
    ev = eta_all(s); w = T.eta == ev;
    x = T.sweeps(w); y = T.rho_mean(w); lo = T.ci_lower(w); hi = T.ci_upper(w);
    p = polyfit(log10(x), log10(y), 1);            % power-law fit, all points of the series
    kap(s) = -p(1); npt(s) = numel(x);
    if ev == 0
        c = [0 0.2 0.8]; mk = 'o'; lab = '0 (no comm)';
    elseif isinf(ev)
        c = [0.85 0.325 0.098]; mk = 'd'; lab = '\infty (GPU, exact)';
    else
        k = find(eta_fpga == ev);
        c = FPGA_colors(mod(k-1+style_offset, 7) + 1, :); mk = marker_pool{mod(k-1+style_offset, 11) + 1};
        if ev >= 10, lab = sprintf('%d', round(ev)); else, lab = sprintf('%.2g', ev); end
    end
    xf = logspace(log10(min(x)), log10(max(x)), 50);
    plot(ax, xf, 10^p(2) * xf.^p(1), '--', 'Color', tint(c, 0.4), 'LineWidth', 1.0, 'HandleVisibility', 'off');
    errorbar(ax, x, y, y - lo, hi - y, 'LineStyle', 'none', 'Color', c, 'LineWidth', thin_lw, ...
             'CapSize', cap_size, 'HandleVisibility', 'off');
    H(end+1) = plot(ax, x, y, 'LineStyle', 'none', 'Marker', mk, 'MarkerSize', marker_size, ...
                    'LineWidth', line_width, 'Color', c, 'MarkerFaceColor', tint(c, 0.4)); %#ok<SAGROW>
    L{end+1} = lab; %#ok<SAGROW>
end
set(ax, 'XScale', 'log', 'YScale', 'log', 'FontSize', font_size, 'FontWeight', 'bold', 'FontName', 'Arial', 'LineWidth', thin_lw);
xlim(ax, [10^1.6, 10^6.4]); ylim(ax, [1e-3 1]); set(ax, 'XTick', 10.^(2:6));
grid(ax, 'on'); box(ax, 'on');
xlabel(ax, 'Number of sweeps'); ylabel(ax, 'Residual energy, \rho_E^f');
lg = legend(ax, H, L, 'Location', 'southwest', 'FontSize', legend_fs, 'Box', 'off', 'NumColumns', 6);
title(lg, '\eta = f_{comm} / f_{p-bit}');

set(gcf, 'PaperUnits','inches', 'PaperSize',[800 620]/96, 'PaperPosition',[0 0 800 620]/96);   % page = figure
print(gcf, 'FigS12a.pdf', '-dpdf');
fprintf('kappa_f: eta = inf %.4f, eta = 0 %.4f, FPGA %.4f ... %.4f (%d eta)\n', ...
        kap(end), kap(1), min(kap(2:end-1)), max(kap(2:end-1)), numel(eta_fpga));
