% =====================================================================
% plot_Fig3d.m  -  Fig. 3d: fitted exponent kappa_f vs S (CMFT, L = 37), with the inset
% Reads only Fig3d.csv (same folder).
% kappa_f is the power-law exponent of Fig. 3c (fit through all sweep points of each
% series; recomputed from Fig3c.csv by plot_Fig3c.m).
% Rows with S = 0: exact GPU (red dashed line); S = Inf: no communication (grey dashed line).
% The inset (second figure) shows the same points for S <= 10.
% Run:  cd to this folder, then  >> plot_Fig3d
% =====================================================================
clear; close all;
T = readtable('Fig3d.csv');
show_marker = true; conservative_S = 0.33;             % conservative-S marker of the inset (S = 1/3)
isS = isfinite(T.S) & T.S > 0;
[S_list, o] = sort(T.S(isS)); kS = T.kappa_f(isS); kS = kS(o);
kExact = T.kappa_f(T.S == 0); kNo = T.kappa_f(isinf(T.S));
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

% ---------------- main panel ----------------
figure('Color','w','Position',[200 200 980 700]); ax = gca; hold(ax,'on');
set(ax, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page
for j = 1:nS
    plot(ax, S_list(j), kS(j), 'LineStyle','none', 'Marker',markers{j}, 'MarkerSize',marker_size, ...
         'LineWidth',line_width, 'Color',colors(j,:), 'MarkerFaceColor',tint(colors(j,:),face_alpha));
end
set(ax,'XScale','log','XDir','reverse','FontSize',font_size,'FontWeight','bold','FontName','Arial','LineWidth',1.0);
xlim(ax,[0.25 2e4]); xticks(ax,[0.33 0.67 1 1e2 1e4]); xticklabels(ax,{'','','1','10^{2}','10^{4}'});
for s_lab = [0.67 0.33]                                % the two closely spaced tick labels, slanted
    text(ax, s_lab, 0.05 - 0.008, sprintf('%.2f', s_lab), 'Rotation',-45, 'HorizontalAlignment','left', ...
         'VerticalAlignment','top', 'FontSize',font_size, 'FontWeight','bold', 'FontName','Arial');
end
ax.XMinorTick = 'off'; ylim(ax,[0.05 0.33]); yticks(ax,[0.10 0.15 0.20 0.25 0.30]);
plot(ax, xlim(ax), kExact*[1 1], '--', 'Color',[1 0 0], 'LineWidth',1.8);
plot(ax, xlim(ax), kNo*[1 1],    '--', 'Color',[0.5 0.5 0.5], 'LineWidth',1.8);
if show_marker
    patch(ax, conservative_S*[1/1.05 1.05 1.05 1/1.05], [0.05 0.05 0.33 0.33], [0.3010 0.7450 0.9330], ...
          'FaceAlpha',0.36, 'EdgeColor','none');
    text(ax, 1, 0.084, {'conservative','S'}, 'HorizontalAlignment','center', 'FontSize',font_size-4, 'FontWeight','bold', 'FontName','Arial');
end
text(ax, 1.2e4, kExact + 0.005, 'GPU, exact', 'VerticalAlignment','bottom', 'FontSize',font_size-4, 'FontWeight','bold', 'FontName','Arial');
text(ax, 1.2e4, kNo - 0.005,    'no comm',    'VerticalAlignment','top',    'FontSize',font_size-4, 'FontWeight','bold', 'FontName','Arial');
grid(ax,'on'); box(ax,'on');
xlabel(ax,'Sweeps per iteration, S'); ylabel(ax,'slope, \kappa_f');

set(gcf, 'PaperUnits','inches', 'PaperSize',[980 700]/96, 'PaperPosition',[0 0 980 700]/96);   % page = figure
print(gcf, 'Fig3d.pdf', '-dpdf');
% ---------------- inset: S <= 10 ----------------
figure('Color','w','Position',[240 240 1400 1000]); ax2 = gca; hold(ax2,'on');
if show_marker
    patch(ax2, conservative_S*[1/1.05 1.05 1.05 1/1.05], [0.235 0.235 0.275 0.275], [0.3010 0.7450 0.9330], ...
          'FaceAlpha',0.36, 'EdgeColor','none');
end
for j = find(S_list(:).' <= 10)
    plot(ax2, S_list(j), kS(j), 'LineStyle','none', 'Marker',markers{j}, 'MarkerSize',30, ...
         'LineWidth',2, 'Color',colors(j,:), 'MarkerFaceColor',tint(colors(j,:),face_alpha));
end
set(ax2,'XScale','log','XDir','reverse','FontSize',36,'FontWeight','bold');
xlim(ax2,[0.25 10.2]); xticks(ax2,[0.33 0.67 1 5 10]); xticklabels(ax2,{'0.33','0.67','1','5','10'});
ax2.XMinorTick = 'off'; ax2.XMinorGrid = 'on';
ylim(ax2,[0.235 0.275]); yticks(ax2,[0.24 0.25 0.26 0.27]);
plot(ax2, xlim(ax2), kExact*[1 1], '--', 'Color',[1 0 0], 'LineWidth',2);
plot(ax2, xlim(ax2), kNo*[1 1],    '--', 'Color',[0.5 0.5 0.5], 'LineWidth',2);
grid(ax2,'on'); box(ax2,'on');

set(gcf, 'PaperUnits','inches', 'PaperSize',[1400 1000]/96, 'PaperPosition',[0 0 1400 1000]/96);   % page = figure
print(gcf, 'Fig3d_inset.pdf', '-dpdf');
fprintf('Fig 3d: kappa_f(exact) = %.4f, kappa_f(no comm) = %.4f, %d values of S\n', kExact, kNo, nS);
