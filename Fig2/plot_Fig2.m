% =====================================================================
% plot_Fig2.m  -  Fig. 2b and Fig. 2c: final residual energy versus p-bit frequency and versus eta = f_comm / f_p-bit (DSIM-1, L = 37).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_Fig2
% =====================================================================
%% Residual vs p-bit Frequency (MHz) — COMM legend by frequency (int units, kHz if <1 MHz),
%  Baseline ref @ 1e6 sweeps: SWITCHABLE between Siemens-LFSR or GPU
%
% ratios now use EXACT frequencies (no rounding artifacts like 625).
%      ROUNDED frequencies are used ONLY for folder-name lookup.

clc; clearvars; close all; rng(1234);

%% ======= KNOBS (match the generation) =======
instance_size               = 37;
instance_range              = 0:9;
runs_per_instance           = 10;
partitionTool               = 'potts';

% --- P-bit clocks (same divider rule as the generator) ---
pbit_original_freq_Hz       = 50e6;
divider_factor_values       = [0, 1, 2, 3, 4, 6, 8, 10, 14, 18, 25, 36, 50, 75, 110, 160, 250];

% --- COMM clocks: original is 100 MHz; rule same as p-bits ---
comm_original_freq_Hz       = 100e6;
comm_divider_factor_values  = [0, 1, 5, 20, 50, 100, 200, 400, 1000, 5000, 10000, 50000];

% --- X-axis tick density controls (SEPARATE) ---
tick_skip_freq    = 3;            % FIG 1 p-bit freq ticks: keep every Nth
tick_skip_ratio   = 2;            % FIG 2 ratio ticks: keep every Nth decade
force_xticks_freq = [50];         % always show 50 MHz

% --- Minor tick controls ---
use_minor_ticks_x = false;        % turn log minor ticks on/off (both figs)
use_minor_ticks_y = false;

% Paths
outputRoot         = sprintf('./Results_Energy_FPGA_%s_32bit_DividerSweep/', partitionTool);
ground_energy_file = sprintf('./data/ground_energy_L%d.txt', instance_size);
export_mat         = sprintf('./data/residual_energy_L%d.mat', instance_size);

EA_energy_per_spin = -1.787;
confidence_level   = 0.95;

%% ======= BASELINE SWITCH (REF @ 1e6) =======
% Options: 'siemens' or 'gpu'
baseline_ref = 'gpu';

% Optional: force baseline line color explicitly. Leave [] to auto-use standard.
baseline_line_color = [];

%% ======= PLOT SETTINGS =======
font_size          = 24;
legend_fs          = 18;
marker_size        = 9;      % standard-sized markers
line_width         = 1.5;    % errorbar whisker thickness
cap_size           = 3;      % explicit, baseline

baseline_line_width = 1.8;   % horizontal baseline line width
ref_line_width      = 2.0;

% filled/tinted marker style
face_alpha = 0.40;
tint = @(c,a) (1-a)*[1 1 1] + a*c;

x_buffer_pct = 6;

markers = {'o','s','d','^','v','>','<','p','h','x','+'};  % rotated across series

%% ======= COLORS (GPU + Siemens MUST MATCH THE OTHER BASELINES) =======
% GPU: orange
col_gpu_legacy          = [0.8500 0.3250 0.0980];

% Siemens: LFSR bright green, Xoshiro dark teal (kept here for consistency)
col_siemens_lfsr_legacy = [0.00 0.60 0.20];
col_siemens_xoshiro_legacy = [0.10 0.40 0.80];

% Vertical marker/reference line (keep the light blue)
vert_ref_color  = [0.3010 0.7450 0.9330];

% ---- eta label string (use in FIG 2 axis label) ----
eta_title = '\eta = f_{comm} / f_{p-bit}';

fprintf('================= START: Residual vs p-bit Frequency (L=%d) =================\n', instance_size);
t0 = tic;
num_pbits = instance_size^3;

%% ======= Ground-energy table (EA fallback compatible) =======
maxInst = max(instance_range);
if isfile(ground_energy_file)
    GE = load(ground_energy_file);                   % [id, energy]
    if size(GE,1) < maxInst+1
        padN   = (maxInst+1) - size(GE,1);
        pad_id = (size(GE,1)):(size(GE,1)+padN-1);
        pad    = [pad_id(:), EA_energy_per_spin*num_pbits*ones(padN,1)];
        GE     = [GE; pad];
    end
else
    fprintf('Ground file not found. Using EA fallback table (not saved yet).\n');
    ids = (0:maxInst)';  en = EA_energy_per_spin*num_pbits * ones(maxInst+1,1);
    GE  = [ids, en];
end

%% ======= Build p-bit & comm frequencies from the *same divider rule* =======
% Rule: divider==0 => f = f_original; else f = f_original / (2*divider)

% --- p-bit: EXACT for math, ROUNDED (2 dp) ONLY for folder naming ---
pbit_freqs_MHz_exact  = zeros(size(divider_factor_values));
pbit_freqs_MHz_folder = zeros(size(divider_factor_values));
for ii = 1:numel(divider_factor_values)
    dv = divider_factor_values(ii);
    if dv == 0
        f = pbit_original_freq_Hz;
    else
        f = pbit_original_freq_Hz / (2 * dv);
    end
    pbit_freqs_MHz_exact(ii)  = f/1e6;          % exact
    pbit_freqs_MHz_folder(ii) = round(f/1e6,2); % folder label only
end

% --- comm: EXACT for math; label formatting handled separately ---
comm_freqs_MHz_exact = zeros(size(comm_divider_factor_values));
for jj = 1:numel(comm_divider_factor_values)
    dv = comm_divider_factor_values(jj);
    if dv == 0
        f = comm_original_freq_Hz;
    else
        f = comm_original_freq_Hz / (2 * dv);
    end
    comm_freqs_MHz_exact(jj) = f/1e6;  % exact
end

% Marker frequency in MHz and corresponding ratio (for vertical lines)
marker_freq_MHz = 0.3283;
marker_ratio    = (comm_original_freq_Hz/1e6) / marker_freq_MHz;   % = 100 / 0.3283 here

%% ======= Accumulate residuals per (commDiv, p-bit divider) =======
% store rows as: [pbitDiv, pbitFreqExact_MHz, instanceID, residual]
fig2_data_file = './data/final_residual_energy_L37.mat';   % plot data of Fig. 2b,c (mean and 95% CI of the raw runs)
use_fig2_data  = isfile(fig2_data_file);
if ~use_fig2_data
AllSeries = cell(1, numel(comm_divider_factor_values));
all_freqs_seen = NaN(1, numel(comm_divider_factor_values) * numel(divider_factor_values));
seen_count = 0;

for c = 1:numel(comm_divider_factor_values)
    commDiv = comm_divider_factor_values(c);

    rows_cell = cell(1, 10000);
    row_count = 0;

    for fidx = 1:numel(divider_factor_values)
        pbitDiv    = divider_factor_values(fidx);
        freq_exact = pbit_freqs_MHz_exact(fidx);
        freq_fold  = pbit_freqs_MHz_folder(fidx);

        freqFolder = fullfile(outputRoot, ...
            sprintf('L%d_commDiv_%d', instance_size, commDiv), ...
            sprintf('L%d_%0.2fM', instance_size, freq_fold));

        if ~exist(freqFolder, 'dir')
            fprintf('MISSING FREQ FOLDER: %s\n', freqFolder);
            continue;
        end

        seen_count = seen_count + 1;
        all_freqs_seen(seen_count) = freq_exact;

        for instanceID = instance_range
            instDir = fullfile(freqFolder, sprintf('instance_%03d', instanceID));
            if ~exist(instDir, 'dir')
                fprintf('  MISSING INSTANCE FOLDER: %s\n', instDir);
                continue;
            end

            patt1 = sprintf('best_energy_instance_%03d_sweeps_*_run_*_commDiv_%d_divider_%d.mat', ...
                            instanceID, commDiv, pbitDiv);
            patt2 = sprintf('best_energy_instance_*_run_*_commDiv_%d_divider_%d.mat', ...
                            commDiv, pbitDiv);

            runFiles = dir(fullfile(instDir, patt1));
            if isempty(runFiles)
                runFiles = dir(fullfile(instDir, patt2));
            end
            if isempty(runFiles)
                fprintf('    NO RUN FILES: %s/{%s OR %s}\n', instDir, patt1, patt2);
                continue;
            end

            gE = GE(instanceID+1, 2);
            res_run = NaN(min(runs_per_instance, numel(runFiles)), 1);
            rc = 0;

            for r = 1:numel(runFiles)
                S = load(fullfile(runFiles(r).folder, runFiles(r).name));
                if ~isfield(S,'BestEn')
                    continue;
                end
                Ebest = double(S.BestEn);

                if Ebest < gE
                    fprintf('    BETTER GROUND FOUND: comm=%.9f MHz, pbit=%.9f MHz (div=%d), inst %03d: %.6f < %.6f\n', ...
                        comm_freqs_MHz_exact(c), freq_exact, pbitDiv, instanceID, Ebest, gE);
                    gE = Ebest;
                    GE(instanceID+1, 2) = Ebest;
                    if isfile(ground_energy_file)
                        fid = fopen(ground_energy_file,'w');
                        for ii2 = 1:size(GE,1)
                            fprintf(fid, '%d %.1f\n', GE(ii2,1), GE(ii2,2));
                        end
                        fclose(fid);
                    end
                end

                rc = rc + 1;
                res_run(rc) = (Ebest - gE)/num_pbits;
                if rc >= runs_per_instance
                    break;
                end
            end

            valid = res_run(~isnan(res_run));
            if ~isempty(valid)
                row_count = row_count + 1;
                rows_cell{row_count} = [pbitDiv, freq_exact, instanceID, mean(valid)];
            end
        end
    end

    if row_count == 0
        AllSeries{c} = [];
    else
        AllSeries{c} = vertcat(rows_cell{1:row_count});
    end
end

all_freqs_seen = all_freqs_seen(1:seen_count);

%% ======= Reduce per comm: mean & CI across instances at each p-bit divider =======
Series = struct('commHz', cell(1,numel(comm_divider_factor_values)), ...
                'commLabel', [], 'freq', [], 'mean', [], 'ci_lo', [], 'ci_hi', []);

for c = 1:numel(comm_divider_factor_values)
    rows = AllSeries{c};
    Series(c).commHz    = comm_freqs_MHz_exact(c)*1e6;
    Series(c).commLabel = fmt_comm_label(comm_freqs_MHz_exact(c));  % label only

    if isempty(rows)
        Series(c).freq = []; Series(c).mean = []; Series(c).ci_lo = []; Series(c).ci_hi = [];
        continue;
    end

    divUnique = unique(rows(:,1), 'sorted');   % integer divs
    fExact    = NaN(size(divUnique));          % exact freqs aligned with divUnique

    m  = NaN(size(divUnique));
    lo = NaN(size(divUnique));
    hi = NaN(size(divUnique));

    for i = 1:numel(divUnique)
        dv = divUnique(i);
        idx = find(divider_factor_values == dv, 1);
        fExact(i) = pbit_freqs_MHz_exact(idx);

        mask = (rows(:,1) == dv);
        vals = rows(mask, 4); vals = vals(~isnan(vals));
        if isempty(vals)
            m(i)=NaN; lo(i)=NaN; hi(i)=NaN;
        elseif isscalar(vals)
            m(i)=vals; lo(i)=vals; hi(i)=vals;
        else
            m(i)=mean(vals);
            try
                ci = bootci(1000, {@mean, vals}, 'alpha', 1-confidence_level);
                lo(i)=ci(1); hi(i)=ci(2);
            catch
                s = std(vals); n = numel(vals); d = 1.96*s/sqrt(n);
                lo(i)=m(i)-d; hi(i)=m(i)+d;
            end
        end
    end

    Series(c).freq  = fExact;
    Series(c).mean  = m;
    Series(c).ci_lo = lo;
    Series(c).ci_hi = hi;
end

else
    load(fig2_data_file, 'Series', 'all_freqs_seen');
end

%% ======= Load EXPORT MAT (Siemens + GPU @ 1e6 sweeps) =======
siemens_mu = NaN;
gpu_mu     = NaN;
try
    W  = load(export_mat);

    % Siemens LFSR @ 1e6
    if isfield(W,'WallclockInputs') && isfield(W.WallclockInputs,'Siemens') && ...
       isfield(W.WallclockInputs.Siemens,'LFSR') && isfield(W.WallclockInputs.Siemens.LFSR,'means') && ...
       isfield(W.WallclockInputs,'sweep_values')

        sv = W.WallclockInputs.sweep_values;
        mu = W.WallclockInputs.Siemens.LFSR.means(sv == 1e6);
        if ~isempty(mu) && isfinite(mu)
            siemens_mu = mu;
        end
    end

    % GPU @ 1e6 (UCSB)
    if isfield(W,'WallclockInputs') && isfield(W.WallclockInputs,'UCSB') && ...
       isfield(W.WallclockInputs.UCSB,'GPU_y') && isfield(W.WallclockInputs.UCSB,'GPU_x')

        xg = W.WallclockInputs.UCSB.GPU_x(:);
        yg = W.WallclockInputs.UCSB.GPU_y(:);
        mu = yg(xg == 1e6);
        if ~isempty(mu) && isfinite(mu)
            gpu_mu = mu;
        end
    elseif isfield(W,'WallclockInputs') && isfield(W.WallclockInputs,'UCSB') && ...
           isfield(W.WallclockInputs.UCSB,'GPU') && isfield(W.WallclockInputs.UCSB.GPU,'x') && isfield(W.WallclockInputs.UCSB.GPU,'y')
        xg = W.WallclockInputs.UCSB.GPU.x(:);
        yg = W.WallclockInputs.UCSB.GPU.y(:);
        mu = yg(xg == 1e6);
        if ~isempty(mu) && isfinite(mu)
            gpu_mu = mu;
        end
    end
catch
end

%% ======= Choose baseline (switchable) with colors =======
baseline_mu = NaN;
baseline_name = '';
if strcmpi(baseline_ref,'siemens')
    baseline_mu = siemens_mu;
    baseline_name = 'Siemens LFSR @ 1e6';
    if isempty(baseline_line_color)
        baseline_line_color = col_siemens_lfsr_legacy;   % Siemens color
    end
elseif strcmpi(baseline_ref,'gpu')
    baseline_mu = gpu_mu;
    baseline_name = 'GPU @ 1e6';
    if isempty(baseline_line_color)
        baseline_line_color = col_gpu_legacy;            % GPU color
    end
else
    error('baseline_ref must be ''siemens'' or ''gpu''.');
end
if ~isfinite(baseline_mu)
    fprintf('WARNING: requested baseline "%s" not available (NaN). Baseline line will be omitted.\n', baseline_ref);
end

%% ======= Build x-ticks (log-order) with skip control (FIG 1) =======
master_freqs = unique(all_freqs_seen);
if isempty(master_freqs)
    error('No data found. Check the divider lists and the data paths.');
end
[~, order_log] = sort(log(master_freqs));
master_freqs = master_freqs(order_log);

pick        = 1:tick_skip_freq:numel(master_freqs);
must_keep   = [1, numel(master_freqs)];
idx_all     = unique([pick, must_keep]);
xtick_vals  = unique([master_freqs(idx_all), force_xticks_freq]);
xtick_vals  = xtick_vals(xtick_vals>0);
xtick_labs  = arrayfun(@(x) sprintf('%g', round(x, 2)), xtick_vals, 'UniformOutput', false);

%% ======= Color map (muted, print-friendly) =======
valid_idx = find(arrayfun(@(s) ~isempty(s.freq), Series));
nSeries   = numel(valid_idx);
cmap = nature_cmap(max(nSeries,1));

plot_idx_map = zeros(1,numel(Series));
k = 0;
for c = 1:numel(Series)
    if ~isempty(Series(c).freq)
        k = k + 1;
        plot_idx_map(c) = k;
    end
end

%% ======= FULL LEGEND: include all series with data =======
legend_keep_mask = false(1,numel(Series));
for c = 1:numel(Series)
    if ~isempty(Series(c).freq)
        legend_keep_mask(c) = true;
    end
end

%% ======= FIGURE 1: Residual vs p-bit Frequency (MHz) =======
figure('Name','Residual vs p-bit Frequency','Color','w');
set(gcf,'Position',[80,80,1000,700]); hold on;

lh = gobjects(0); le = {};
for c = 1:numel(Series)
    if isempty(Series(c).freq)
        continue;
    end

    x  = Series(c).freq;
    y  = Series(c).mean;
    lo = Series(c).ci_lo;
    hi = Series(c).ci_hi;

    kk  = plot_idx_map(c);
    col = cmap(kk, :);
    mk  = markers{mod(kk-1,numel(markers))+1};

    h = errorbar(x, y, y - lo, hi - y, ...
        'LineStyle','none', 'Marker',mk, ...
        'LineWidth', line_width, ...
        'MarkerSize', marker_size, ...
        'Color', col, ...
        'MarkerEdgeColor', col, ...
        'MarkerFaceColor', tint(col,face_alpha), ...
        'HandleVisibility', ternary(legend_keep_mask(c),'on','off'));

    if isprop(h,'CapSize')
        h.CapSize = cap_size;
    end

    if legend_keep_mask(c)
        lh(end+1) = h;
        le{end+1} = Series(c).commLabel;
    end
end

% BASELINE horizontal line (switchable, color, no legend)
if isfinite(baseline_mu)
    yline(baseline_mu, '--', 'Color', baseline_line_color, ...
        'LineWidth', baseline_line_width, 'HandleVisibility','off');
end

% Vertical marker line at 0.3283 MHz (no legend)
h_band = xline(marker_freq_MHz, '-', 'Color', tint(vert_ref_color,0.55), ...
    'LineWidth', 4*ref_line_width, 'HandleVisibility','off');
uistack(h_band, 'bottom');
if isfinite(baseline_mu)
    text(21, 0.65*baseline_mu, 'GPU (exact)', 'HorizontalAlignment','center', ...
        'FontSize',font_size, 'FontWeight','bold', 'FontName','Arial');
end

set(gca, 'Xdir', 'reverse')
set(gca,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
xlabel('p-bit frequency, {\itf}_{p-bit} (MHz)','FontSize',font_size,'FontWeight','bold');
ylabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');

if ~isempty(lh)
    lgd_b = legend(lh, le, 'Location','north', ...
        'NumColumns',2, 'FontSize',legend_fs,'FontWeight','bold','Box','off');
    lgd_b.Title.String = '{\itf}_{comm}';
    drawnow; lgd_b.Position(1:2) = lgd_b.Position(1:2) + [0.10 0.02];   % right of centre, clear of the data
end

ax = gca;
grid on; box on;
set(gca,'FontName','Arial','LineWidth',1);
ax.XMinorTick = ternary(use_minor_ticks_x, 'on', 'off');
ax.YMinorTick = ternary(use_minor_ticks_y, 'on', 'off');
if isprop(ax,'GridAlpha'), ax.GridAlpha = 0.12; end
if isprop(ax,'MinorGridAlpha'), ax.MinorGridAlpha = 0.06; end

set(gca, 'XTick', xtick_vals, 'XTickLabel', xtick_labs);

% Y-limits from data (incl. baseline)
[y_floor, y_ceil] = y_decade_limits(Series, baseline_mu);
ylim([y_floor, y_ceil]);

% Symmetric log-space X padding
xmin = min(master_freqs); xmax = max(master_freqs);
L0 = log10(xmin); L1 = log10(xmax); dL = L1-L0; if dL==0, dL=1; end
xlim([10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);

xtickangle(0);
orient(gcf, 'landscape');
print(gcf, 'Fig2b.pdf', '-dpdf', '-bestfit');

%% ======= FIGURE 2: Residual vs (comm / p-bit) frequency ratio (eta) =======
all_ratios = [];
for c = 1:numel(Series)
    if isempty(Series(c).freq)
        continue;
    end
    ratios = (comm_freqs_MHz_exact(c) ./ Series(c).freq);   % EXACT/EXACT (no rounding artifacts)
    all_ratios = [all_ratios, ratios(:)'];
end
all_ratios = all_ratios(isfinite(all_ratios) & all_ratios>0);

if isempty(all_ratios)
    error('No ratio data to plot.');
end
rmin = min(all_ratios); rmax = max(all_ratios);
if rmin == rmax
    rmin = rmin/10;
    rmax = rmax*10;
end

k0 = floor(log10(rmin)); k1 = ceil(log10(rmax));
ks = k0:tick_skip_ratio:k1;
xtick_vals_r = 10.^ks;
xtick_labs_r = arrayfun(@(x) regexprep(sprintf('%.5f', x), '\.?0+$', ''), xtick_vals_r, 'UniformOutput', false);

figure('Name','Residual vs comm/p-bit ratio','Color','w');
set(gcf,'Position',[100,90,1000,700]); hold on;

lh2 = gobjects(0); le2 = {};
for c = 1:numel(Series)
    if isempty(Series(c).freq)
        continue;
    end

    x  = (comm_freqs_MHz_exact(c) ./ Series(c).freq);  % EXACT ratio
    y  = Series(c).mean;
    lo = Series(c).ci_lo;
    hi = Series(c).ci_hi;

    kk  = plot_idx_map(c);
    col = cmap(kk, :);
    mk  = markers{mod(kk-1,numel(markers))+1};

    h = errorbar(x, y, y - lo, hi - y, ...
        'LineStyle','none', 'Marker',mk, ...
        'LineWidth', line_width, ...
        'MarkerSize', marker_size, ...
        'Color', col, ...
        'MarkerEdgeColor', col, ...
        'MarkerFaceColor', tint(col,face_alpha), ...
        'HandleVisibility', ternary(legend_keep_mask(c),'on','off'));

    if isprop(h,'CapSize')
        h.CapSize = cap_size;
    end

    if legend_keep_mask(c)
        lh2(end+1) = h;
        le2{end+1} = Series(c).commLabel;
    end
end

% BASELINE horizontal line (switchable, color, no legend)
if isfinite(baseline_mu)
    yline(baseline_mu, '--', 'Color', baseline_line_color, ...
        'LineWidth', baseline_line_width, 'HandleVisibility','off');
end

% Vertical marker line at ratio = 100/0.3283 (no legend)
h_band = xline(marker_ratio, '-', 'Color', tint(vert_ref_color,0.55), ...
    'LineWidth', 4*ref_line_width, 'HandleVisibility','off');
uistack(h_band, 'bottom');
if isfinite(baseline_mu)
    text(6.5*rmin, 0.65*baseline_mu, 'GPU (exact)', 'HorizontalAlignment','center', ...
        'FontSize',font_size, 'FontWeight','bold', 'FontName','Arial');
    text(marker_ratio/30, 0.65*baseline_mu, {'optimal','ratio (universal)'}, 'HorizontalAlignment','center', ...
        'FontSize',font_size, 'FontWeight','bold', 'FontName','Arial');
end

set(gca,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
xlabel(eta_title,'FontSize',font_size,'FontWeight','bold','Interpreter','tex');
ylabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');

if ~isempty(lh2)
    lgd_c = legend(lh2, le2, 'Location','north', ...
        'NumColumns',2, 'FontSize',legend_fs,'FontWeight','bold','Box','off');
    lgd_c.Title.String = '{\itf}_{comm}';
end

ax = gca;
grid on; box on;
set(gca,'FontName','Arial','LineWidth',1);
ax.XMinorTick = ternary(use_minor_ticks_x, 'on', 'off');
ax.YMinorTick = ternary(use_minor_ticks_y, 'on', 'off');
if isprop(ax,'GridAlpha'), ax.GridAlpha = 0.12; end
if isprop(ax,'MinorGridAlpha'), ax.MinorGridAlpha = 0.06; end

xtick_labs_r{1} = ['      ' xtick_labs_r{1}];   % first label nudged right, clear of the y tick label
set(gca, 'XTick', xtick_vals_r, 'XTickLabel', xtick_labs_r);

[y_floor2, y_ceil2] = y_decade_limits(Series, baseline_mu);
ylim([y_floor2, y_ceil2]);

L0r = log10(rmin); L1r = log10(rmax); dLr = L1r-L0r; if dLr==0, dLr=1; end
xlim([10^(L0r - dLr*(x_buffer_pct/100)), 10^(L1r + dLr*(x_buffer_pct/100))]);

xtickangle(0);
orient(gcf,'landscape');
print(gcf, 'Fig2c.pdf', '-dpdf', '-bestfit');

fprintf('================= DONE (%.2f s) =================\n', toc(t0));
if isfinite(baseline_mu)
    fprintf('Baseline used: %s, residual @1e6 = %.6g\n', baseline_name, baseline_mu);
else
    fprintf('Baseline used: %s, BUT value not found.\n', baseline_name);
end

%% ======= Helpers =======

function s = fmt_comm_label(fMHz_exact)
    % Label: integer MHz if >=1 MHz, else integer kHz (pure display)
    if fMHz_exact >= 1
        s = sprintf('%d MHz', round(fMHz_exact));
    else
        s = sprintf('%d kHz', round(fMHz_exact*1000));
    end
end

function [y_floor, y_ceil] = y_decade_limits(Series, baseline_mu)
    y_low_all  = [];
    y_high_all = [];

    for c = 1:numel(Series)
        if isempty(Series(c).freq)
            continue;
        end
        y  = Series(c).mean;
        lo = Series(c).ci_lo;
        hi = Series(c).ci_hi;

        lb = y; ub = y;
        msk = isfinite(lo); lb(msk) = min(lb(msk), lo(msk));
        msk = isfinite(hi); ub(msk) = max(ub(msk), hi(msk));

        y_low_all  = [y_low_all,  lb(:)'];
        y_high_all = [y_high_all, ub(:)'];
    end

    if isfinite(baseline_mu)
        y_low_all  = [y_low_all,  baseline_mu];
        y_high_all = [y_high_all, baseline_mu];
    end

    y_low_all  = y_low_all(isfinite(y_low_all)  & (y_low_all  > 0));
    y_high_all = y_high_all(isfinite(y_high_all) & (y_high_all > 0));

    if isempty(y_low_all) || isempty(y_high_all)
        y_floor = 1e-3;
        y_ceil  = 1;
        return;
    end

    y_min = min(y_low_all);
    y_max = max(y_high_all);

    y_floor = 10.^floor(log10(y_min));
    y_ceil  = 10.^ceil( log10(y_max));
    if y_floor == y_ceil
        y_ceil = y_floor*10;
    end
end

function out = ternary(flag, a, b)
    if flag
        out = a;
    else
        out = b;
    end
end

function cmap = nature_cmap(n)
    % Muted, high-contrast, print-friendly continuous palette (Nature-ish)
    anchors = [ ...
        0.160 0.220 0.320;  % deep slate blue
        0.120 0.420 0.520;  % teal
        0.280 0.590 0.380;  % green
        0.700 0.690 0.300;  % olive
        0.880 0.560 0.220;  % orange
        0.780 0.320 0.260;  % red
        0.480 0.320 0.650]; % purple

    x  = linspace(0,1,size(anchors,1));
    xi = linspace(0,1,n);
    cmap = interp1(x, anchors, xi, 'pchip');

    hsv = rgb2hsv(cmap);
    hsv(:,2) = min(hsv(:,2), 0.70);
    hsv(:,3) = 0.92*hsv(:,3) + 0.08;
    cmap = hsv2rgb(hsv);

    cmap = max(min(cmap,1),0);
end
