% =====================================================================
% plot_FigS11b.m  -  Supplementary Fig. S11b: fitted exponent kappa_f vs eta
% P33 spin glass, linear schedule, DSIM-1. Reads only FigS11b.csv (same folder).
% kappa_f is the power-law exponent of Fig. S11a (fit through all sweep points
% of each series; recomputed from FigS11a.csv by plot_FigS11a.m).
% Rows with eta = Inf: exact GPU (red dashed line); eta = 0: no communication
% (grey dashed line).
% Run:  cd to this folder, then  >> plot_FigS11b
% =====================================================================
clear; close all;
T = readtable('FigS11b.csv');

show_band = true; conservative_eta = 240; conservative_band = conservative_eta * [1/1.3, 1.3];   % eta_threshold, Eq. (S.6)
font_size = 20; marker_size = 10; line_width = 1.2; thin_lw = 0.62;
FPGA_colors = [0.00 0.20 0.80; 0.50 0.00 0.60; 0.00 0.60 0.35; 0.70 0.20 0.20; ...
               0.25 0.25 0.25; 0.30 0.30 0.70; 0.20 0.60 0.80];
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
style_offset = 1;
tint = @(c, a) (1-a)*[1 1 1] + a*c;

isF = isfinite(T.eta) & T.eta > 0;
eta = T.eta(isF); kF = T.kappa_f(isF);
kInf = T.kappa_f(isinf(T.eta)); k0 = T.kappa_f(T.eta == 0);
[eta, o] = sort(eta); kF = kF(o);

figure('Color', 'w', 'Position', [80 80 900 660]); ax = gca; hold(ax, 'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
L0 = log10(min(eta)); L1 = log10(max(eta)); dL = L1 - L0;
xl = [10^(L0 - 0.1*dL), 10^(L1 + 0.1*dL)];
yv = [kF; k0; kInf]; dy = max(yv) - min(yv); yl = [min(yv) - 0.3*dy, max(yv) + 0.4*dy];
if show_band
    patch(ax, conservative_band([1 2 2 1]), yl([1 1 2 2]), [0.3010 0.7450 0.9330], 'FaceAlpha', 0.36, 'EdgeColor', 'none');
    text(ax, conservative_band(1) / 1.2, yl(1) + 0.09*diff(yl), {'conservative', 'ratio'}, 'HorizontalAlignment', 'right', ...
         'FontWeight', 'bold', 'FontSize', font_size - 5);
end
for k = 1:numel(eta)
    c = FPGA_colors(mod(k-1+style_offset, 7) + 1, :); mk = marker_pool{mod(k-1+style_offset, 11) + 1};
    plot(ax, eta(k), kF(k), 'LineStyle', 'none', 'Marker', mk, 'MarkerSize', marker_size, ...
         'LineWidth', line_width, 'Color', c, 'MarkerFaceColor', tint(c, 0.4));
end
plot(ax, xl, kInf * [1 1], '--', 'Color', [0.85 0.10 0.10], 'LineWidth', 1.2);
plot(ax, xl, k0   * [1 1], '--', 'Color', [0.45 0.45 0.45], 'LineWidth', 1.2);
text(ax, conservative_band(1) / 1.1, kInf + 0.02*diff(yl), '\eta = \infty (GPU, exact)', 'HorizontalAlignment', 'right', ...
     'VerticalAlignment', 'bottom', 'FontWeight', 'bold', 'FontSize', font_size - 3);
text(ax, xl(1) * 1.5, k0 + 0.02*diff(yl), '\eta = 0 (no comm)', 'VerticalAlignment', 'bottom', ...
     'FontWeight', 'bold', 'FontSize', font_size - 3);
set(ax, 'XScale', 'log', 'FontSize', font_size, 'FontWeight', 'bold', 'FontName', 'Arial', 'LineWidth', thin_lw);
xlim(ax, xl); ylim(ax, yl);
xt = 10.^(ceil(log10(xl(1))):floor(log10(xl(2))));
set(ax, 'XTick', xt, 'XTickLabel', arrayfun(@(v) sprintf('%g', v), xt, 'UniformOutput', false)); xtickangle(ax, 0);
yt = 0.12:0.02:0.20; set(ax, 'YTick', yt, 'YTickLabel', arrayfun(@(v) sprintf('%.2f', v), yt, 'UniformOutput', false));
grid(ax, 'on'); box(ax, 'on');
xlabel(ax, '\eta = f_{comm} / f_{p-bit}'); ylabel(ax, 'slope, \kappa_f');
set(gcf, 'PaperUnits','inches', 'PaperSize',[900 660]/96, 'PaperPosition',[0 0 900 660]/96);   % page = figure
print(gcf, 'FigS11b.pdf', '-dpdf');
fprintf('Fig S11b: kappa_f(inf) = %.4f, kappa_f(0) = %.4f, %d FPGA eta\n', kInf, k0, numel(eta));
