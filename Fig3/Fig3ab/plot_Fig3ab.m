% =====================================================================
% plot_Fig3ab.m  -  Fig. 3a and Fig. 3b: DSIM-1 residual energy versus sweeps, and fitted exponent kappa_f versus eta with its inset (L = 37).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_Fig3ab
% =====================================================================
%% Residual Energy: MCS plot (Fig 1) + kappa_f vs ratio (Fig 4) + zoomed kappa_f (Fig 3)
%  DSIM-1 curves for every ratio, with the GPU reference
clc; clearvars; close all;
rng(1234)

%% =================== FIGURE GENERATION SWITCHES ===================
make_fig1 = true;   % Residual vs MCS
make_fig4 = true;   % kappa_f vs (f_comm / f_pbit) ratio (full)
make_fig3 = true;   % kappa_f vs ratio (zoom, ratio >= 2.5) for the inset

%% =================== USER SWITCHES ===================
plot_mcs = struct( ...
    'ucsb_fpga',        true, ...
    'ucsb_cpu',         false, ...
    'ucsb_gpu',         true, ...
    'siemens_lfsr',     false, ...
    'siemens_xoshiro',  false ...
    );

show_mcs_fits = true;   % power-law fits on FIGURE 1 (MCS plot)
print_fit_failure_reasons = true;

%% =================== FIT CONTROL ===================
fit_min_pts_mcs = 2;   % for bk on MCS curves

%% =================== TICK CONTROL ===================
tick_skip_energy = 1;   % DECADE ticks only; can decimate decades if desired

tick_skip_ratio   = 2;      % keep every Nth decade on FIG 4 x-axis
use_minor_ticks_x = false;
use_minor_ticks_y = false;

%% =================== CHOOSE WHICH FPGA RATIOS TO SHOW ===================
fpga_ratio_whitelist_mcs  = [];
fpga_ratio_whitelist_fig4 = [];

% Exclude these ratios everywhere (legend + plots)
fpga_ratio_blacklist = [2e-5 4e-5 8e-5];
ratio_tol = 1e-12;

%% =================== FIG 1 VISUAL "EASING" KNOBS ===================
fit_line_opacity = 0.4;        % 0->invisible, 1->opaque
fit_line_width   = 1.0;
fit_line_style   = '--';
push_fit_lines_to_back = true;

%% =================== FIG 3 (zoom figure) PARAMETERS ===================
fig3_ratio_min = 2.5;
fig3_ylim = [0.235 0.275];

fig3_label_font_size  = 44;
fig3_tick_font_size   = 44;
fig3_line_width       = 2.5;
fig3_marker_size      = 20;
fig3_ref_line_width   = 3.0;

%% =================== USER PARAMETERS ===================
instance_size = 37;
num_pbits = instance_size^3;
slope_inputs_file = sprintf('./data/residual_energy_vs_eta_L%d.mat', instance_size);

y_buffer_pct  = 20;
x_buffer_pct  = 10;

%% =================== HARD REQUIREMENTS ===================
% Fig 1 MUST plot up to 1e6 (always).
plot_sweep_whitelist = [1e2 1e3 1e4 1e5 1e6];

% GPU + Siemens fits MUST use data up to 1e7 (even though Fig 1 plots only to 1e6).
fit_max_sweeps_gpu_siemens = 1e7;

%% =================== STYLES ===================
font_size   = 24;
legend_fs   = 8;

marker_size = 12;
line_width  = 1.5;
cap_size    = 6;

% (canonical assignments)
col_gpu     = [0.85, 0.325, 0.098];   % (orange)
col_cpu2    = [0.25, 0.25, 0.25];

% Siemens colors
col_siemens_lfsr    = [0.00, 0.60, 0.20];
col_siemens_xoshiro = [0.10, 0.40, 0.80];

FPGA_colors = [ ...
    0.00 0.20 0.80; ...
    0.50 0.00 0.60; ...
    0.00 0.60 0.35; ...
    0.70 0.20 0.20; ...
    0.25 0.25 0.25; ...
    0.30 0.30 0.70; ...
    0.20 0.60 0.80];

marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
M = numel(marker_pool);
next_marker = @(k) marker_pool{mod(k-1, M)+1};

face_alpha = 0.4;
tint = @(c,a) (1-a)*[1 1 1] + a*c;

eta_title = '\eta = f_{comm} / f_{p-bit}';

% Will be overwritten by GPU fit (<=1e7) if GPU series exists and fits successfully.
kappa_gpu_inf = 0.2693;

anno_fs   = 20;
anno_col  = [0 0 0];
anno_wt   = 'bold';
anno_int  = 'tex';
label_gap_frac = 0.02;

marker_freq_MHz = 0.3283;
marker_ratio    = 100 / marker_freq_MHz;
vert_ref_color  = [0.3010 0.7450 0.9330];
ref_line_width  = 2.0;

%% =================== LOAD EXPORTED MAT ===================
if ~exist(slope_inputs_file,'file')
    error('Export MAT not found: %s', slope_inputs_file);
end
data = load(slope_inputs_file);
WI = data.WallclockInputs;

% ---- UCSB block ----
if ~isfield(WI,'UCSB')
    error('Export MAT missing WI.UCSB');
end
S  = WI.UCSB;

% ---- Siemens block (optional) ----
SI = struct();
if isfield(WI,'Siemens')
    SI = WI.Siemens;
elseif isfield(WI,'SIEMENS')
    SI = WI.SIEMENS;
end

% ---- Sweep grid ----
if isfield(WI,'fpga_sweep_values')
    sweep_values_full = WI.fpga_sweep_values;
elseif isfield(WI,'sweep_values')
    sweep_values_full = WI.sweep_values;
else
    error('No sweep grid in export.');
end
sweep_values_full = sweep_values_full(:);

% ---- Back-compat shims for UCSB ----
if ~isfield(S,'CPU') && isfield(S,'CPU_x')
    CPU.x = S.CPU_x; CPU.y = S.CPU_y;
    CPU.y_lower = S.CPU_y_lower; CPU.y_upper = S.CPU_y_upper;
    S.CPU = CPU;
end
if ~isfield(S,'GPU') && isfield(S,'GPU_x')
    GPU.x = S.GPU_x; GPU.y = S.GPU_y;
    GPU.y_lower = S.GPU_y_lower; GPU.y_upper = S.GPU_y_upper;
    S.GPU = GPU;
end
if ~isfield(S,'FPGA') && isfield(S,'FPGA_x')
    FPGA.x = S.FPGA_x; FPGA.ratios = []; FPGA.labels = {};
    S.FPGA = FPGA;
end

% ---- Siemens: normalize to x/y/y_lower/y_upper if present ----
% Export stores Siemens as:
% WI.Siemens.LFSR.means/ci_lower/ci_upper with x = WI.sweep_values
if ~isempty(fieldnames(SI))
    if isfield(SI,'LFSR') && isfield(SI.LFSR,'means')
        SI.LFSR.x = WI.sweep_values(:);
        SI.LFSR.y = SI.LFSR.means(:);
        SI.LFSR.y_lower = SI.LFSR.ci_lower(:);
        SI.LFSR.y_upper = SI.LFSR.ci_upper(:);
    end
    if isfield(SI,'Xoshiro') && isfield(SI.Xoshiro,'means')
        SI.Xoshiro.x = WI.sweep_values(:);
        SI.Xoshiro.y = SI.Xoshiro.means(:);
        SI.Xoshiro.y_lower = SI.Xoshiro.ci_lower(:);
        SI.Xoshiro.y_upper = SI.Xoshiro.ci_upper(:);
    end
end

% Keep FULL copies for fitting (GPU/Siemens up to 1e7)
S_full  = S;
SI_full = SI;

%% =================== APPLY PLOT-ONLY SWEEP LIMIT (Fig 1 points) ===================
% Fig 1 points MUST be limited to plot_sweep_whitelist (<=1e6).
sweep_values = sweep_values_full(ismember(sweep_values_full, plot_sweep_whitelist));

if isfield(S,'GPU') && all(isfield(S.GPU,{'x','y','y_lower','y_upper'}))
    m = ismember(S.GPU.x(:), plot_sweep_whitelist);
    S.GPU.x        = S.GPU.x(m);
    S.GPU.y        = S.GPU.y(m);
    S.GPU.y_lower  = S.GPU.y_lower(m);
    S.GPU.y_upper  = S.GPU.y_upper(m);
end

if isfield(S,'CPU') && all(isfield(S.CPU,{'x','y','y_lower','y_upper'}))
    m = ismember(S.CPU.x(:), plot_sweep_whitelist);
    S.CPU.x        = S.CPU.x(m);
    S.CPU.y        = S.CPU.y(m);
    S.CPU.y_lower  = S.CPU.y_lower(m);
    S.CPU.y_upper  = S.CPU.y_upper(m);
end

if isfield(S,'FPGA') && isfield(S.FPGA,'x')
    m = ismember(S.FPGA.x(:), plot_sweep_whitelist);
    S.FPGA.x = S.FPGA.x(m);

    fn = fieldnames(S.FPGA);
    for jj = 1:numel(fn)
        fna = fn{jj};
        if numel(fna) >= 2 && strcmp(fna(1:2),'r_') && isfield(S.FPGA.(fna),'y')
            S.FPGA.(fna).y        = S.FPGA.(fna).y(m);
            S.FPGA.(fna).y_lower  = S.FPGA.(fna).y_lower(m);
            S.FPGA.(fna).y_upper  = S.FPGA.(fna).y_upper(m);
        end
    end
end

if isfield(SI,'LFSR') && all(isfield(SI.LFSR,{'x','y','y_lower','y_upper'}))
    m = ismember(SI.LFSR.x(:), plot_sweep_whitelist);
    SI.LFSR.x = SI.LFSR.x(m); SI.LFSR.y = SI.LFSR.y(m);
    SI.LFSR.y_lower = SI.LFSR.y_lower(m); SI.LFSR.y_upper = SI.LFSR.y_upper(m);
end
if isfield(SI,'Xoshiro') && all(isfield(SI.Xoshiro,{'x','y','y_lower','y_upper'}))
    m = ismember(SI.Xoshiro.x(:), plot_sweep_whitelist);
    SI.Xoshiro.x = SI.Xoshiro.x(m); SI.Xoshiro.y = SI.Xoshiro.y(m);
    SI.Xoshiro.y_lower = SI.Xoshiro.y_lower(m); SI.Xoshiro.y_upper = SI.Xoshiro.y_upper(m);
end

%% =================== AVAILABLE FPGA RATIOS (force-add ratio 0 if present as field) ===================
all_fpga_ratios = [];
if isfield(S,'FPGA') && isfield(S.FPGA,'ratios') && ~isempty(S.FPGA.ratios)
    all_fpga_ratios = unique(sort(S.FPGA.ratios(:).'));
end

fld0 = ratio_field_name(0);
if isfield(S,'FPGA') && isfield(S.FPGA, fld0)
    if isempty(all_fpga_ratios) || ~any(abs(all_fpga_ratios - 0) <= ratio_tol)
        all_fpga_ratios = unique(sort([all_fpga_ratios(:).', 0]));
    end
end

% blacklist remove from universe
if ~isempty(fpga_ratio_blacklist) && ~isempty(all_fpga_ratios)
    keep = true(size(all_fpga_ratios));
    for r = fpga_ratio_blacklist(:).'
        keep = keep & ~(abs(all_fpga_ratios - r) <= ratio_tol);
    end
    all_fpga_ratios = all_fpga_ratios(keep);
end

if plot_mcs.ucsb_fpga && ~isempty(all_fpga_ratios)
    if isempty(fpga_ratio_whitelist_mcs)
        want_ratios_mcs = all_fpga_ratios;
    else
        want_ratios_mcs = [];
        for r = fpga_ratio_whitelist_mcs
            [dmin, idx] = min(abs(all_fpga_ratios - r));
            if dmin <= ratio_tol
                want_ratios_mcs(end+1) = all_fpga_ratios(idx);
            end
        end
        want_ratios_mcs = unique(want_ratios_mcs);
    end
else
    want_ratios_mcs = [];
end

if plot_mcs.ucsb_fpga && ~isempty(all_fpga_ratios)
    if isempty(fpga_ratio_whitelist_fig4)
        want_ratios_fig4 = all_fpga_ratios;
    else
        want_ratios_fig4 = [];
        for r = fpga_ratio_whitelist_fig4
            [dmin, idx] = min(abs(all_fpga_ratios - r));
            if dmin <= ratio_tol
                want_ratios_fig4(end+1) = all_fpga_ratios(idx);
            end
        end
        want_ratios_fig4 = unique(want_ratios_fig4);
    end
else
    want_ratios_fig4 = [];
end

ratio_to_style_idx = containers.Map('KeyType','char','ValueType','int32');
for i = 1:numel(all_fpga_ratios)
    ratio_to_style_idx(sprintf('%.12g', all_fpga_ratios(i))) = i;
end
get_fpga_style = @(r0) deal( ...
    next_marker( ratio_to_style_idx(sprintf('%.12g', r0)) ), ...
    FPGA_colors( mod(ratio_to_style_idx(sprintf('%.12g', r0))-1, size(FPGA_colors,1)) + 1, :) ...
    );

%% =================== MASTER ORDER ===================
master_keys   = {};
master_labels = {};

% --- FPGA ratios FIRST ---
for i = 1:numel(all_fpga_ratios)
    r0 = all_fpga_ratios(i);
    fld = ratio_field_name(r0);
    if isfield(S,'FPGA') && isfield(S.FPGA, fld)
        master_keys{end+1} = sprintf('fpga_r_%.12g', r0);
        if abs(r0) <= ratio_tol
            master_labels{end+1} = '0 (no comm)';
        else
            master_labels{end+1} = sprintf('%.6g', r0);
        end
    end
end

% --- CPU next ---
if isfield(S,'CPU') && all(isfield(S.CPU,{'x','y','y_lower','y_upper'}))
    master_keys{end+1}   = 'ucsb_cpu';
    master_labels{end+1} = 'CPU';
end

% --- GPU next ---
if isfield(S,'GPU') && all(isfield(S.GPU,{'x','y','y_lower','y_upper'}))
    master_keys{end+1}   = 'ucsb_gpu';
    master_labels{end+1} = '\infty (GPU, exact)';
end

% --- Siemens LAST ---
if isfield(SI,'LFSR') && all(isfield(SI.LFSR,{'x','y','y_lower','y_upper'}))
    master_keys{end+1}   = 'siemens_lfsr';
    master_labels{end+1} = 'Siemens (LFSR)';
end
if isfield(SI,'Xoshiro') && all(isfield(SI.Xoshiro,{'x','y','y_lower','y_upper'}))
    master_keys{end+1}   = 'siemens_xoshiro';
    master_labels{end+1} = 'Siemens (Xoshiro)';
end

%% ================================== FIGURE 1: MCS ==================================
ax_fig1 = [];
legendHandles1 = []; legendEntries1 = {};

% NOTE: we store BOTH plot arrays (<=1e6) and fit arrays (GPU/Siemens <=1e7).
mcs_series = struct('key',{},'ratio',{},'label',{}, ...
    'x',{},'y',{},'color',{},'marker',{}, ...
    'x_fit',{},'y_fit',{});

x_mcs_all = [];

if make_fig1
    figure('Name','Residual vs Sweeps (MCS) [ratio-based FPGA + GPU + Siemens]','Color','w');
    set(gcf,'Position',[100,100,980,700]); hold on;
    ax_fig1 = gca;
end

for kk = 1:numel(master_keys)
    key = master_keys{kk};
    lbl = master_labels{kk};

    enabled = (strcmp(key,'ucsb_gpu') && plot_mcs.ucsb_gpu) || ...
              (strcmp(key,'ucsb_cpu') && plot_mcs.ucsb_cpu) || ...
              (strcmp(key,'siemens_lfsr') && plot_mcs.siemens_lfsr) || ...
              (strcmp(key,'siemens_xoshiro') && plot_mcs.siemens_xoshiro);

    if ~enabled && local_startsWith(key,'fpga_r_')
        r0 = str2double(extractAfter(key,'fpga_r_'));
        enabled = plot_mcs.ucsb_fpga && ismembertol(r0, want_ratios_mcs, ratio_tol);
    end
    if ~enabled
        continue;
    end

    switch key
        case 'ucsb_gpu'
            % ---- plot points: S (already <=1e6) ----
            xx  = S.GPU.x(:).';
            yy  = S.GPU.y(:).';
            ylo = S.GPU.y_lower(:).';
            yhi = S.GPU.y_upper(:).';

            % ---- fit points: S_full up to 1e7 ----
            xxf = S_full.GPU.x(:).';
            yyf = S_full.GPU.y(:).';
            mf  = isfinite(xxf) & xxf > 0 & isfinite(yyf) & yyf > 0 & (xxf <= fit_max_sweeps_gpu_siemens);
            xxf = xxf(mf); yyf = yyf(mf);

            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker','d', ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col_gpu, ...
                    'MarkerFaceColor', tint(col_gpu,face_alpha), ...
                    'MarkerEdgeColor', col_gpu);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
                legendHandles1 = [legendHandles1, h];
                legendEntries1{end+1} = lbl;
            end

            mcs_series(end+1) = struct('key',key,'ratio',NaN,'label',lbl, ...
                'x',xx,'y',yy,'color',col_gpu,'marker','d', ...
                'x_fit',xxf,'y_fit',yyf);

        case 'ucsb_cpu'
            xx  = S.CPU.x(:).';
            yy  = S.CPU.y(:).';
            ylo = S.CPU.y_lower(:).';
            yhi = S.CPU.y_upper(:).';

            % CPU fit stays on the plotted domain (<=1e6).
            xxf = xx; yyf = yy;

            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker','s', ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col_cpu2, ...
                    'MarkerFaceColor', tint(col_cpu2,face_alpha), ...
                    'MarkerEdgeColor', col_cpu2);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
                legendHandles1 = [legendHandles1, h];
                legendEntries1{end+1} = lbl;
            end

            mcs_series(end+1) = struct('key',key,'ratio',NaN,'label',lbl, ...
                'x',xx,'y',yy,'color',col_cpu2,'marker','s', ...
                'x_fit',xxf,'y_fit',yyf);

        case 'siemens_lfsr'
            % plot points: SI (<=1e6)
            xx  = SI.LFSR.x(:).';
            yy  = SI.LFSR.y(:).';
            ylo = SI.LFSR.y_lower(:).';
            yhi = SI.LFSR.y_upper(:).';

            % fit points: SI_full up to 1e7
            xxf = SI_full.LFSR.x(:).';
            yyf = SI_full.LFSR.y(:).';
            mf  = isfinite(xxf) & xxf > 0 & isfinite(yyf) & yyf > 0 & (xxf <= fit_max_sweeps_gpu_siemens);
            xxf = xxf(mf); yyf = yyf(mf);

            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker','o', ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col_siemens_lfsr, ...
                    'MarkerFaceColor', tint(col_siemens_lfsr,face_alpha), ...
                    'MarkerEdgeColor', col_siemens_lfsr);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
                legendHandles1 = [legendHandles1, h];
                legendEntries1{end+1} = lbl;
            end

            mcs_series(end+1) = struct('key',key,'ratio',NaN,'label',lbl, ...
                'x',xx,'y',yy,'color',col_siemens_lfsr,'marker','o', ...
                'x_fit',xxf,'y_fit',yyf);

        case 'siemens_xoshiro'
            % plot points: SI (<=1e6)
            xx  = SI.Xoshiro.x(:).';
            yy  = SI.Xoshiro.y(:).';
            ylo = SI.Xoshiro.y_lower(:).';
            yhi = SI.Xoshiro.y_upper(:).';

            % fit points: SI_full up to 1e7
            xxf = SI_full.Xoshiro.x(:).';
            yyf = SI_full.Xoshiro.y(:).';
            mf  = isfinite(xxf) & xxf > 0 & isfinite(yyf) & yyf > 0 & (xxf <= fit_max_sweeps_gpu_siemens);
            xxf = xxf(mf); yyf = yyf(mf);

            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker','^', ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col_siemens_xoshiro, ...
                    'MarkerFaceColor', tint(col_siemens_xoshiro,face_alpha), ...
                    'MarkerEdgeColor', col_siemens_xoshiro);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
                legendHandles1 = [legendHandles1, h];
                legendEntries1{end+1} = lbl;
            end

            mcs_series(end+1) = struct('key',key,'ratio',NaN,'label',lbl, ...
                'x',xx,'y',yy,'color',col_siemens_xoshiro,'marker','^', ...
                'x_fit',xxf,'y_fit',yyf);

        otherwise
            r0 = str2double(extractAfter(key,'fpga_r_'));
            if ~ismembertol(r0, want_ratios_mcs, ratio_tol)
                continue;
            end

            fld = ratio_field_name(r0);
            xx  = S.FPGA.x(:).';
            yy  = S.FPGA.(fld).y(:).';
            ylo = S.FPGA.(fld).y_lower(:).';
            yhi = S.FPGA.(fld).y_upper(:).';
            [mk,col] = get_fpga_style(r0);

            % FPGA fit stays on the plotted domain (<=1e6)
            xxf = xx; yyf = yy;

            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker',mk, ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col, ...
                    'MarkerFaceColor', tint(col,face_alpha), ...
                    'MarkerEdgeColor', col);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
                legendHandles1 = [legendHandles1, h];
                legendEntries1{end+1} = lbl;
            end

            mcs_series(end+1) = struct('key',key,'ratio',r0,'label',lbl, ...
                'x',xx,'y',yy,'color',col,'marker',mk, ...
                'x_fit',xxf,'y_fit',yyf);
    end

    x_mcs_all = [x_mcs_all, xx];
end

fitHandles = gobjects(0);
kappa_gpu_fit = NaN;

if make_fig1
    set(ax_fig1,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
    xlabel('Number of sweeps','FontSize',font_size,'FontWeight','bold');
    ylabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');

    lgd1 = legend(legendHandles1, legendEntries1, 'Location','southwest', ...
        'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    lgd1.Interpreter = 'tex';
    lgd1.NumColumns  = max(1, min(5, ceil(numel(legendEntries1)/2)));

    lgd1.Title.String      = eta_title;
    lgd1.Title.Interpreter = 'tex';
    lgd1.Title.FontWeight  = 'bold';
    lgd1.Title.FontSize    = legend_fs;

    grid on; box on; set(ax_fig1,'FontName','Arial','LineWidth',1.0);
    ax_fig1.XMinorTick='on'; ax_fig1.YMinorTick='on';

    xticks(plot_sweep_whitelist);
    xtickangle(0)

    x_mcs_all = x_mcs_all(isfinite(x_mcs_all) & x_mcs_all>0);
    if ~isempty(x_mcs_all)
        xmin = min(x_mcs_all); xmax = max(x_mcs_all);
        L0 = log10(xmin); L1 = log10(xmax); dL = L1 - L0; if dL==0, dL=1; end
        xlim(ax_fig1,[10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
    end
    yl = ylim(ax_fig1); Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0; if dLy==0, dLy=1; end
    ylim(ax_fig1,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);

    if show_mcs_fits && ~isempty(mcs_series)
        fprintf('=== Power-law fits on MCS plot (rho_E^f ~ A * sweeps^b) ===\n');
        fprintf('Fit requires >= %d VALID points (x>0, y>0, finite) and b<0.\n', fit_min_pts_mcs);
        fprintf('Reporting kappa_f = -b (NOT b).\n\n');

        for k = 1:numel(mcs_series)
            ms = mcs_series(k);

            [Ak,bk,mask_fit,ok,reason] = best_powerlaw_fit(ms.x_fit(:), ms.y_fit(:), fit_min_pts_mcs);

            if ~ok
                if print_fit_failure_reasons
                    fprintf('%-18s : (no valid fit) -- %s\n', ms.label, reason);
                else
                    fprintf('%-18s : (no valid fit)\n', ms.label);
                end
                continue;
            end

            kap = -bk;
            fprintf('%-18s : kappa_f = %.4f\n', ms.label, kap);

            if strcmp(ms.key,'ucsb_gpu')
                kappa_gpu_fit = kap; % GPU slope MUST come from <=1e7 fit
            end

            % Draw fit line ONLY over the *plotted* domain (<=1e6), but using fit params from x_fit/y_fit.
            xdom = ms.x(:);
            xdom = xdom(isfinite(xdom) & xdom>0);
            if numel(unique(xdom)) < 2
                continue;
            end
            tx = logspace(log10(min(xdom)), log10(max(xdom)), 200);
            ty = Ak .* (tx .^ bk);

            fit_col = tint(ms.color, fit_line_opacity);
            hf = plot(ax_fig1, tx, ty, fit_line_style, ...
                'Color', fit_col, ...
                'LineWidth', fit_line_width, ...
                'HandleVisibility','off');
            fitHandles(end+1) = hf;
        end
        fprintf('\n');

        if isfinite(kappa_gpu_fit)
            kappa_gpu_inf = kappa_gpu_fit;
        end

        if push_fit_lines_to_back && ~isempty(fitHandles)
            try, uistack(fitHandles, 'bottom'); catch, end
        end
    end

    ticks1 = decade_ticks_from_limits(ylim(ax_fig1));
    if ~isempty(ticks1)
        if tick_skip_energy > 1
            ticks1 = ticks1(1:tick_skip_energy:end);
        end
        set(ax_fig1,'YTick',ticks1);
    end

    orient(gcf, 'landscape');
    print(gcf, 'Fig3a.pdf', '-dpdf', '-bestfit');
end

%% =================== Build kappa_f vs ratio arrays (for Fig 4 + Fig 3) ===================
printed_fit_reason = containers.Map('KeyType','char','ValueType','logical');

ratio_x = [];
kappa_f = [];
col4    = [];
mk4     = {};

kappa_ratio0_list = [];

if ~isempty(mcs_series)
    for k = 1:numel(mcs_series)
        ms = mcs_series(k);

        if ~isfinite(ms.ratio), continue; end
        if ~ismembertol(ms.ratio, want_ratios_fig4, ratio_tol), continue; end

        [~, bk, ~, ok, reason] = best_powerlaw_fit(ms.x_fit(:), ms.y_fit(:), fit_min_pts_mcs);
        if ~ok || ~isfinite(bk)
            if print_fit_failure_reasons && ~show_mcs_fits
                keyp = ms.label;
                if ~isKey(printed_fit_reason, keyp)
                    fprintf('FIG4/FIG3 skip %-18s : %s\n', ms.label, reason);
                    printed_fit_reason(keyp) = true;
                end
            end
            continue;
        end

        kap = -bk;
        if ~(isfinite(kap) && kap > 0)
            if print_fit_failure_reasons && ~show_mcs_fits
                keyp = ms.label;
                if ~isKey(printed_fit_reason, keyp)
                    fprintf('FIG4/FIG3 skip %-18s : kappa_f = -b not positive/finite (b=%.6g)\n', ms.label, bk);
                    printed_fit_reason(keyp) = true;
                end
            end
            continue;
        end

        if abs(ms.ratio - 0) <= ratio_tol
            kappa_ratio0_list(end+1) = kap;
            continue;
        end

        if ms.ratio <= 0, continue; end

        ratio_x(end+1) = ms.ratio;
        kappa_f(end+1) = kap;
        col4(end+1,:)  = ms.color;
        mk4{end+1}     = ms.marker;
    end
end

kappa_ratio0 = NaN;
if ~isempty(kappa_ratio0_list)
    kappa_ratio0 = mean(kappa_ratio0_list);
end

ratio_x = ratio_x(:); kappa_f = kappa_f(:);
m = isfinite(ratio_x) & ratio_x>0 & isfinite(kappa_f);
ratio_x = ratio_x(m); kappa_f = kappa_f(m);
col4    = col4(m,:);  mk4     = mk4(m);

if ~isempty(ratio_x)
    [ratio_x, idxS] = sort(ratio_x);
    kappa_f = kappa_f(idxS);
    col4    = col4(idxS,:);
    mk4     = mk4(idxS);
end

%% =================== FIGURE 4: kappa_f vs ratio (full) ===================
fig4_xlim_used = [];
if make_fig4 && (~isempty(ratio_x) || isfinite(kappa_ratio0) || isfinite(kappa_gpu_inf))
    if ~isempty(ratio_x)
        rmin = min(ratio_x); rmax = max(ratio_x);
        if rmin == rmax, rmin = rmin/10; rmax = rmax*10; end
    else
        rmin = 1e-3; rmax = 1;
    end

    k0 = floor(log10(rmin)); k1 = ceil(log10(rmax));
    ks = k0:tick_skip_ratio:k1;
    xtick_vals_r = 10.^ks;
    xtick_labs_r = arrayfun(@(x) sprintf('%g', x), xtick_vals_r, 'UniformOutput', false);

    figure('Name','kappa_f vs comm/p-bit ratio','Color','w');
    set(gcf,'Position',[160,160,980,700]); hold on;

    for i = 1:numel(ratio_x)
        plot(ratio_x(i), kappa_f(i), ...
            'LineStyle','none', ...
            'Marker', mk4{i}, ...
            'MarkerSize', marker_size, ...
            'LineWidth', line_width, ...
            'Color', col4(i,:), ...
            'MarkerEdgeColor', col4(i,:), ...
            'MarkerFaceColor', tint(col4(i,:), face_alpha));
    end

    ax4 = gca;
    set(ax4,'XScale','log','YScale','linear','FontSize',font_size,'FontWeight','bold');
    xlabel(eta_title,'FontSize',font_size,'FontWeight','bold','Interpreter','tex');
    ylabel('slope, \kappa_f','FontSize',font_size,'FontWeight','bold');
    grid on; box on; set(ax4,'FontName','Arial','LineWidth',1.0);
    ax4.XMinorTick = local_onoff(use_minor_ticks_x);
    ax4.YMinorTick = local_onoff(use_minor_ticks_y);

    set(ax4,'XTick',xtick_vals_r,'XTickLabel',xtick_labs_r);

    L0r = log10(rmin); L1r = log10(rmax); dLr = L1r - L0r; if dLr==0, dLr=1; end
    xlim(ax4,[10^(L0r - dLr*(x_buffer_pct/100)), 10^(L1r + dLr*(x_buffer_pct/100))]);

    xl = xlim(ax4);
    fig4_xlim_used = xl;

    h_band = xline(marker_ratio, '-', 'Color', tint(vert_ref_color,0.55), ...
        'LineWidth', 4*ref_line_width, 'HandleVisibility','off');
    uistack(h_band, 'bottom');

    plot(xl, [kappa_gpu_inf kappa_gpu_inf], '--', ...
        'Color', col_gpu, 'LineWidth', 1.5, 'HandleVisibility','off');

    if isfinite(kappa_ratio0)
        plot(xl, [kappa_ratio0 kappa_ratio0], '--', ...
            'Color', [0.55 0.55 0.55], 'LineWidth', 1.5, 'HandleVisibility','off');
    end

    yl = ylim(ax4);
    if all(isfinite(yl))
        y0 = yl(1); y1 = yl(2);
        dy = (y1 - y0); if dy==0, dy = max(1e-12, abs(y0)); end
        ylim(ax4,[y0 - dy*(y_buffer_pct/100), y1 + dy*(y_buffer_pct/100)]);
    end

    yl2 = ylim(ax4);
    yspan = yl2(2) - yl2(1); if yspan==0, yspan = 1; end
    dy_text = label_gap_frac * yspan;

    xL = xl(1) * (xl(2)/xl(1))^0.03;
    xR = xl(1) * (xl(2)/xl(1))^0.97;

    if isfinite(kappa_gpu_inf)
        text(xL, kappa_gpu_inf + dy_text, '\eta = \infty (GPU, exact)', ...
            'Color', anno_col, ...
            'FontSize', anno_fs, ...
            'FontWeight', anno_wt, ...
            'Interpreter', anno_int, ...
            'VerticalAlignment','bottom', ...
            'HorizontalAlignment','left');
    end

    if isfinite(kappa_ratio0)
        text(xL, kappa_ratio0 - dy_text, '\eta = 0 (no comm)', ...
            'Color', anno_col, ...
            'FontSize', anno_fs, ...
            'FontWeight', anno_wt, ...
            'Interpreter', anno_int, ...
            'VerticalAlignment','top', ...
            'HorizontalAlignment','left');
        text(marker_ratio/12, kappa_ratio0 - dy_text, {'conservative','ratio'}, ...
            'Color', anno_col, ...
            'FontSize', anno_fs, ...
            'FontWeight', anno_wt, ...
            'Interpreter', anno_int, ...
            'VerticalAlignment','top', ...
            'HorizontalAlignment','center');
    end

    orient(gcf,'landscape');
    print(gcf, 'Fig3b.pdf', '-dpdf', '-bestfit');
end

%% =================== FIGURE 3: kappa_f vs ratio (zoom, large font, numeric ticks) ===================
% start at 2.5, but END should go as far as Fig 2 (i.e., Fig 4 x-limit).
if make_fig3 && ~isempty(ratio_x)
    m3 = ratio_x >= fig3_ratio_min;
    r3 = ratio_x(m3);
    k3 = kappa_f(m3);
    c3 = col4(m3,:);
    mk3 = mk4(m3);

    if ~isempty(r3)
        figure('Name','kappa_f vs ratio (zoom)','Color','w');
        set(gcf,'Position',[240,240,1400,1000]); hold on;

        for i = 1:numel(r3)
            plot(r3(i), k3(i), ...
                'LineStyle','none', ...
                'Marker', mk3{i}, ...
                'MarkerSize', fig3_marker_size, ...
                'LineWidth', fig3_line_width, ...
                'Color', c3(i,:), ...
                'MarkerEdgeColor', c3(i,:), ...
                'MarkerFaceColor', tint(c3(i,:), face_alpha));
        end

        ax3 = gca;
        set(ax3,'XScale','log','YScale','linear','FontSize',fig3_tick_font_size,'FontWeight','bold');
        xlabel(eta_title,'FontSize',fig3_label_font_size,'FontWeight','bold','Interpreter','tex');
        ylabel('slope, \kappa_f','FontSize',fig3_label_font_size,'FontWeight','bold');
        grid on; box on; set(ax3,'FontName','Arial','LineWidth',1.5);
        ax3.XMinorTick = local_onoff(use_minor_ticks_x);
        ax3.YMinorTick = local_onoff(use_minor_ticks_y);

        % END should match Fig 4's x-limit if available.
            fig3_xlim = [fig3_ratio_min, max(r3)];

        xlim(ax3, fig3_xlim);
        ylim(ax3, fig3_ylim);

        xmin3 = fig3_xlim(1);
        xmax3 = fig3_xlim(2);
        k0 = floor(log10(xmin3));
        k1 = ceil(log10(xmax3));
        xt_dec = 10.^(k0:k1);
        xt_dec = xt_dec(xt_dec >= xmin3 & xt_dec <= xmax3);
        xt3 = unique([xmin3, xt_dec(:).', xmax3]);
        xl3 = arrayfun(@(v) sprintf('%g', v), xt3, 'UniformOutput', false);
        set(ax3,'XTick',xt3,'XTickLabel',xl3);
        ax3.TickLabelInterpreter = 'none';

        h_band = xline(marker_ratio, '-', 'Color', tint(vert_ref_color,0.55), ...
            'LineWidth', 4*fig3_ref_line_width, 'HandleVisibility','off');
        uistack(h_band, 'bottom');

        plot(fig3_xlim, [kappa_gpu_inf kappa_gpu_inf], '--', ...
            'Color', col_gpu, 'LineWidth', fig3_ref_line_width, 'HandleVisibility','off');

        if isfinite(kappa_ratio0)
            plot(fig3_xlim, [kappa_ratio0 kappa_ratio0], '--', ...
                'Color', [0.55 0.55 0.55], 'LineWidth', fig3_ref_line_width, 'HandleVisibility','off');
        end

        orient(gcf,'landscape');
        print(gcf, 'Fig3b_inset.pdf', '-dpdf', '-bestfit');
    end
end

fprintf('All done.\n');

%% =================== Helpers ===================
function fld = ratio_field_name(r)
s = sprintf('%.12g', r);
s = strrep(s, '-', 'm');
s = strrep(s, '+', '');
s = strrep(s, '.', 'p');
if isempty(s) || ~(isletter(s(1)) || s(1)=='_')
    s = ['x' s];
end
fld = ['r_' s];
end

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

function [Ak,bk,mask_best,ok,reason] = best_powerlaw_fit(x, y, min_pts)
ok = false; Ak = NaN; bk = NaN;
reason = '';
if nargin < 3, min_pts = 2; end

x = x(:); y = y(:);
mask_best  = false(size(x));

if isempty(x) || isempty(y)
    reason = 'empty x/y input';
    return;
end
if numel(x) ~= numel(y)
    reason = sprintf('length mismatch: numel(x)=%d, numel(y)=%d', numel(x), numel(y));
    return;
end

m = isfinite(x) & x>0 & isfinite(y) & y>0;
n_valid = nnz(m);
if n_valid < min_pts
    reason = sprintf('need >=%d valid points (finite & >0); have %d', min_pts, n_valid);
    return;
end

xv = x(m); yv = y(m);

[xu,~,ic] = unique(xv,'stable');
if numel(xu) < numel(xv)
    yv = accumarray(ic, yv, [], @min);
    xv = xu;
end

if numel(xv) < min_pts
    reason = sprintf('after de-dup x, need >=%d points; have %d', min_pts, numel(xv));
    return;
end
if numel(unique(xv)) < 2
    reason = 'need >=2 unique x values';
    return;
end

Lx = log10(xv); Ly = log10(yv);
if numel(unique(Lx)) < 2
    reason = 'log10(x) has <2 unique values';
    return;
end

p  = polyfit(Lx, Ly, 1);
bk = p(1); Ak = 10^(p(2));

if ~(isfinite(bk))
    Ak = NaN; bk = NaN;
    reason = 'polyfit produced non-finite slope b';
    return;
end
if ~(bk < 0)
    Ak = NaN;
    reason = sprintf('slope b=%.6g is not negative', bk);
    return;
end
if ~(isfinite(Ak) && Ak > 0)
    Ak = NaN; bk = NaN;
    reason = 'A is not finite/positive after fit';
    return;
end

mask_best(m) = true;
ok = true;
reason = '';
end

function tf = local_startsWith(str, prefix)
if iscell(str)
    tf = cellfun(@(s) strncmp(s, prefix, numel(prefix)), str);
else
    tf = strncmp(str, prefix, numel(prefix));
end
end

function s = local_onoff(flag)
if flag, s = 'on'; else, s = 'off'; end
end
