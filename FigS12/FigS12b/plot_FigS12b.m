% =====================================================================
% plot_FigS12b.m  -  Supplementary Fig. S12b: kappa_f vs eta, both schedules
% P33 spin glass on DSIM-1. Reads only FigS12b.csv (same folder).
% Column "schedule": linear (values of Fig. S11b) or geometric (fits of Fig. S12a).
% Rows with eta = Inf: exact GPU (dashed line, colour of its schedule);
% eta = 0: no communication (dotted line). Inset: the two beta schedules.
% Run:  cd to this folder, then  >> plot_FigS12b
% =====================================================================
clear; close all;
T = readtable('FigS12b.csv');

show_band = true; conservative_eta = 240; conservative_band = conservative_eta * [1/1.3, 1.3];
font_size = 20; marker_size = 8; line_width = 1.2; thin_lw = 0.62;
sched       = {'linear', 'geometric'};
cmp_colors  = [0.000 0.447 0.741; 0.850 0.325 0.098];   % linear: blue circles, geometric: orange squares
cmp_markers = {'o', 's'};
sched_beta  = {[0 1.5 3.5 5 7 8.5 10.5 12 14 15.5], [0 0.5 1 1.5 2 3 4.5 6.5 10 15.5]};
tint = @(c, a) (1-a)*[1 1 1] + a*c;

isF = isfinite(T.eta) & T.eta > 0;
eF = T.eta(isF); L0 = log10(min(eF)); L1 = log10(max(eF)); dL = L1 - L0;
xl = [10^(L0 - 0.1*dL), 10^(L1 + 0.1*dL)]; yl = [0.1 0.4];

figure('Color', 'w', 'Position', [80 80 900 660]); ax = gca; hold(ax, 'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
if show_band
    patch(ax, conservative_band([1 2 2 1]), yl([1 1 2 2]), [0.3010 0.7450 0.9330], 'FaceAlpha', 0.36, ...
          'EdgeColor', 'none', 'HandleVisibility', 'off');
end
h = gobjects(1, 2);
for d = [2 1]
    c = cmp_colors(d, :); w = strcmp(T.schedule, sched{d});
    e = T.eta(w & isF); k = T.kappa_f(w & isF); [e, o] = sort(e); k = k(o);
    kInf = T.kappa_f(w & isinf(T.eta)); k0 = T.kappa_f(w & T.eta == 0);
    h(d) = plot(ax, e, k, 'LineStyle', 'none', 'Marker', cmp_markers{d}, 'MarkerSize', marker_size, ...
                'LineWidth', line_width, 'Color', c, 'MarkerFaceColor', tint(c, 0.6));
    plot(ax, xl, kInf * [1 1], '--', 'Color', c, 'LineWidth', 1.2, 'HandleVisibility', 'off');
    plot(ax, xl, k0   * [1 1], ':',  'Color', c, 'LineWidth', 1.5, 'HandleVisibility', 'off');
    text(ax, sqrt(xl(1) * xl(2)) / 30, kInf + 0.01, '\eta = \infty (GPU, exact)', 'Color', c, ...
         'VerticalAlignment', 'bottom', 'FontWeight', 'bold', 'FontSize', font_size - 4);
    if d == 2, va = 'bottom'; dk = 0.006; else, va = 'top'; dk = -0.006; end
    text(ax, sqrt(xl(1) * xl(2)) / 30, k0 + dk, '\eta = 0 (no comm)', 'Color', c, ...
         'VerticalAlignment', va, 'FontWeight', 'bold', 'FontSize', font_size - 4);
    fprintf('%-9s: kappa_f(inf) = %.4f, kappa_f(0) = %.4f, %d FPGA eta\n', sched{d}, kInf, k0, numel(e));
end
if show_band
    text(ax, conservative_band(1) / 1.3, 0.165, {'conservative', 'ratio'}, 'HorizontalAlignment', 'right', ...
         'FontWeight', 'bold', 'FontSize', font_size - 6);
end
set(ax, 'XScale', 'log', 'FontSize', font_size, 'FontWeight', 'bold', 'FontName', 'Arial', 'LineWidth', thin_lw);
xlim(ax, xl); ylim(ax, yl); yticks(ax, 0.1:0.1:0.4);
xt = 10.^(ceil(log10(xl(1))):floor(log10(xl(2))));
set(ax, 'XTick', xt, 'XTickLabel', arrayfun(@(v) sprintf('%g', v), xt, 'UniformOutput', false)); xtickangle(ax, 0);
grid(ax, 'on'); box(ax, 'on');
xlabel(ax, '\eta = f_{comm} / f_{p-bit}'); ylabel(ax, 'slope, \kappa_f');
pos = get(ax, 'Position');
lg = legend(ax, h([2 1]), {'geometric', 'linear'}, 'Location', 'northwest', 'Box', 'off', 'FontSize', font_size - 3);
drawnow; lp = lg.Position; lg.Position = [lp(1), pos(2) + 0.82*pos(4) - lp(4), lp(3), lp(4)];   % below the GPU line
% inset: the two beta schedules (beta vs sweep budget t_a, 10 equal shares)
axi = axes('Position', [pos(1) + 0.47*pos(3), pos(2) + 0.50*pos(4), 0.29*pos(3), 0.27*pos(4)]); hold(axi, 'on');
hi = gobjects(1, 2);
for d = 1:2
    b = sched_beta{d}; nb = numel(b);
    hi(d) = stairs(axi, [0:nb-1, nb], [b, b(end)], 'Color', cmp_colors(d, :), 'LineWidth', 1.5);
end
set(axi, 'XTick', [0 10], 'XTickLabel', {'0', 't_a'}, 'YTick', [0 15.5], 'XLim', [0 10], 'YLim', [0 15.5], ...
    'FontSize', 12, 'FontWeight', 'bold', 'Box', 'on');
xlabel(axi, 'Number of sweeps'); ylabel(axi, '\beta', 'FontSize', 18);
legend(axi, hi([2 1]), {'geometric', 'linear'}, 'Location', 'northwest', 'Box', 'off', 'FontSize', 10);
set(gcf, 'PaperUnits','inches', 'PaperSize',[900 660]/96, 'PaperPosition',[0 0 900 660]/96);   % page = figure
print(gcf, 'FigS12b.pdf', '-dpdf');
