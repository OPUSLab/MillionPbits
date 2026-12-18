% =====================================================================
% plot_FigS10.m  -  Supplementary Fig. 10: subgraph energies of the six partitions with boundary links disconnected (DSIM-1).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS10
% =====================================================================
%% Subgraph (per-partition) Energy vs Time (MCS)
clc; clearvars; close all; rng(1234);

%% ==================== USER PARAMETERS (keep structure) ====================
% What to PLOT on the MCS figure
plot_options = struct( ...
    'ucsb_fpga', 1 ...
);

% --- Instance / sweep config ---
instance_size       = 37;
num_pbits           = instance_size^3; %#ok<NASGU>
instance_range      = 0:9;                 % instances for all processing
runs_per_instance   = 10;

% --- Sweep grid (UCSB FPGA) ---
fpga_sweep_values   = [1e2 1e3 1e4 1e5 1e6 1e7 1e8];

% --- UCSB raw results roots (read from the *_zero folders) ---
pbit_clk_base_MHz     = 15.00;                 % base 15 MHz
divider_factor_values = [0.15, 0, 75];         % as in the original runs
fpga_results_root_fmt = './Results_Energy_FPGA_Potts_32bit_zero/L%d_%0.2fM/instance_%03d/';

% ---- Presentation (match the L=37 baseline style) ----
font_size   = 18;
legend_fs   = 16;

marker_size = 9;
line_width  = 1.5;
cap_size    = 3;

y_buffer_pct  = 8;   % symmetric Y padding (linear)
x_buffer_pct  = 6;   % symmetric X padding (log X)

% Colors & markers (palette)
FPGA_colors = [ ...
    0.0000 0.4470 0.7410;  % blue
    0.4940 0.1840 0.5560;  % purple
    0.3010 0.7450 0.9330;  % cyan
    0.9290 0.6940 0.1250;  % yellow
    0.6350 0.0780 0.1840;  % maroon
    0.2500 0.2500 0.2500;  % dark gray
    0.3000 0.3000 0.7000;  % indigo-ish
    0.2000 0.6000 0.8000]; % teal-ish

marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
M = numel(marker_pool);
next_marker = @(k) marker_pool{mod(k-1, M)+1};

% Face tint (same logic as baseline)
face_alpha = 0.4;
tint = @(c,a) (1-a)*[1 1 1] + a*c;

fprintf('================= START: subgraph-energy plotting (UCSB FPGA only, L=%d) =================\n', instance_size);
overall_start_time = tic;

%% ==================== FREQUENCIES (match the original mapping) ====================
freqs_MHz = zeros(1, numel(divider_factor_values));
for d = 1:numel(divider_factor_values)
    dv = divider_factor_values(d);
    if dv == 0
        freqs_MHz(d) = pbit_clk_base_MHz;          % 15.00 MHz
    elseif dv == 0.15
        freqs_MHz(d) = 50.00;                      % special map (if used)
    elseif dv == 0.30
        freqs_MHz(d) = 25.00;                      % special map (if used)
    elseif dv == 0.1
        freqs_MHz(d) = 75.00;                      % special map (if used)
    else
        freqs_MHz(d) = round((pbit_clk_base_MHz/(2*dv))*100)/100; % rounded to 0.01
    end
end

%% ==================== DISCOVER #PARTITIONS FROM SAVED FILES (assume vars exist if file exists) ====================
s10_data_file = './data/subgraph_energy_L37.mat';   % plot data of Supplementary Fig. 10
use_s10_data  = isfile(s10_data_file);
if ~use_s10_data
num_partitions = [];
for fidx = 1:numel(freqs_MHz)
    freq = freqs_MHz(fidx);
    fprintf('Scanning for partitions at %.2f MHz...\n', freq);
    for inst_idx = 1:numel(instance_range)
        instanceID = instance_range(inst_idx);
        inst_dir   = sprintf(fpga_results_root_fmt, instance_size, freq, instanceID);
        if ~exist(inst_dir, 'dir')
            fprintf('  Instance %03d: directory missing: %s\n', instanceID, inst_dir);
            continue;
        end
        for i = 1:numel(fpga_sweep_values)
            sweepsFPGA = fpga_sweep_values(i);
            for runID = 1:runs_per_instance
                fpgaFileName = sprintf('%sbest_energy_instance_%03d_sweeps_%d_run_%d.mat', ...
                    inst_dir, instanceID, sweepsFPGA, runID);
                if isfile(fpgaFileName)
                    D = load(fpgaFileName, 'BestSubEnAll');
                    num_partitions = numel(D.BestSubEnAll);
                    break;
                else
                    fprintf('  Missing file: %s\n', fpgaFileName);
                end
            end
            if ~isempty(num_partitions), break; end
        end
        if ~isempty(num_partitions), break; end
    end
    if ~isempty(num_partitions), break; end
end
if isempty(num_partitions)
    error('No saved per-partition results found to infer number of partitions.');
end
fprintf('Detected %d partitions from saved files.\n', num_partitions);
end

%% ==================== BUILD UCSB FPGA PER-PARTITION CURVES (MEAN & CI OVER INSTANCES/RUNS) ====================
UCSB = struct();
UCSB.FPGA = struct();
UCSB.FPGA.x         = fpga_sweep_values;
UCSB.FPGA.freqs_MHz = freqs_MHz;

% Deterministic style order for legend/markers
freq_order  = sort(freqs_MHz(:).');
freq_to_idx = containers.Map(num2cell(freq_order), num2cell(1:numel(freq_order)));

if ~use_s10_data

for fidx = 1:numel(freqs_MHz)
    freq = freqs_MHz(fidx);
    fprintf('Processing frequency: %.2f MHz\n', freq);

    % inst_mean_sub(inst, sweep, part)
    inst_mean_sub = NaN(numel(instance_range), numel(fpga_sweep_values), num_partitions);

    for inst_idx = 1:numel(instance_range)
        instanceID = instance_range(inst_idx);
        inst_dir   = sprintf(fpga_results_root_fmt, instance_size, freq, instanceID);
        if ~exist(inst_dir,'dir')
            fprintf('  Instance %03d: directory missing: %s\n', instanceID, inst_dir);
            continue;
        end
        fprintf('  Instance %03d\n', instanceID);

        for i = 1:numel(fpga_sweep_values)
            sweepsFPGA = fpga_sweep_values(i);
            fprintf('    Sweeps %d\n', sweepsFPGA);
            runwise_mat = NaN(runs_per_instance, num_partitions);

            for runID = 1:runs_per_instance
                fpgaFileName = sprintf('%sbest_energy_instance_%03d_sweeps_%d_run_%d.mat', ...
                    inst_dir, instanceID, sweepsFPGA, runID);
                if ~isfile(fpgaFileName)
                    fprintf('      Missing file: %s\n', fpgaFileName);
                    continue;
                end
                D = load(fpgaFileName, 'BestSubEnAll');
                runwise_mat(runID, :) = double(D.BestSubEnAll(:)).';
            end

            for p = 1:num_partitions
                vals = runwise_mat(:, p); vals = vals(~isnan(vals));
                if ~isempty(vals), inst_mean_sub(inst_idx, i, p) = mean(vals); end
            end
        end
    end

    % Aggregate across instances => mean + 95% bootstrapped CI
    Y    = NaN(num_partitions, numel(fpga_sweep_values));
    Ylo  = NaN(num_partitions, numel(fpga_sweep_values));
    Yhi  = NaN(num_partitions, numel(fpga_sweep_values));
    for p = 1:num_partitions
        for i = 1:numel(fpga_sweep_values)
            vals = inst_mean_sub(:, i, p); vals = vals(~isnan(vals));
            if isempty(vals), continue; end
            if isscalar(vals)
                Y(p,i)   = vals;
                Ylo(p,i) = vals;
                Yhi(p,i) = vals;
            else
                Y(p,i) = mean(vals);
                ci     = bootci(1000, {@mean, vals});
                Ylo(p,i) = ci(1); Yhi(p,i) = ci(2);
            end
        end
    end

    fld = strrep(sprintf('f_%0.2fMHz', freq),'.','p');  % e.g., 15.00 -> f_15p00MHz
    UCSB.FPGA.(fld) = struct('Y', Y, 'Ylo', Ylo, 'Yhi', Yhi);
    fprintf('  Done frequency %.2f MHz\n', freq);
end

else
    load(s10_data_file, 'UCSB', 'num_partitions');
end

processing_time = toc(overall_start_time);
fprintf('================= DONE processing (%.2f s) =================\n\n', processing_time);

%% ==================== SUBPLOTS: SUBGRAPH ENERGY vs SWEEPS (UCSB FPGA ONLY, WITH ERRORBARS) ====================
if ~(plot_options.ucsb_fpga && isfield(UCSB,'FPGA') && isfield(UCSB.FPGA,'freqs_MHz') && ~isempty(UCSB.FPGA.freqs_MHz))
    error('No UCSB FPGA data assembled for plotting.');
end

nrows = ceil(sqrt(num_partitions));
ncols = ceil(num_partitions / nrows);

figure('Color','w'); set(gcf, 'Position', [50, 50, 1200, 850]);

for p = 1:num_partitions
    subplot(nrows, ncols, p); hold on;

    freqs = UCSB.FPGA.freqs_MHz(:).';
    for k = 1:numel(freqs)
        freq_MHz = freqs(k);
        fld = strrep(sprintf('f_%0.2fMHz', freq_MHz),'.','p');
        if ~isfield(UCSB.FPGA, fld), continue; end

        Yp   = UCSB.FPGA.(fld).Y(p, :);
        Yplo = UCSB.FPGA.(fld).Ylo(p, :);
        Yphi = UCSB.FPGA.(fld).Yhi(p, :);
        if all(isnan(Yp)), continue; end

        % deterministic style
        idx = freq_to_idx(freq_MHz);
        mk  = next_marker(idx);
        col = FPGA_colors(mod(idx-1, size(FPGA_colors,1)) + 1, :);

        err_lo = Yp - Yplo;
        err_hi = Yphi - Yp;
        err_lo(~isfinite(err_lo)) = 0;
        err_hi(~isfinite(err_hi)) = 0;

        h = errorbar(UCSB.FPGA.x, Yp, err_lo, err_hi, ...
            'LineStyle','-', 'Marker', mk, ...
            'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', col, 'MarkerFaceColor', tint(col, face_alpha), ...
            'MarkerEdgeColor', col, ...
            'DisplayName', sprintf('%.2f MHz', freq_MHz));
        if isprop(h,'CapSize'), h.CapSize = cap_size; end
    end

    % ==== AXES STYLE (match baseline) ====
    set(gca, 'XScale', 'log', 'YScale', 'linear', ...
        'FontSize', font_size-2, 'FontWeight', 'bold', ...
        'FontName', 'Arial', 'LineWidth', 1.0);
    grid on; box on;

    % No minor ticks
    ax = gca;
    ax.XMinorTick = 'off';
    ax.YMinorTick = 'off';

    % Force X tick locations to the sweep grid (log scale)
    xticks(fpga_sweep_values);
    xtickangle(0);

    if p > num_partitions - ncols, xlabel('Number of sweeps', 'FontSize', font_size-2, 'FontWeight', 'bold'); end
    ylabel('Subgraph energy', 'FontSize', font_size-2, 'FontWeight', 'bold');
    title(sprintf('Partition %d', p), 'FontSize', font_size-1, 'FontWeight', 'bold');

    % Symmetric log-space X padding
    x_all = UCSB.FPGA.x(:).';
    x_all = x_all(isfinite(x_all) & x_all > 0);
    if ~isempty(x_all)
        xmin = min(x_all); xmax = max(x_all);
        L0 = log10(xmin); L1 = log10(xmax); dL = L1 - L0;
        L0p = L0 - dL*(x_buffer_pct/100);
        L1p = L1 + dL*(x_buffer_pct/100);
        xlim([10.^L0p, 10.^L1p]);
    end

    % Symmetric linear Y padding
    yl = ylim; dy = yl(2) - yl(1);
    if dy > 0
        pad = dy * (y_buffer_pct/100);
        ylim([yl(1)-pad, yl(2)+pad]);
    end

    if p == 1
        legend('Location', 'northeast', 'FontSize', legend_fs, 'FontWeight','bold', 'Box', 'off');
    end
end

set(gcf, 'PaperUnits','inches', 'PaperSize',[1200 850]/96, 'PaperPosition',[0 0 1200 850]/96);   % page = figure
print(gcf, 'FigS10.pdf', '-dpdf');

fprintf('All done.\n');
