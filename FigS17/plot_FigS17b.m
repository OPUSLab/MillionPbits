% =====================================================================
% plot_FigS17b.m  -  Supplementary Fig. 17b: distribution of the best cut found on the
% G81 Max-Cut instance (20,000 nodes), APT+ICM against Cosm.
% Reads only FigS17b.csv (same folder).
% Run:  cd to this folder, then  >> plot_FigS17b
% =====================================================================
clear; close all;
T = readtable('FigS17b.csv');
names  = {'Cosm', 'APT+ICM'};                                    % series names in the CSV
labels = {'Cosm (2025)', 'APT + ICM (DSIM-1)'};
colors = [0.000 0.447 0.741; 0.466 0.674 0.188];
cuts = unique(T.cut_value); P = zeros(numel(cuts), 2);
for s = 1:2
    w = strcmp(T.series, names{s});
    [~, loc] = ismember(T.cut_value(w), cuts); v = T.percent_of_trials(w); P(loc, s) = v;
end
figure('Color','w','Position',[100 100 980 700]); ax = gca; hold(ax,'on');
b = bar(ax, 1:numel(cuts), P, 'grouped');
for s = 1:2, set(b(s), 'FaceColor', colors(s,:), 'EdgeColor', [0 0 0], 'LineWidth', 1.0); end
for s = 1:2
    for k = 1:numel(cuts)
        text(ax, k + (s-1.5)*0.29, P(k,s) + 1.5, sprintf('%d', P(k,s)), 'HorizontalAlignment','center', ...
             'FontSize',18, 'FontWeight','bold');
    end
end
set(ax,'XTick',1:numel(cuts),'XTickLabel',arrayfun(@(c) sprintf('%d', c), cuts, 'UniformOutput', false), ...
    'FontSize',24,'FontWeight','bold','FontName','Arial','LineWidth',1.0);
ylim(ax,[0 70]); yticks(ax,0:10:70); grid(ax,'on'); box(ax,'on');
xlabel(ax,'Cut Value'); ylabel(ax,'Percentage of Trials (%)');
legend(ax, b, labels, 'Location','northwest', 'FontSize',22);
set(gcf, 'PaperUnits','inches', 'PaperSize',[980 700]/96, 'PaperPosition',[0 0 980 700]/96);   % page = figure
print(gcf, 'FigS17b.pdf', '-dpdf');
fprintf('APT+ICM: %d%% of trials at the optimal cut 14060, %d%% at 14058\n', P(cuts==14060,2), P(cuts==14058,2));
