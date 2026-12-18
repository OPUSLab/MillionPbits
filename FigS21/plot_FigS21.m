% =====================================================================
% plot_FigS21.m  -  Supplementary Fig. 21: satisfied clauses versus sweeps on the 3SAT instance with 250,011 p-bits (DSIM-2 and GPU).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS21
% =====================================================================
%% Energy vs Time Plot for P-bit Annealing (3SAT Multiple Runs) + GPU (measured + projected)
clc; clearvars; close all;

%% ============ USER PARAMETERS ============
instanceSize      = '250K';          % 1000, '250K', '500K', 1000000 (or '1M')
input_format      = 2;               % 1=Text Hex, 2=Text Binary, 3=Binary Bytes
runs_to_process   = 1:10;            % which FPGA runs to process (vector)
total_sweeps_list = [1e2 1e3 1e4 1e5 1e6 1e7 1e8 1e9]; % ALL sweep values

% ---- Plot toggles ----
plot_mcs_only_synch_fpga = true;   % Fig 1: MCS -> satisfied (Synch FPGA)
plot_mcs_gpu_measured    = true;   % Fig 1: + GPU (measured)
plot_wc_synch_fpga       = false;  % Fig 2: Wall-clock -> unsatisfied (Synch FPGA measured)
plot_wc_gpu_measured     = false;  % Fig 2: Wall-clock -> unsatisfied (GPU measured)
show_wc_gpu_projection   = false;  % dashed GPU projection after last measured GPU point

% ---- Wall-clock conversion params ----
% FPGA/P-bit (synchronous)
per_sweep_sec = 4/1.82361e6;       % 2.1935e-06 s per sweep (4 colors @ 1.82361 MHz)
io_offset_sec = 2.0;               % per-run fixed overhead (seconds)
% GPU measured mapping
gpu_seconds_per_mcs = 15.3e-6;     % 15.3 µs / MCS
gpu_overhead_sec    = 0.35;        % GPU per-run fixed overhead (seconds)

% ---- GPU input (combined files) ----
% accepted patterns:
%   samples_all_sweeps<MCS>_runs<N>.txt  (binary per line; up to N runs concatenated)
%   sample_last_<MCS>.txt                (single run)
gpu_dir   = './gpu_samples';
gpu_glob1 = 'samples_all_sweeps*_runs*.txt';
gpu_glob2 = 'sample_last_*.txt';

%% ============ SHARED STYLES ============
font_size   = 24; legend_fs = 24; marker_size = 9; line_width = 2;
y_buffer_pct = 8; x_buffer_pct = 6; tick_skip = 2;
set(0,'DefaultAxesFontName','Arial');
mcs_label_skip = 1;

% Colors
col_gpu           = [0.85, 0.325, 0.098]; % orange (GPU)
col_siemens_lfsr  = [0.00, 0.60, 0.20];   % bright green (Synch FPGA)
col_grey          = [0.5 0.5 0.5];        % grey

% Markers
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
M = numel(marker_pool); next_marker = @(k) marker_pool{mod(k-1,M)+1};
mk_siemens_lfsr = next_marker(3);
mk_gpu          = 'd';

%% =========================================

% --- normalize instanceSize & auto paths ---
if ischar(instanceSize) || isstring(instanceSize)
    s = string(instanceSize);
    if strcmpi(s,'1M'),    instanceSize = 1000000;
    elseif strcmpi(s,'500K'), instanceSize = '500K';
    elseif strcmpi(s,'250K'), instanceSize = '250K';
    else, instanceSize = str2double(s);
    end
end

if isequal(instanceSize, 1000)
    results_dir       = './Results_3SAT1000_multiRUN_32bit';
    pathName          = './1000_preserved';
    instanceStr       = '1000';
    partitionTool     = 'metis';
    partitionFileName = sprintf('%s_partitions_JJ_SAT%d_72parts.mat', partitionTool, instanceSize);
elseif isequal(instanceSize, '250K')
    results_dir       = './Results_copy2_3SAT250K_multiRUN_32bit';
    pathName          = './250K_preserved';
    instanceStr       = '250K';
    partitionTool     = 'metis';
    partitionFileName = sprintf('%s_partitions_JJ_SAT250K_72parts.mat', partitionTool);
elseif isequal(instanceSize, '500K')
    results_dir       = './Results_3SAT500K_multiRUN_32bit';
    pathName          = './500K_preserved';
    instanceStr       = '500K';
    partitionTool     = 'metis';
    partitionFileName = sprintf('%s_partitions_JJ_SAT500K_72parts.mat', partitionTool);
elseif isequal(instanceSize, 1000000)
    results_dir       = './Results_3SAT1M_multiRUN_32bit';
    pathName          = './1M_preserved';
    instanceStr       = '1M';
    partitionTool     = 'metis';
    partitionFileName = sprintf('%s_partitions_JJ_SAT1M_72parts.mat', partitionTool);
else
    error('instanceSize must be 1000, ''250K'', ''500K'', or 1000000 (or ''1M'').');
end


%% --- load the stored run results ---
s21_data_file = './data/satisfied_clauses_3SAT.mat';
load(s21_data_file);

%% =================== FIGURE 1: MCS (Satisfied; Synch FPGA + GPU) ===================
if plot_mcs_only_synch_fpga || (plot_mcs_gpu_measured && gpu_has)
    figure('Name','3SAT: Satisfied vs MCS (Synch FPGA + GPU)','Color','w','Position',[100,100,980,700]); hold on;

    legendHandles = []; legendEntries = {};

    % FPGA (measured)
    if plot_mcs_only_synch_fpga
        xx  = total_sweeps_list(:).';
        mu  = fpga_mean_best_satisfied(:).';
        lo  = fpga_ci_sat_lo(:).';
        hi  = fpga_ci_sat_hi(:).';
        L   = mu - lo; U = hi - mu;
        mask = isfinite(mu) & isfinite(L) & isfinite(U);
        h = errorbar(xx(mask), mu(mask), L(mask), U(mask), ...
            [mk_siemens_lfsr '-'], 'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', col_siemens_lfsr, 'MarkerFaceColor', col_siemens_lfsr);
        legendHandles(end+1) = h; legendEntries{end+1} = 'DSIM-2 (exact)';
    end

    % GPU (measured, same MCS)
    if plot_mcs_gpu_measured && gpu_has
        xxg = total_sweeps_list(:).';
        mug = gpu_mean_best_satisfied(:).';
        log_ = gpu_ci_sat_lo(:).';
        hig = gpu_ci_sat_hi(:).';
        Lg  = mug - log_; Ug = hig - mug;
        maskg = isfinite(mug) & isfinite(Lg) & isfinite(Ug);
        hg = errorbar(xxg(maskg), mug(maskg), Lg(maskg), Ug(maskg), ...
            [mk_gpu '-'], 'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', col_gpu, 'MarkerFaceColor', col_gpu);
        legendHandles(end+1) = hg; legendEntries{end+1} = 'GPU (exact)';
    end

    % Axes
    set(gca,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold','LineWidth',1.0);
    xlabel('Number of sweeps','FontSize',font_size,'FontWeight','bold');
    ylabel('Satisfied clauses','FontSize',font_size,'FontWeight','bold');
    legend(legendHandles, legendEntries, 'Location','southeast', 'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    grid on; box on;

    % target (all clauses)
    yline(clauses, '--', 'Color', col_grey, 'LineWidth', 1.3, 'HandleVisibility','off');

    % ticks/labels
    xticks(total_sweeps_list);
    exponents = round(log10(total_sweeps_list));
    labels = arrayfun(@(k) sprintf('10^{%d}', k), exponents, 'UniformOutput', false);
    if mcs_label_skip > 1
        for i = 1:numel(labels), if mod(i-1,mcs_label_skip)~=0, labels{i}=''; end; end
    end
    set(gca,'XTickLabel',labels,'TickLabelInterpreter','tex');

    yt = get(gca,'YTick'); set(gca,'YTickLabel',arrayfun(@(v) sprintf('%d', round(v)), yt, 'UniformOutput', false));

    % padding
    x_all = total_sweeps_list(isfinite(total_sweeps_list) & total_sweeps_list>0);
    if ~isempty(x_all)
        xmin = min(x_all); xmax = max(x_all);
        [L0,L1] = deal(log10(xmin), log10(xmax)); dL = L1 - L0;
        xlim([10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
    end
    yl = ylim; Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
    ylim([10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);

    orient(gcf,'landscape');
    print(gcf, 'FigS21.pdf', '-dpdf','-bestfit');
end

%% =================== FIGURE 2: Wall-Clock (Unsatisfied; Synch FPGA + GPU + Projection) ===================
yr_s = 365.2425*24*3600;
series = struct('key',{},'label',{},'x_years',{},'y',{},'ylo',{},'yhi',{},'color',{},'marker',{},'linestyle',{});

% Synch FPGA (measured)
if plot_wc_synch_fpga
    t_sec_synch = io_offset_sec + per_sweep_sec .* total_sweeps_list(:).';
    mu  = fpga_mean_best_unsat(:).';
    lo  = fpga_ci_uns_lo(:).';   hi = fpga_ci_uns_hi(:).';
    L   = mu - lo; U = hi - mu;
    series(end+1) = struct( ...
        'key','synch', 'label','DSIM-2 (exact)', ...
        'x_years', t_sec_synch/yr_s, ...
        'y', mu, 'ylo', L, 'yhi', U, ...
        'color', col_siemens_lfsr, 'marker', mk_siemens_lfsr, 'linestyle','-');
end

% GPU (measured)
gpu_times_sec = gpu_overhead_sec + gpu_seconds_per_mcs .* total_sweeps_list(:).';
if plot_wc_gpu_measured && gpu_has
    mug = gpu_mean_best_unsat(:).';
    log_ = gpu_ci_uns_lo(:).';   hig = gpu_ci_uns_hi(:).';
    Lg  = mug - log_; Ug = hig - mug;
    series(end+1) = struct( ...
        'key','gpu', 'label','GPU (exact)', ...
        'x_years', gpu_times_sec/yr_s, ...
        'y', mug, 'ylo', Lg, 'yhi', Ug, ...
        'color', col_gpu, 'marker', mk_gpu, 'linestyle','-');
end

% Variables for summary printing (measured FPGA time and projected GPU time)
t_star_gpu = NaN;        % projected GPU time at y_target
t_meas_fpga = NaN;       % measured FPGA time at y_target
y_target = NaN;

if ~isempty(series)
    figure('Name','3SAT: Unsatisfied vs Per-Run Wall Clock (Synch + GPU)','Color','w','Position',[120,120,980,700]); hold on;

    legendHandles = []; legendEntries = {};
    for k = 1:numel(series)
        s = series(k);
        mask = isfinite(s.x_years) & isfinite(s.y) & isfinite(s.ylo) & isfinite(s.yhi);
        h = errorbar(s.x_years(mask), s.y(mask), s.ylo(mask), s.yhi(mask), ...
            'LineStyle', s.linestyle, 'LineWidth', line_width, ...
            'Marker', s.marker, 'MarkerSize', marker_size, ...
            'Color', s.color, 'MarkerFaceColor', s.color);
        legendHandles = [legendHandles, h]; %#ok<AGROW>
        legendEntries{end+1} = s.label; %#ok<AGROW>
    end

    % Find common target (best measured unsatisfied among all series)
    mins = arrayfun(@(s) min(s.y(isfinite(s.y))), series);
    [y_target, ~] = min(mins);

    % Measured FPGA time at target (interpolated on FPGA curve)
    idx_fpga = find(strcmp({series.key},'synch'),1);
    if ~isempty(idx_fpga)
        s_fpga = series(idx_fpga);
        t_meas_fpga = interp_time_at_target_linearX_linearY(s_fpga.x_years, s_fpga.y, y_target);
    end

    % ---- GPU projection (continuation AFTER last measured GPU point) ----
    if show_wc_gpu_projection && gpu_has
        % Map FPGA sweeps -> GPU time (with GPU overhead) for y-continuation
        x_gpu_from_fpga_sec   = gpu_overhead_sec + gpu_seconds_per_mcs .* total_sweeps_list(:).';
        x_gpu_from_fpga_years = x_gpu_from_fpga_sec / yr_s;
        y_gpu_from_fpga       = fpga_mean_best_unsat(:).';

        mask_fpga = isfinite(x_gpu_from_fpga_years) & x_gpu_from_fpga_years>0 & isfinite(y_gpu_from_fpga);
        xcont_all = x_gpu_from_fpga_years(mask_fpga);
        ycont_all = y_gpu_from_fpga(mask_fpga);
        [xcont_all, ordc] = sort(xcont_all(:).'); ycont_all = ycont_all(ordc);

        % Last measured GPU point
        idx_gpu = find(strcmp({series.key},'gpu'),1);
        if ~isempty(idx_gpu)
            s_gpu = series(idx_gpu);
            mask_meas = isfinite(s_gpu.x_years) & isfinite(s_gpu.y);
            if any(mask_meas)
                last_t    = max(s_gpu.x_years(mask_meas));
                eq = find(mask_meas & (s_gpu.x_years==last_t));
                if isempty(eq)
                    last_y = s_gpu.y(find(mask_meas,1,'last'));
                else
                    last_y = s_gpu.y(eq(end));
                end

                % Keep only continuation region and prepend last measured point
                keep   = xcont_all >= last_t*(1-1e-12);
                xcont  = xcont_all(keep);
                ycont  = ycont_all(keep);
                if isempty(xcont) || xcont(1) > last_t*(1+eps)
                    xcont = [last_t, xcont];
                    ycont = [last_y, ycont];
                else
                    ycont(1) = last_y; % force continuity
                end

                % Plot dashed continuation
                if numel(xcont) >= 2
                    plot(xcont, ycont, '--', 'LineWidth', 2, 'Color', col_gpu, 'HandleVisibility','off');
                end

                % Star at the projected crossing
                t_star_gpu = interp_time_at_target_linearX_linearY(xcont, ycont, y_target);
                if isfinite(t_star_gpu) && t_star_gpu >= last_t
                    plot(t_star_gpu, y_target, 'p', 'MarkerSize', 14, 'LineWidth', 2, ...
                        'MarkerFaceColor', col_gpu, 'MarkerEdgeColor', col_gpu, ...
                        'Color', col_gpu, 'HandleVisibility','off');
                else
                    t_star_gpu = NaN; % no valid crossing
                end
            end
        end
    end

    % Axes
    set(gca,'XScale','log','YScale','linear','FontSize',font_size,'FontWeight','bold','LineWidth',1.0);
    xlabel('Wall clock time (per run)','FontSize',font_size,'FontWeight','bold');
    ylabel('Remaining clauses','FontSize',font_size,'FontWeight','bold');
    legend(legendHandles, legendEntries, 'Location','northeast', 'FontSize',legend_fs,'FontWeight','bold','Box','off');
    grid on; box on;

    % Zero target line
    yline(0, '--', 'Color', col_grey, 'LineWidth', 1.3, 'HandleVisibility','off');

    % Mixed-unit decade ticks + limits (X in years)
    x_all_years = []; 
    for k = 1:numel(series), x_all_years = [x_all_years; series(k).x_years(:)]; end %#ok<AGROW>
    x_all_years = x_all_years(isfinite(x_all_years) & x_all_years>0);
    if ~isempty(x_all_years)
        xmin = min(x_all_years);  xmax = max(x_all_years);
        pad_decades = 0.15;
        set_human_time_ticks_mixed(gca, xmin, xmax, tick_skip, pad_decades);
    end

    % Extra padding
    yl = ylim; dy = yl(2)-yl(1); ylim([max(0, yl(1)-dy*(y_buffer_pct/100)), yl(2)+dy*(y_buffer_pct/100)]);
    xl = xlim; Lx0 = log10(xl(1)); Lx1 = log10(xl(2)); dLx = Lx1 - Lx0;
    xlim([10^(Lx0 - dLx*(x_buffer_pct/100)), 10^(Lx1 + dLx*(x_buffer_pct/100))]);

    orient(gcf,'landscape');
    print(gcf, sprintf('remaining_clauses_vs_time_3SAT_%s.pdf', instanceStr), '-dpdf','-bestfit');
end

%% =================== Final concise summary (FPGA measured & GPU projected) ===================
if isfinite(y_target)
    fprintf('\n--- Times at unsatisfied = %.6g (per run) ---\n', y_target);
    if isfinite(t_meas_fpga) && t_meas_fpga > 0
        lab = make_mixed_labels_from_years(t_meas_fpga);
        fprintf('DSIM-2 (exact) (measured) : %s\n', lab{1});
    else
        fprintf('DSIM-2 (exact) (measured) : N/A\n');
    end
    if isfinite(t_star_gpu) && t_star_gpu > 0
        lab = make_mixed_labels_from_years(t_star_gpu);
        fprintf('GPU (exact)    (projected): %s\n', lab{1});
    else
        fprintf('GPU (exact)    (projected): N/A\n');
    end
end

%% =================== (Optional) FPGA sweep summary ===================
fprintf('\nSummary, DSIM-2 (satisfied clauses across sweeps):\n');
for i = 1:num_sweeps
    if ~isfinite(fpga_mean_best_satisfied(i)), continue; end
    fprintf('%d sweeps: mean satisfied clauses = %.1f of %d, best run = %d\n', ...
        total_sweeps_list(i), fpga_mean_best_satisfied(i), clauses, fpga_abs_best_satisfied(i));
end
fprintf('Simulation ended: %s\n', datetime('now'));

%% =================== Helpers ===================
function [mu, lo, hi] = mean_ci95_boot_simple(x)
% Mean and 95% CI via bootci (simple)
    x = x(:); x = x(isfinite(x));
    if isempty(x), mu = NaN; lo = NaN; hi = NaN; return; end
    if numel(x) == 1, mu = x; lo = x; hi = x; return; end
    rng(1);                 % reproducible (optional)
    ci = bootci(2000, @mean, x);   % 2x1 [lo; hi]
    mu = mean(x); lo = ci(1); hi = ci(2);
end

function set_human_time_ticks_mixed(ax, xmin_y, xmax_y, tick_skip, pad_decades)
% Decade-only ticks on a log X axis (values are in YEARS), with mixed-unit labels.
    if nargin < 4 || isempty(tick_skip),   tick_skip   = 1;   end
    if nargin < 5 || isempty(pad_decades), pad_decades = 0.15; end
    tick_skip   = max(1, round(tick_skip));
    pad_decades = max(0, pad_decades);
    if ~(isfinite(xmin_y) && isfinite(xmax_y) && xmin_y > 0 && xmax_y > 0), return; end
    if xmin_y >= xmax_y, xmin_y = xmin_y/10; xmax_y = xmax_y*10; end
    k0 = floor(log10(xmin_y)); k1 = ceil(log10(xmax_y));
    ks_all = k0:k1; keep = mod(ks_all - k0, tick_skip) == 0; ks = ks_all(keep);
    ticks = 10.^ks; ticks = ticks(ticks >= xmin_y & ticks <= xmax_y);
    labels = make_mixed_labels_from_years(ticks);
    set(ax, 'XTick', ticks, 'XTickLabel', labels);
    pad = 10.^pad_decades;
    set(ax, 'XLim', [xmin_y / pad, xmax_y * pad]);
end

function labels = make_mixed_labels_from_years(ticks_y)
% Convert each tick (in years) to human units.
    yr = 365.2425*24*3600; mo = 30.436875*24*3600; d=24*3600; h=3600; mn=60;
    ms = 1e-3; us = 1e-6; ns = 1e-9;
    labels = cell(size(ticks_y));
    for i = 1:numel(ticks_y)
        sec = ticks_y(i)*yr;
        if     sec >= yr, labels{i} = sprintf('%s y',  fmt_plain(sec/yr));
        elseif sec >= mo, labels{i} = sprintf('%s mo', fmt_plain(sec/mo));
        elseif sec >= d,  labels{i} = sprintf('%s d',  fmt_plain(sec/d));
        elseif sec >= h,  labels{i} = sprintf('%s h',  fmt_plain(sec/h));
        elseif sec >= mn, labels{i} = sprintf('%s min',fmt_plain(sec/mn));
        elseif sec >= 1,  labels{i} = sprintf('%s s',  fmt_plain(sec));
        elseif sec >= ms, labels{i} = sprintf('%s ms', fmt_plain(sec/ms));
        elseif sec >= us, labels{i} = sprintf('%s \xB5s', fmt_plain(sec/us));
        else              labels{i} = sprintf('%s ns', fmt_plain(sec/ns));
        end
    end
end

function s = fmt_plain(x)
% Plain numbers (no 1e±N). Up to ~5 sig figs, strip trailing zeros.
    if x >= 100
        s = sprintf('%.0f', x);
    elseif x >= 10
        s = sprintf('%.1f', x);
    elseif x >= 1
        s = sprintf('%.2f', x);
    elseif x >= 0.1
        s = sprintf('%.3f', x);
    elseif x >= 0.01
        s = sprintf('%.4f', x);
    else
        s = sprintf('%.5f', x);
    end
    s = regexprep(s, '(\.\d*?)0+$', '$1');
    s = regexprep(s, '\.$', '');
end

function out = ternary(cond, a, b)
    if cond, out = a; else, out = b; end
end

function t_star = interp_time_at_target_linearX_linearY(x_years, yvals, y_target)
% Linear-Y interpolation (X values are linear in years; axis may be log)
    t_star = NaN;
    mask = isfinite(x_years) & x_years>0 & isfinite(yvals) & yvals>=0;
    x = x_years(mask); y = yvals(mask);
    if numel(x) < 2, return; end
    [x, ord] = sort(x(:).'); y = y(ord);
    idx = find( (y(1:end-1) >= y_target & y(2:end) <= y_target) | ...
                (y(1:end-1) <= y_target & y(2:end) >= y_target), 1, 'first');
    if ~isempty(idx)
        t_star = x(idx) + (x(idx+1)-x(idx)) * (y_target - y(idx)) / (y(idx+1) - y(idx) + eps);
    else
        i = numel(x)-1;
        if i >= 1
            t_star = x(i) + (x(i+1)-x(i)) * (y_target - y(i)) / (y(i+1) - y(i) + eps);
        end
    end
end
