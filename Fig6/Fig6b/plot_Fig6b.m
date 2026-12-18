% =====================================================================
% plot_Fig6b.m  -  Main Fig. 6b: average decay slope kappa_eff vs eta
% P25 Pegasus ferromagnet on DSIM-1, beta = 0.09375. Reads only Fig6b.csv.
% kappa_eff = ln 5 / ln(t90 / t50) is recomputed here from the t50 / t90 columns.
% The row with eta = Inf is the exact GPU value (dashed line).
% The vertical band marks the ratio of Eq. (2) for this partition, eta = 124.
% Run:  cd to this folder, then  >> plot_Fig6b
% =====================================================================
clear; close all;
T = readtable('Fig6b.csv');

font_size = 20; legend_fs = 6; marker_size = 10; line_width = 1.2; thin_lw = 0.62;
show_band = true; conservative_eta = 124; conservative_band = conservative_eta * [1/1.1, 1.1];   % ratio of Eq. (2) for this partition
FPGA_colors = [0.00 0.20 0.80; 0.50 0.00 0.60; 0.00 0.60 0.35; 0.70 0.20 0.20; ...
               0.25 0.25 0.25; 0.30 0.30 0.70; 0.20 0.60 0.80];
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
% colour / marker of each eta = its position among the 71 eta of Fig. 6a
% (the first 27 eta of Fig. 6a, 1e-4 ... 0.01, never reach the 90% level)
style_offset = 1; first_index = 28;
tint = @(c, a) (1-a)*[1 1 1] + a*c;

kap = log(5) ./ log(T.t90 ./ T.t50);
fprintf('max |kappa_eff (recomputed) - kappa_eff (csv)| = %.2e\n', max(abs(kap - T.kappa_eff)));
isF = isfinite(T.eta); kap_gpu = kap(~isF);
eta = T.eta(isF); kF = kap(isF);

figure('Color', 'w', 'Position', [80 80 800 620]); ax = gca; hold(ax, 'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
H = gobjects(0); L = {};
for i = 1:numel(eta)
    k = first_index + i - 1;
    c = FPGA_colors(mod(k-1+style_offset, 7) + 1, :); mk = marker_pool{mod(k-1+style_offset, 11) + 1};
    H(end+1) = plot(ax, eta(i), kF(i), 'LineStyle', 'none', 'Marker', mk, 'MarkerSize', marker_size, ...
                    'LineWidth', line_width, 'Color', c, 'MarkerFaceColor', tint(c, 0.4)); %#ok<SAGROW>
    L{end+1} = sprintf('%.4g', eta(i)); %#ok<SAGROW>
end
set(ax, 'XScale', 'log', 'FontSize', font_size, 'FontWeight', 'bold', 'FontName', 'Arial', 'LineWidth', thin_lw);
L0 = log10(min(eta)); L1 = log10(max(eta)); dL = max(L1 - L0, 1);
xl = [10^(L0 - 0.2*dL), 10^(L1 + 0.2*dL)]; xlim(ax, xl);
yv = [kF; kap_gpu]; dy = max(yv) - min(yv); yl = [min(yv) - 0.3*dy, max(yv) + 0.3*dy]; ylim(ax, yl);
if show_band
    patch(ax, conservative_band([1 2 2 1]), yl([1 1 2 2]), [0.3010 0.7450 0.9330], 'FaceAlpha', 0.36, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    text(ax, conservative_band(1) / 1.3, yl(1) + 0.12*diff(yl), {'conservative', 'ratio'}, 'HorizontalAlignment', 'right', ...
         'FontWeight', 'bold', 'FontSize', font_size - 6);
end
plot(ax, xl, kap_gpu * [1 1], '--', 'Color', [0.85 0.10 0.10], 'LineWidth', 1.2, 'HandleVisibility', 'off');
text(ax, xl(2) / 1.5, kap_gpu + 0.01*dy, '\eta = \infty (GPU, exact)', 'HorizontalAlignment', 'right', ...
     'VerticalAlignment', 'bottom', 'FontWeight', 'bold', 'FontSize', font_size - 6);
xt = 10.^(ceil(log10(xl(1))):floor(log10(xl(2))));
set(ax, 'XTick', xt, 'XTickLabel', arrayfun(@(v) sprintf('%g', v), xt, 'UniformOutput', false));
grid(ax, 'on'); box(ax, 'on');
xlabel(ax, '\eta = f_{comm} / f_{p-bit}'); ylabel(ax, 'slope, \kappa_{eff}');
title(ax, 'Average decay slope');
text(ax, 0.03, 0.95, '\kappa_{eff} = ln(5) / ln(t_{90} / t_{50})', 'Units', 'normalized', 'FontSize', font_size - 6, 'FontWeight', 'bold');
lg = legend(ax, H, L, 'Location', 'west', 'FontSize', legend_fs, 'Box', 'off', 'NumColumns', 4);
title(lg, '\eta = f_{comm} / f_{p-bit}');
set(gcf, 'PaperUnits','inches', 'PaperSize',[800 620]/96, 'PaperPosition',[0 0 800 620]/96);   % page = figure
print(gcf, 'Fig6b.pdf', '-dpdf');
fprintf('Fig 6b: %d eta; kappa_eff (GPU, exact) = %.4f\n', numel(eta), kap_gpu);
