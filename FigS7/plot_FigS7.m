% =====================================================================
% plot_FigS7.m  -  Supplementary Fig. 7: residual energy versus sweeps for METIS and Potts partitions (DSIM-1, 15 MHz).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS7
% =====================================================================
%% UCSB FPGA Potts vs Metis @ 15.00 MHz — Energy vs MCS
clc; clearvars; close all; rng(1234);

%% ==================== USER PARAMETERS ====================
instance_size       = 37;
num_pbits           = instance_size^3;
instance_range      = 0:49;      % which instances to include
runs_per_instance   = 10;        % runs per instance
fpga_sweep_values   = [1e2 1e3 1e4 1e5 1e6 1e7 1e8 1e9];  % MCS points (x-axis)
confidence_level    = 0.95;

% Only 15.00 MHz requested
freq_MHz            = 15.00;

% Paths
fpga_potts_root_fmt = './Results_Energy_FPGA_Potts_32bit/L%d_%0.2fM/instance_%03d/';
fpga_metis_root_fmt = './Results_Energy_FPGA_metis_32bit/L%d_%0.2fM/instance_%03d/';

% Ground-energy file (EA fallback if missing)
ucsb_ground_energy_file_pattern = './data/ground_energy_L%d.txt';
EA_energy_per_spin = -1.787;   % fallback energy per spin

% Export / cache
outDir             = fullfile(pwd,'data');
if ~exist(outDir,'dir'), mkdir(outDir); end
export_mat         = fullfile(outDir, sprintf('Potts_vs_METIS_L%d_%.2fMHz.mat', instance_size, freq_MHz));
use_cached_if_any  = true;      % set false to force reprocessing from files

%% ==================== STYLES (match the L=37 baseline) ====================
font_size   = 24;
legend_fs   = 24;

marker_size = 12;
line_width  = 1.5;
cap_size    = 6;

% ====== Baseline palette (use the BEST contrast pair) ======
% Blue + Maroon are both from the FPGA_colors baseline and separate cleanly.
col_potts   = [0.0000 0.4470 0.7410];  mk_potts = 'o';   % blue + circle
col_metis   = [0.6350 0.0780 0.1840];  mk_metis = 's';   % maroon + square

% Face tint
face_alpha = 0.4;
tint = @(c,a) (1-a)*[1 1 1] + a*c;

% Symmetric log-space padding (percent)
y_buffer_pct  = 8;
x_buffer_pct  = 6;

% Fit toggle (solid line, baseline style)
show_mcs_fits = true;

% Require at least this many points for fit
min_fit_pts = 3;

% Y ticks: decades only (optional decimation)
tick_skip_energy = 1;

fprintf('=========== UCSB FPGA Potts vs Metis @ %.2f MHz | L=%d (%d p-bits) ==========\n', ...
        freq_MHz, instance_size, num_pbits);

%% ==================== LOAD FROM EXPORT IF PRESENT ====================
if use_cached_if_any && exist(export_mat,'file')
    S = load(export_mat);
    if isfield(S,'UCSB_PM')
        UCSB_PM = S.UCSB_PM;
        fprintf('Loaded cached export: %s\n', export_mat);
    else
        warning('Export file found but missing UCSB_PM struct. Will reprocess from files.');
        clear S UCSB_PM;
    end
end

%% ==================== PROCESS FROM FILES IF NEEDED ====================
if ~exist('UCSB_PM','var')
    fprintf('No valid cache. Processing from files...\n');

    % --------- Ground-energy table with EA fallback ---------
    groundFileName   = sprintf(ucsb_ground_energy_file_pattern, instance_size);
    maxInst          = max(instance_range);
    if isfile(groundFileName)
        groundEnergyData = load(groundFileName);  % [instanceID, energy]
        if size(groundEnergyData,1) < maxInst+1
            padN = (maxInst+1) - size(groundEnergyData,1);
            pad_ids = (size(groundEnergyData,1)):(size(groundEnergyData,1)+padN-1);
            pad = [pad_ids(:), EA_energy_per_spin * num_pbits * ones(padN,1)];
            groundEnergyData = [groundEnergyData; pad];
        end
    else
        fprintf('Ground energy file NOT found. Using EA fallback and creating in-memory table.\n');
        ids = (0:maxInst)';  en = EA_energy_per_spin * num_pbits * ones(maxInst+1,1);
        groundEnergyData = [ids, en];
    end

    num_pts = numel(fpga_sweep_values);
    inst_mean_potts = NaN(numel(instance_range), num_pts);
    inst_mean_metis = NaN(numel(instance_range), num_pts);

    %% --------- POTTS PROCESSING ---------
    fprintf('\n---- Processing UCSB FPGA (Potts) @ %.2f MHz ----\n', freq_MHz);
    for inst_idx = 1:numel(instance_range)
        instanceID = instance_range(inst_idx);
        gE         = groundEnergyData(instanceID+1, 2);
        inst_dir   = sprintf(fpga_potts_root_fmt, instance_size, freq_MHz, instanceID);
        fprintf('Potts: Instance %03d (initial ground=%.6f) | %s\n', instanceID, gE, inst_dir);

        for i = 1:num_pts
            sweeps = fpga_sweep_values(i);
            runwise = NaN(runs_per_instance, 1);

            for runID = 1:runs_per_instance
                f = sprintf('%sbest_energy_instance_%03d_sweeps_%d_run_%d.mat', ...
                            inst_dir, instanceID, sweeps, runID);
                if isfile(f)
                    D = load(f, 'BestEn');
                    res_per_pbit = (D.BestEn - gE)/num_pbits;
                    fprintf('  Potts  inst=%03d  run=%2d  sweeps=%-9d  E=%.6f  G=%.6f  rho=%.9f\n', ...
                            instanceID, runID, sweeps, D.BestEn, gE, res_per_pbit);

                    if D.BestEn < gE
                        fprintf('    [Potts] Found better ground: %.6f < %.6f. Updating table.\n', D.BestEn, gE);
                        gE = D.BestEn;
                        groundEnergyData(instanceID+1, 2) = D.BestEn;
                        fileID = fopen(groundFileName, 'w');
                        if fileID ~= -1
                            for j = 1:size(groundEnergyData, 1)
                                fprintf(fileID, '%d %.1f\n', groundEnergyData(j, 1), groundEnergyData(j, 2));
                            end
                            fclose(fileID);
                        end
                    end
                    runwise(runID) = (D.BestEn - gE) / num_pbits;
                else
                    fprintf('  Missing Potts file: %s\n', f);
                end
            end
            vr = runwise(~isnan(runwise));
            if ~isempty(vr), inst_mean_potts(inst_idx, i) = mean(vr); end
        end
    end

    %% --------- METIS PROCESSING ---------
    fprintf('\n---- Processing UCSB FPGA (Metis) @ %.2f MHz ----\n', freq_MHz);
    for inst_idx = 1:numel(instance_range)
        instanceID = instance_range(inst_idx);
        gE         = groundEnergyData(instanceID+1, 2);
        inst_dir   = sprintf(fpga_metis_root_fmt, instance_size, freq_MHz, instanceID);
        fprintf('Metis: Instance %03d (initial ground=%.6f) | %s\n', instanceID, gE, inst_dir);

        for i = 1:num_pts
            sweeps = fpga_sweep_values(i);
            runwise = NaN(runs_per_instance, 1);

            for runID = 1:runs_per_instance
                f = sprintf('%sbest_energy_instance_%03d_sweeps_%d_run_%d.mat', ...
                            inst_dir, instanceID, sweeps, runID);
                if isfile(f)
                    D = load(f, 'BestEn');
                    res_per_pbit = (D.BestEn - gE)/num_pbits;
                    fprintf('  Metis  inst=%03d  run=%2d  sweeps=%-9d  E=%.6f  G=%.6f  rho=%.9f\n', ...
                            instanceID, runID, sweeps, D.BestEn, gE, res_per_pbit);

                    if D.BestEn < gE
                        fprintf('    [Metis] Found better ground: %.6f < %.6f. Updating table.\n', D.BestEn, gE);
                        gE = D.BestEn;
                        groundEnergyData(instanceID+1, 2) = D.BestEn;
                        fileID = fopen(groundFileName, 'w');
                        if fileID ~= -1
                            for j = 1:size(groundEnergyData, 1)
                                fprintf(fileID, '%d %.1f\n', groundEnergyData(j, 1), groundEnergyData(j, 2));
                            end
                            fclose(fileID);
                        end
                    end
                    runwise(runID) = (D.BestEn - gE) / num_pbits;
                else
                    fprintf('  Missing Metis file: %s\n', f);
                end
            end
            vr = runwise(~isnan(runwise));
            if ~isempty(vr), inst_mean_metis(inst_idx, i) = mean(vr); end
        end
    end

    %% --------- Aggregate across instances (means + 95% CI) ---------
    POTTS_y = NaN(1,num_pts); POTTS_lo = POTTS_y; POTTS_hi = POTTS_y;
    for i = 1:num_pts
        vals = inst_mean_potts(~isnan(inst_mean_potts(:,i)), i);
        if ~isempty(vals)
            if numel(vals) < 2
                POTTS_y(i) = mean(vals); POTTS_lo(i)=POTTS_y(i); POTTS_hi(i)=POTTS_y(i);
            else
                POTTS_y(i) = mean(vals);
                ci = bootci(1000, {@mean, vals}, 'alpha', 1-confidence_level);
                POTTS_lo(i) = ci(1); POTTS_hi(i) = ci(2);
            end
        end
    end

    METIS_y = NaN(1,num_pts); METIS_lo = METIS_y; METIS_hi = METIS_y;
    for i = 1:num_pts
        vals = inst_mean_metis(~isnan(inst_mean_metis(:,i)), i);
        if ~isempty(vals)
            if numel(vals) < 2
                METIS_y(i) = mean(vals); METIS_lo(i)=METIS_y(i); METIS_hi(i)=METIS_y(i);
            else
                METIS_y(i) = mean(vals);
                ci = bootci(1000, {@mean, vals}, 'alpha', 1-confidence_level);
                METIS_lo(i) = ci(1); METIS_hi(i) = ci(2);
            end
        end
    end

    UCSB_PM = struct( ...
        'instance_size', instance_size, ...
        'num_pbits', num_pbits, ...
        'freq_MHz', freq_MHz, ...
        'Potts', struct('x', fpga_sweep_values, 'y', POTTS_y, 'y_lower', POTTS_lo, 'y_upper', POTTS_hi), ...
        'Metis', struct('x', fpga_sweep_values, 'y', METIS_y, 'y_lower', METIS_lo, 'y_upper', METIS_hi) ...
    );

    save(export_mat, 'UCSB_PM');
    fprintf('Saved export: %s\n', export_mat);
end

%% ==================== PLOT (Residual energy vs MCS) ====================
figure('Color','w'); set(gcf,'Position',[100,100,980,700]); hold on;
ax = gca;

legendHandles = []; legendEntries = {};

potts_plotted = false;
if isfield(UCSB_PM,'Potts') && isfield(UCSB_PM.Potts,'y') && any(isfinite(UCSB_PM.Potts.y))
    h = errorbar(UCSB_PM.Potts.x, UCSB_PM.Potts.y, ...
                 UCSB_PM.Potts.y - UCSB_PM.Potts.y_lower, ...
                 UCSB_PM.Potts.y_upper - UCSB_PM.Potts.y, ...
                 'LineStyle','none','Marker',mk_potts, ...
                 'LineWidth', line_width, 'MarkerSize', marker_size, ...
                 'Color', col_potts, ...
                 'MarkerFaceColor', tint(col_potts,face_alpha), ...
                 'MarkerEdgeColor', col_potts);
    if isprop(h,'CapSize'), h.CapSize = cap_size; end
    legendHandles = [legendHandles, h];
    legendEntries{end+1} = sprintf('%.2f MHz, Potts', UCSB_PM.freq_MHz);
    potts_plotted = true;
end

metis_plotted = false;
if isfield(UCSB_PM,'Metis') && isfield(UCSB_PM.Metis,'y') && any(isfinite(UCSB_PM.Metis.y))
    h = errorbar(UCSB_PM.Metis.x, UCSB_PM.Metis.y, ...
                 UCSB_PM.Metis.y - UCSB_PM.Metis.y_lower, ...
                 UCSB_PM.Metis.y_upper - UCSB_PM.Metis.y, ...
                 'LineStyle','none','Marker',mk_metis, ...
                 'LineWidth', line_width, 'MarkerSize', marker_size, ...
                 'Color', col_metis, ...
                 'MarkerFaceColor', tint(col_metis,face_alpha), ...
                 'MarkerEdgeColor', col_metis);
    if isprop(h,'CapSize'), h.CapSize = cap_size; end
    legendHandles = [legendHandles, h];
    legendEntries{end+1} = sprintf('%.2f MHz, METIS', UCSB_PM.freq_MHz);
    metis_plotted = true;
end

set(ax, 'XScale','log', 'YScale','log', ...
        'FontSize',font_size, 'FontWeight','bold', ...
        'FontName','Arial', 'LineWidth',1.0);
ax.XMinorTick = 'on';
ax.YMinorTick = 'on';

xlabel('Number of sweeps', 'FontSize', font_size, 'FontWeight','bold');
ylabel('Residual energy, \rho_E^f',  'FontSize', font_size, 'FontWeight','bold');

legend(legendHandles, legendEntries, 'Location','best', ...
       'FontSize',legend_fs, 'FontWeight','bold', 'Box','off');

grid on; box on;
xtickangle(0);

%% ---- Power-law fits (solid lines; baseline style; no legend entries) ----
if show_mcs_fits
    fprintf('\n=== Power-law fits on MCS plot (rho_E^f ~ A * sweeps^b) ===\n');

    if potts_plotted
        [A,b,mask_fit,ok] = best_powerlaw_fit(UCSB_PM.Potts.x(:), UCSB_PM.Potts.y(:), min_fit_pts);
        if ok
            fprintf('%-18s : b = %.4f\n', 'Potts', b);
            xfit = UCSB_PM.Potts.x(mask_fit); xfit = xfit(isfinite(xfit) & xfit>0);
            if numel(xfit) >= 2
                tx = logspace(log10(min(xfit)), log10(max(xfit)), 200);
                ty = A .* (tx .^ b);
                plot(ax, tx, ty, '-', 'Color', col_potts, 'LineWidth', 2, 'HandleVisibility','off');
            end
        else
            fprintf('%-18s : (no valid fit)\n', 'Potts');
        end
    end

    if metis_plotted
        [A,b,mask_fit,ok] = best_powerlaw_fit(UCSB_PM.Metis.x(:), UCSB_PM.Metis.y(:), min_fit_pts);
        if ok
            fprintf('%-18s : b = %.4f\n', 'METIS', b);
            xfit = UCSB_PM.Metis.x(mask_fit); xfit = xfit(isfinite(xfit) & xfit>0);
            if numel(xfit) >= 2
                tx = logspace(log10(min(xfit)), log10(max(xfit)), 200);
                ty = A .* (tx .^ b);
                plot(ax, tx, ty, '-', 'Color', col_metis, 'LineWidth', 2, 'HandleVisibility','off');
            end
        else
            fprintf('%-18s : (no valid fit)\n', 'METIS');
        end
    end

    fprintf('\n');
end

%% ---- Symmetric LOG-SPACE X padding from finite plotted data ----
x_all = [];
if potts_plotted
    m = isfinite(UCSB_PM.Potts.x) & UCSB_PM.Potts.x>0 & isfinite(UCSB_PM.Potts.y) & UCSB_PM.Potts.y>0;
    x_all = [x_all, UCSB_PM.Potts.x(m)];
end
if metis_plotted
    m = isfinite(UCSB_PM.Metis.x) & UCSB_PM.Metis.x>0 & isfinite(UCSB_PM.Metis.y) & UCSB_PM.Metis.y>0;
    x_all = [x_all, UCSB_PM.Metis.x(m)];
end
x_all = x_all(isfinite(x_all) & x_all>0);
if ~isempty(x_all)
    xmin = min(x_all); xmax = max(x_all);
    Lx0 = log10(xmin); Lx1 = log10(xmax); dLx = Lx1 - Lx0;
    pad = dLx*(x_buffer_pct/100);
    xlim([10^(Lx0-pad), 10^(Lx1+pad)]);
end

%% ---- Symmetric LOG-SPACE Y padding from finite plotted data ----
y_all = [];
if potts_plotted
    m = isfinite(UCSB_PM.Potts.y) & UCSB_PM.Potts.y>0;
    y_all = [y_all, UCSB_PM.Potts.y(m)];
    y_all = [y_all, UCSB_PM.Potts.y_lower(m)];
    y_all = [y_all, UCSB_PM.Potts.y_upper(m)];
end
if metis_plotted
    m = isfinite(UCSB_PM.Metis.y) & UCSB_PM.Metis.y>0;
    y_all = [y_all, UCSB_PM.Metis.y(m)];
    y_all = [y_all, UCSB_PM.Metis.y_lower(m)];
    y_all = [y_all, UCSB_PM.Metis.y_upper(m)];
end
y_all = y_all(isfinite(y_all) & y_all>0);
if ~isempty(y_all)
    ymin = min(y_all); ymax = max(y_all);
    Ly0 = log10(ymin); Ly1 = log10(ymax); dLy = Ly1 - Ly0;
    pad = dLy*(y_buffer_pct/100);
    ylim([10^(Ly0-pad), 10^(Ly1+pad)]);
end

%% ---- X ticks: the sweep grid, but only those inside padded xlim ----
xl = xlim(ax);
xt = fpga_sweep_values(:).';
xt = xt(xt>=xl(1) & xt<=xl(2));
if ~isempty(xt), xticks(xt); end

%% ---- Y ticks: decades only, within padded ylim ----
yt = decade_ticks_from_limits(ylim(ax));
if ~isempty(yt)
    if tick_skip_energy > 1
        yt = yt(1:tick_skip_energy:end);
    end
    set(ax,'YTick',yt);
end

orient(gcf, 'landscape');
print(gcf, 'FigS7.pdf', '-dpdf', '-bestfit');

fprintf('Plot saved. Done.\n');

%% =================== Helpers ===================
function ticks = decade_ticks_from_limits(lim)
    lim = lim(:).';
    if numel(lim) ~= 2, ticks = []; return; end
    if ~all(isfinite(lim)) || any(lim <= 0), ticks = []; return; end
    lo = min(lim); hi = max(lim);
    p0 = ceil(log10(lo));
    p1 = floor(log10(hi));
    if p1 < p0
        ticks = [];
    else
        ticks = 10.^(p0:p1);
    end
end

function [Ak,bk,mask_best,ok] = best_powerlaw_fit(x, y, min_pts)
    ok = false; Ak = NaN; bk = NaN;
    if nargin < 3, min_pts = 3; end
    x = x(:); y = y(:);
    mask_valid = isfinite(x) & x>0 & isfinite(y) & y>0;
    mask_best  = false(size(x));
    if nnz(mask_valid) < min_pts, return; end
    xv = x(mask_valid); yv = y(mask_valid);
    Lx = log10(xv); Ly = log10(yv);
    p  = polyfit(Lx, Ly, 1);
    bk = p(1); Ak = 10^(p(2));
    if ~(isfinite(bk) && bk < 0), Ak = NaN; bk = NaN; return; end
    mask_best(mask_valid) = true;
    ok = true;
end
