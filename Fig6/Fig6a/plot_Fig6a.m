% =====================================================================
% plot_Fig6a.m  -  Main Fig. 6a: gap M_eq - <|M(t)|> vs sweeps
% P25 Pegasus ferromagnet (14,208 p-bits) on DSIM-1, beta = 0.09375,
% 3 up / 3 down start. Reads only Fig6a.csv (same folder).
% Rows with eta = Inf: exact GPU reference; eta = 0: disconnected system.
% The plotted gap is computed here as M_eq - M_abs_mean; the error bar is the
% 95% CI of the mean over 1,000 runs, transformed the same way.
% Run:  cd to this folder, then  >> plot_Fig6a
% =====================================================================
clear; close all;
T = readtable('Fig6a.csv');

M_eq = 0.7334;                     % equilibrium <|M|> of the exact GPU run
font_size = 20; legend_fs = 6; marker_size = 8; line_width = 1.2; thin_lw = 0.62; cap_size = 3;
FPGA_colors = [0.00 0.20 0.80; 0.50 0.00 0.60; 0.00 0.60 0.35; 0.70 0.20 0.20; ...
               0.25 0.25 0.25; 0.30 0.30 0.70; 0.20 0.60 0.80];
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
style_offset = 1;                  % style #1 (blue circle) is used by eta = 0
tint = @(c, a) (1-a)*[1 1 1] + a*c;

gap    = M_eq - T.M_abs_mean;
gap_lo = M_eq - T.ci_upper;        % lower end of the gap bar
gap_hi = M_eq - T.ci_lower;        % upper end of the gap bar

eta_fpga = unique(T.eta(isfinite(T.eta) & T.eta > 0));      % 71 values, sorted
eta_all  = [0; eta_fpga; Inf];                               % legend order
figure('Color', 'w', 'Position', [80 80 800 620]); ax = gca; hold(ax, 'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
H = gobjects(0); L = {};
for s = 1:numel(eta_all)
    ev = eta_all(s); w = T.eta == ev;
    x = T.sweeps(w); y = gap(w); lo = gap_lo(w); hi = gap_hi(w);
    if ev == 0
        c = [0 0.2 0.8]; mk = 'o'; ls = ':'; lab = '0 (no comm)';
    elseif isinf(ev)
        c = [0.85 0.325 0.098]; mk = 'd'; ls = '--'; lab = '\infty (GPU, exact)';
    else
        k = find(eta_fpga == ev);
        c = FPGA_colors(mod(k-1+style_offset, 7) + 1, :); mk = marker_pool{mod(k-1+style_offset, 11) + 1};
        ls = '-'; lab = sprintf('%.4g', ev);
    end
    plot(ax, x, y, ls, 'Color', tint(c, 0.45), 'LineWidth', thin_lw, 'HandleVisibility', 'off');
    errorbar(ax, x, y, y - lo, hi - y, 'LineStyle', 'none', 'Color', c, 'LineWidth', thin_lw, ...
             'CapSize', cap_size, 'HandleVisibility', 'off');
    H(end+1) = plot(ax, x, y, 'LineStyle', 'none', 'Marker', mk, 'MarkerSize', marker_size, ...
                    'LineWidth', line_width, 'Color', c, 'MarkerFaceColor', tint(c, 0.4)); %#ok<SAGROW>
    L{end+1} = lab; %#ok<SAGROW>
end
xl = [min(T.sweeps) / 10^0.4, max(T.sweeps) * 10^0.4];
plot(ax, xl, M_eq/2  * [1 1], '--', 'Color', [0.5 0.5 0.5], 'LineWidth', thin_lw, 'HandleVisibility', 'off');   % 50% level
plot(ax, xl, M_eq/10 * [1 1], '--', 'Color', [0.5 0.5 0.5], 'LineWidth', thin_lw, 'HandleVisibility', 'off');   % 90% level
text(ax, xl(1)*1.3, M_eq/2,  '50%', 'VerticalAlignment', 'top', 'FontWeight', 'bold', 'Color', [0.4 0.4 0.4]);
text(ax, xl(1)*1.3, M_eq/10, '90%', 'VerticalAlignment', 'top', 'FontWeight', 'bold', 'Color', [0.4 0.4 0.4]);
set(ax, 'XScale', 'log', 'FontSize', font_size, 'FontWeight', 'bold', 'FontName', 'Arial', 'LineWidth', thin_lw);
xlim(ax, xl); set(ax, 'XTick', 10.^(0:6)); grid(ax, 'on'); box(ax, 'on');
xlabel(ax, 'Number of sweeps'); ylabel(ax, 'M_{eq} - <|M(t)|>');
title(ax, 'Magnetization relaxation');
text(ax, 0.03, 0.95, '\beta = 0.09375', 'Units', 'normalized', 'FontSize', font_size - 4, 'FontWeight', 'bold');
lg = legend(ax, H, L, 'Location', 'southwest', 'FontSize', legend_fs, 'Box', 'off', 'NumColumns', 6);
title(lg, '\eta = f_{comm} / f_{p-bit}');
set(gcf, 'PaperUnits','inches', 'PaperSize',[800 620]/96, 'PaperPosition',[0 0 800 620]/96);   % page = figure
print(gcf, 'Fig6a.pdf', '-dpdf');
fprintf('Fig 6a: %d FPGA eta + GPU (eta = inf) + disconnected (eta = 0), %d points\n', numel(eta_fpga), height(T));
