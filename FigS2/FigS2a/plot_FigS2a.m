% =====================================================================
% plot_FigS2a.m  -  Supplementary Fig. S2a: kappa_f vs S (CMFT, blue, bottom axis) and
% kappa_f vs eta (DSIM-1, red, top axis), aligned by a log-space least-squares shift.
% Reads only FigS2a.csv (same folder).
% The pairing and the shift are computed here:
%   pairing: DSIM-1 points in order of increasing kappa_f; each takes the not-yet-used
%            CMFT point with the closest kappa_f, if |difference| <= 5e-3
%   shift:   log10_shift = mean over the pairs of log10(eta) - log10(S); alpha = 10^log10_shift
% CMFT points are drawn at S*alpha on the bottom axis (tick labels give S); the
% bottom and top axes are independent log axes over the same box.
% The pairs are the points of Fig. S2b; the shift is printed in the command window.
% Run:  cd to this folder, then  >> plot_FigS2a
% =====================================================================
clear; close all;
T = readtable('FigS2a.csv', 'TextType', 'string');
C = T(T.series == "CMFT", :);  H = T(T.series == "DSIM-1", :);

tol_kappa = 5e-3;
[pS, pEta] = pair_by_kappa(H.eta, H.kappa_f, C.S, C.kappa_f, tol_kappa);
log10_shift = mean(log10(pEta) - log10(pS));
alpha = 10^log10_shift;
mse = mean((log10(pEta) - (log10(pS) + log10_shift)).^2);

blue_col = [52,128,185]/255; red_col = [200,37,40]/255;
figure('Color','w','Position',[200 200 820 660]);
ax_bot = axes('Position',[0.16 0.19 0.78 0.66]); hold(ax_bot,'on');
plot(ax_bot, C.S*alpha, C.kappa_f, 'LineStyle','none', 'Marker','o', ...
     'MarkerFaceColor',blue_col, 'MarkerEdgeColor',blue_col, 'MarkerSize',10, 'LineWidth',1.2);
set(ax_bot,'XScale','log','XDir','reverse','FontSize',20,'FontWeight','bold','FontName','Arial','LineWidth',1.0);
grid(ax_bot,'on'); box(ax_bot,'on');
xlabel(ax_bot,'Sweeps per iteration, S'); ylabel(ax_bot,'slope, \kappa_f');
tick_S = [1e4, 1e2, 1e0, 2/3, 1/3]; tick_pos = tick_S*alpha;
xl = 10.^[floor(log10(min(C.S*alpha))), ceil(log10(max(C.S*alpha)))];   % whole decades around the data
lo = min(xl(1), min(tick_pos)); hi = max(xl(2), max(tick_pos));
pad = 10^(0.03*(log10(hi) - log10(lo))); xlim(ax_bot, [lo/pad, hi*pad]);
[tick_sorted, it] = sort(tick_pos, 'ascend'); lbl = {'10^{4}','10^{2}','','',''};
set(ax_bot,'XTick',tick_sorted,'XTickLabel',lbl(it)); ax_bot.TickLabelInterpreter = 'tex'; xtickangle(ax_bot,0);
% the three closely spaced tick labels: "1" upright, 0.67 and 0.33 slanted
text(ax_bot, alpha*1.1, 0.1 - 0.003, '1', 'HorizontalAlignment','right', 'VerticalAlignment','top', ...
     'FontSize',20, 'FontWeight','bold', 'FontName','Arial');
for s_lab = [2/3 1/3]
    text(ax_bot, s_lab*alpha, 0.1 - 0.003, sprintf('%.2f', s_lab), 'Rotation',70, 'HorizontalAlignment','right', ...
         'VerticalAlignment','middle', 'FontSize',18, 'FontWeight','bold', 'FontName','Arial');
end

ax_top = axes('Position',get(ax_bot,'Position'),'XAxisLocation','top','YAxisLocation','right', ...
              'Color','none','XScale','log','YTick',[],'Box','off','FontSize',20,'FontWeight','bold');
hold(ax_top,'on');
eta_ticks = [1e-4 1e-2 1e0 1e2];
emin = min([H.eta; eta_ticks(:)]); emax = max([H.eta; eta_ticks(:)]);
padE = 10^(0.03*(log10(emax) - log10(emin))); xlim(ax_top,[emin/padE, emax*padE]);
set(ax_top,'XTick',eta_ticks,'XTickLabel',{'10^{-4}','10^{-2}','10^{0}','10^{2}'}); ax_top.TickLabelInterpreter = 'tex';
xlabel(ax_top,'\eta = f_{comm} / f_{p-bit}','Interpreter','tex');
plot(ax_top, H.eta, H.kappa_f, 'LineStyle','none', 'Marker','o', ...
     'MarkerFaceColor',red_col, 'MarkerEdgeColor',red_col, 'MarkerSize',10, 'LineWidth',1.2);
ylim(ax_bot,[0.1 0.28]); ylim(ax_top,[0.1 0.28]); yticks(ax_bot, linspace(0.1,0.28,4)); set(ax_top,'YTick',[]);
linkaxes([ax_bot ax_top],'y');
hS = plot(ax_top, nan, nan, 'o', 'MarkerFaceColor',blue_col, 'MarkerEdgeColor',blue_col, 'MarkerSize',8);
hE = plot(ax_top, nan, nan, 'o', 'MarkerFaceColor',red_col,  'MarkerEdgeColor',red_col,  'MarkerSize',8);
lg = legend(ax_top, [hS hE], {'S','\eta'}, 'Location','east', 'FontSize',20);
drawnow; lg.Position(1) = lg.Position(1) - 0.14;   % clear of the data

set(gcf, 'PaperUnits','inches', 'PaperSize',[820 660]/96, 'PaperPosition',[0 0 820 660]/96);   % page = figure
print(gcf, 'FigS2a.pdf', '-dpdf');
fprintf('Fig S2a: %d CMFT points, %d DSIM-1 points, %d pairs\n', height(C), height(H), numel(pS));
fprintf('log10_shift = %.6f, alpha = %.6g, mean squared residual (log10) = %.4f\n', log10_shift, alpha, mse);

function [pS, pEta] = pair_by_kappa(eta_x, eta_k, spc_x, spc_k, tol)
    [ek, ie] = sort(eta_k(:), 'ascend'); ex = eta_x(ie);
    [sk, is] = sort(spc_k(:), 'ascend'); sx = spc_x(is);
    used = false(size(sk)); P = zeros(0,2);
    for i = 1:numel(ek)
        dk = abs(sk - ek(i)); dk(used) = Inf;
        [m, j] = min(dk);
        if isfinite(m) && m <= tol, used(j) = true; P(end+1,:) = [sx(j), ex(i)]; end %#ok<AGROW>
    end
    [~, o] = sort(P(:,1), 'ascend'); pS = P(o,1); pEta = P(o,2);
end
