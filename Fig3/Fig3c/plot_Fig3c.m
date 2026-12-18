% =====================================================================
% plot_Fig3c.m  -  Fig. 3c: CMFT residual energy per spin vs sweeps (L = 37)
% Reads only Fig3c.csv (same folder).
% Rows with S = 0: exact GPU reference ("GPU, exact"); S = Inf: no-communication reference.
% Each point: mean over 10 instances x 10 runs; error bar: 95% CI of the mean.
% Dashed lines: power law rho_E^f = A * sweeps^(-kappa_f), fitted here by least
% squares on log10(rho_mean) vs log10(sweeps) through all points of the series.
% The fitted kappa_f are printed in the command window; they equal the values
% in Fig3d.csv.
% Run:  cd to this folder, then  >> plot_Fig3c
% =====================================================================
clear; close all;
T = readtable('Fig3c.csv');
S_list = unique(T.S(isfinite(T.S) & T.S > 0));      % 59 values of S, ascending
% ---------------- style of the original figure ----------------
font_size = 24; legend_fs = 8; marker_size = 12; line_width = 1.5; cap_size = 6;
face_alpha = 0.4; fit_line_opacity = 0.4; fit_line_width = 1.0;
FPGA_colors = [0.00 0.20 0.80; 0.50 0.00 0.60; 0.00 0.60 0.35; 0.70 0.20 0.20; ...
               0.25 0.25 0.25; 0.30 0.30 0.70; 0.20 0.60 0.80];
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
tint = @(c, a) (1-a)*[1 1 1] + a*c;
col_exact = [0.85 0.325 0.098]; col_nocomm = [0.00 0.20 0.80];

% color/marker of every S (same assignment as the original figure; S ascending)
nS = numel(S_list); colors = zeros(nS,3); markers = cell(nS,1);
nC = size(FPGA_colors,1); nMk = numel(marker_pool);
same = @(a,b) all(abs(a-b) <= 1e-12);
for j = 1:nS
    ci = mod(j-1,nC)+1; mi = mod(j-1,nMk)+1; tried = 0; ok = false;
    while tried < nC*nMk*2
        c = FPGA_colors(ci,:); mk = marker_pool{mi};
        bad = (strcmp(mk,'o') && same(c,col_nocomm)) || (strcmp(mk,'d') && same(c,col_exact));
        for q = 1:j-1
            if same(colors(q,:),c) && strcmp(markers{q},mk), bad = true; break; end
        end
        if ~bad, colors(j,:) = c; markers{j} = mk; ok = true; break; end
        ci = mod(ci,nC)+1; tried = tried+1;
        if mod(tried,nC) == 0, mi = mod(mi,nMk)+1; end
    end
    if ~ok, colors(j,:) = FPGA_colors(mod(j-1,nC)+1,:); markers{j} = marker_pool{mod(j-1,nMk)+1}; end
    if abs(S_list(j)-0.67) < 1e-12, colors(j,:) = [0.55 0.00 0.70]; markers{j} = 's'; end
    if abs(S_list(j)-0.33) < 1e-12, colors(j,:) = [0.00 0.60 0.25]; markers{j} = '^'; end
end

figure('Color','w','Position',[100 100 980 700]); ax = gca; hold(ax,'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
xf = logspace(2, 6, 400);
series = [0; S_list; Inf];                            % exact, S curves, no comm
kap = nan(numel(series),1); H = gobjects(numel(series),1); L = cell(numel(series),1); F = gobjects(0);
for s = 1:numel(series)
    w = T.S == series(s);
    x = T.sweeps(w); y = T.rho_mean(w); lo = T.ci_lower(w); hi = T.ci_upper(w);
    [x, o] = sort(x); y = y(o); lo = lo(o); hi = hi(o);
    p = polyfit(log10(x), log10(y), 1);               % power-law fit, all points of the series
    kap(s) = -p(1);
    if series(s) == 0
        c = col_exact; mk = 'd'; ms = marker_size+2; fc = [0.70 0.20 0.20]; L{s} = 'GPU, exact';
    elseif isinf(series(s))
        c = col_nocomm; mk = 'o'; ms = marker_size+2; fc = col_nocomm; L{s} = 'no comm';
    else
        j = s-1; c = colors(j,:); mk = markers{j}; ms = marker_size; fc = c; L{s} = sprintf('%g', series(s));
    end
    F(end+1) = plot(ax, xf, 10^p(2)*xf.^p(1), '--', 'Color', tint(fc, fit_line_opacity), ...
                    'LineWidth', fit_line_width, 'HandleVisibility','off'); %#ok<SAGROW>
    H(s) = errorbar(ax, x, y, y-lo, hi-y, 'LineStyle','none', 'Marker',mk, 'MarkerSize',ms, ...
                    'LineWidth',line_width, 'Color',c, 'MarkerFaceColor',tint(c,face_alpha), 'MarkerEdgeColor',c, ...
                    'CapSize',cap_size);
end
uistack(F,'bottom');
set(ax,'XScale','log','YScale','log','FontSize',font_size,'LineWidth',1.0,'FontName','Arial');
xlim(ax,[1e2 1e6]); xticks(ax,[1e2 1e3 1e4 1e5 1e6]); ax.XMinorTick = 'off';
ylim(ax,[4e-3 1.5e-1]); yticks(ax,[1e-2 1e-1]); ax.YMinorTick = 'off';
grid(ax,'on'); box(ax,'on');
xlabel(ax,'Number of sweeps','FontWeight','bold'); ylabel(ax,'Residual energy, \rho_E^f','FontWeight','bold');
order = [numel(series), (numel(series)-1):-1:2, 1];  % no comm, S descending, exact
lg = legend(ax, H(order), L(order), 'Location','southwest', 'FontSize',legend_fs, 'Box','off', ...
            'Interpreter','none', 'FontName','Helvetica', 'FontWeight','bold', 'NumColumns',5);
title(lg, 'Sweeps per iteration, S');

set(gcf, 'PaperUnits','inches', 'PaperSize',[980 700]/96, 'PaperPosition',[0 0 980 700]/96);   % page = figure
print(gcf, 'Fig3c.pdf', '-dpdf');
fprintf('kappa_f: exact %.4f, no comm %.4f, CMFT %.4f ... %.4f (%d values of S)\n', ...
        kap(1), kap(end), min(kap(2:end-1)), max(kap(2:end-1)), numel(S_list));
