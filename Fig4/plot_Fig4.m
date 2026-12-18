% =====================================================================
% plot_Fig4.m  -  Fig. 4a and Fig. 4b: residual energy versus sweeps and versus annealing time at 50,653 p-bits (DSIM-1, L = 37).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_Fig4
% =====================================================================
%% Residual Energy: MCS plot (first) + On-Chip Time plot (second & third)
clc; clearvars; close all;

rng(1234)

%% =================== FIGURE GENERATION SWITCHES ===================
make_fig1 = true;   % Plot Residual vs MCS (Figure 1)
make_fig2 = true;   % Plot Residual vs On-Chip Time (Figure 2)
make_fig3 = false;  % Plot On-Chip Time vs Residual (Figure 3)
make_fig4 = false;   % Plot slope, kappa_f vs (f_comm / f_pbit) ratio (Figure 4)

%% =================== USER SWITCHES (independent) ===================
plot_mcs = struct( ...
    'ucsb_gpu',  true, ...
    'ucsb_cpu',  false, ...
    'ucsb_fpga', true ...
);

plot_wc = struct( ...
    'ucsb_gpu',  false, ...
    'ucsb_cpu',  false, ...
    'ucsb_fpga', true ...
);

show_wc_projections = true;   % projections + stars + extended fits on on-chip plots
show_target_stars   = false;  % stars at the target
show_mcs_fits       = true;   % power-law fits on FIGURE 1 (MCS plot)

%% =================== MIN FIT POINTS ===================
% With only 2 points, set these to 2.
% With 2 points the power-law slope is "exact" but can be noisy; 3+ is more stable.
fit_min_pts_mcs   = 2;   % used for best_powerlaw_fit on sweeps (MCS)
fit_min_pts_time  = 2;   % used for best_powerlaw_fit on on-chip time curves
fit_min_pts_kappa = 2;   % used for powerlaw_fit_xy on Fig 4 (kappa vs ratio)

%% =================== TICK CONTROL ===================
tick_skip_time   = 4;   % on-chip time axes (Fig 2 X, Fig 3 Y)
tick_skip_energy = 1;   % DECADE ticks only; can decimate decades if desired

%% =================== CHOOSE WHICH FPGA FREQS TO SHOW ===================
fpga_freq_whitelist_mcs = [0.10, 0.33, 1.07, 15, 50.00];   % MCS figure selection or []
fpga_freq_whitelist_wc  = [0.10, 0.33, 1.07, 15, 50.00];   % On-chip figure selection or []

freq_tol = 1e-6;

%% =================== USER PARAMETERS ===================
instance_size = 37;  num_pbits = instance_size^3; %#ok<NASGU>
wallclock_inputs_file = sprintf('./data/residual_energy_L%d.mat', instance_size);

% Per-run timing
gpu_seconds_per_mcs = 9.392e-6;
gpu_overhead_sec    = 0.225;

cpu_seconds_per_mcs = 9.26938e-4;
cpu_overhead_sec    = 0.008497;

ucsb_fpga_offset_sec = 0*0.5; % 0.5;

%% =================== COMM CLOCK (for ratio axis in Fig 4) ===================
f_comm_MHz = 100;   % fixed comm clock (MHz) used for f_comm / f_pbit ratio

%% =================== ASIC PROJECTION (TWO LINES) ===================
asic_overhead_sec = 0 * 0.5;

asic_specs = [ ...
    struct('key','asic_100MHz','label','ASIC (100 MHz)','freq_MHz',100, ...
           'slope_from_key','fpga_0.10','slope_manual',NaN), ...
    struct('key','asic_300MHz','label','ASIC (300 MHz)','freq_MHz',300, ...
           'slope_from_key','fpga_0.10','slope_manual',NaN) ...
];
asic_hide = {'ASIC (300 MHz)'};   % used for the axis range only

% Axis padding (percent, log-space)
y_buffer_pct  = 10;  % top & bottom
x_buffer_pct  = 10;  % left & right

rho_targets_paper = [0.07, 0.002];   % dashed target lines of Fig. 4b

%% =================== STYLES ===================
font_size   = 24;
legend_fs   = 24;

marker_size = 12;
line_width  = 1.5;
cap_size    = 6;

col_gpu     = [0.85, 0.325, 0.098]; % GPU orange
col_cpu2    = [0.25, 0.25, 0.25];   % CPU dark gray
col_asic    = [0.00, 0.60, 0.00];   % ASIC green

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

% Face tint
face_alpha = 0.4;
tint = @(c,a) (1-a)*[1 1 1] + a*c;

%% =================== LOAD EXPORTED MAT ===================
if ~exist(wallclock_inputs_file,'file')
    error('Export MAT not found: %s', wallclock_inputs_file);
end
data = load(wallclock_inputs_file);
WI = data.WallclockInputs;
S  = WI.UCSB;

if isfield(WI,'fpga_sweep_values'), sweep_values = WI.fpga_sweep_values;
elseif isfield(WI,'sweep_values'),  sweep_values = WI.sweep_values;
else, error('No sweep grid in export.');
end

% Back-compat CPU
if ~isfield(S,'CPU') && isfield(S,'CPU_x')
    CPU.x = S.CPU_x; CPU.y = S.CPU_y;
    CPU.y_lower = S.CPU_y_lower; CPU.y_upper = S.CPU_y_upper;
    S.CPU = CPU;
end
% Back-compat FPGA
if ~isfield(S,'FPGA') && isfield(S,'FPGA_x')
    FPGA.x = S.FPGA_x; FPGA.freqs_MHz = []; FPGA.labels = {};
    cand  = {'0.10MHz','15MHz','50MHz'};  fvals = [0.10, 15, 50];
    for ii = 1:numel(cand)
        key = strrep(cand{ii},'.','p');
        yk = ['FPGA_y_' key];
        yl = ['FPGA_y_lower_' key];
        yu = ['FPGA_y_upper_' key];
        if isfield(S, yk)
            fld = strrep(sprintf('f_%0.2fMHz', fvals(ii)),'.','p');
            FPGA.(fld).y        = S.(yk);
            FPGA.(fld).y_lower  = S.(yl);
            FPGA.(fld).y_upper  = S.(yu);
            FPGA.freqs_MHz(end+1) = fvals(ii);
            FPGA.labels{end+1}    = sprintf('%0.2f MHz', fvals(ii));
        end
    end
    S.FPGA = FPGA;
end
% Back-compat GPU
if ~isfield(S,'GPU') && isfield(S,'GPU_x')
    GPU.x = S.GPU_x; GPU.y = S.GPU_y;
    GPU.y_lower = S.GPU_y_lower; GPU.y_upper = S.GPU_y_upper;
    S.GPU = GPU;
end

%% =================== SWEEP WHITELIST MASKING (from export) ===================
sweep_whitelist = [1e2 1e3 1e4 1e5 1e6 1e7 1e8 1e9 ];
if isfield(WI,'sweep_whitelist')
    sweep_whitelist = WI.sweep_whitelist;
elseif isfield(WI,'sweeps_whitelist')
    sweep_whitelist = WI.sweeps_whitelist;
elseif isfield(WI,'keep_sweeps')
    sweep_whitelist = WI.keep_sweeps;
elseif isfield(WI,'whitelisted_sweeps')
    sweep_whitelist = WI.whitelisted_sweeps;
end

if ~isempty(sweep_whitelist)
    sweep_whitelist = sweep_whitelist(:);

    % Filter the tick grid itself
    m_sv = ismember(sweep_values(:), sweep_whitelist);
    sweep_values = sweep_values(m_sv);

    % Filter GPU
    if isfield(S,'GPU') && all(isfield(S.GPU,{'x','y','y_lower','y_upper'}))
        m = ismember(S.GPU.x(:), sweep_whitelist);
        S.GPU.x        = S.GPU.x(m);
        S.GPU.y        = S.GPU.y(m);
        S.GPU.y_lower  = S.GPU.y_lower(m);
        S.GPU.y_upper  = S.GPU.y_upper(m);
    end

    % Filter CPU
    if isfield(S,'CPU') && all(isfield(S.CPU,{'x','y','y_lower','y_upper'}))
        m = ismember(S.CPU.x(:), sweep_whitelist);
        S.CPU.x        = S.CPU.x(m);
        S.CPU.y        = S.CPU.y(m);
        S.CPU.y_lower  = S.CPU.y_lower(m);
        S.CPU.y_upper  = S.CPU.y_upper(m);
    end

    % Filter FPGA (x + every f_*.y/y_lower/y_upper)
    if isfield(S,'FPGA') && isfield(S.FPGA,'x')
        m = ismember(S.FPGA.x(:), sweep_whitelist);
        S.FPGA.x = S.FPGA.x(m);

        fn = fieldnames(S.FPGA);
        for jj = 1:numel(fn)
            fna = fn{jj};
            if numel(fna) >= 2 && strcmp(fna(1:2),'f_') && isfield(S.FPGA.(fna),'y')
                S.FPGA.(fna).y        = S.FPGA.(fna).y(m);
                S.FPGA.(fna).y_lower  = S.FPGA.(fna).y_lower(m);
                S.FPGA.(fna).y_upper  = S.FPGA.(fna).y_upper(m);
            end
        end
    end
end

%% =================== REPORT GPU SLOPE ON MCS (CMD) ===================
if isfield(S,'GPU') && all(isfield(S.GPU,{'x','y'}))
    [~, bk_gpu, ~, ok_gpu] = best_powerlaw_fit(S.GPU.x(:), S.GPU.y(:), fit_min_pts_mcs);
    if ok_gpu
        fprintf('=== GPU MCS power-law slope (rho_E^f ~ A * sweeps^b) ===\n');
        fprintf('Optimized GPU: b = %.4f\n\n', bk_gpu);
    else
        fprintf('=== GPU MCS power-law slope ===\n');
        fprintf('Optimized GPU: (no valid fit)\n\n');
    end
end

%% =================== AVAILABLE & REQUESTED FPGA FREQS ===================
all_fpga_freqs = [];
if isfield(S,'FPGA') && isfield(S.FPGA,'freqs_MHz') && ~isempty(S.FPGA.freqs_MHz)
    all_fpga_freqs = unique(sort(S.FPGA.freqs_MHz(:).'));
end

if plot_mcs.ucsb_fpga && ~isempty(all_fpga_freqs)
    if isempty(fpga_freq_whitelist_mcs)
        want_freqs_mcs = all_fpga_freqs;
    else
        want_freqs_mcs = [];
        for f = fpga_freq_whitelist_mcs
            [dmin, idx] = min(abs(all_fpga_freqs - f));
            if dmin <= freq_tol, want_freqs_mcs(end+1) = all_fpga_freqs(idx); end
        end
        want_freqs_mcs = unique(want_freqs_mcs);
    end
else
    want_freqs_mcs = [];
end

if plot_wc.ucsb_fpga && ~isempty(all_fpga_freqs)
    if isempty(fpga_freq_whitelist_wc)
        want_freqs_wc = all_fpga_freqs;
    else
        want_freqs_wc = [];
        for f = fpga_freq_whitelist_wc
            [dmin, idx] = min(abs(all_fpga_freqs - f));
            if dmin <= freq_tol, want_freqs_wc(end+1) = all_fpga_freqs(idx); end
        end
        want_freqs_wc = unique(want_freqs_wc);
    end
else
    want_freqs_wc = [];
end

freq_to_style_idx = containers.Map('KeyType','char','ValueType','int32');
for i = 1:numel(all_fpga_freqs)
    freq_to_style_idx(sprintf('%.2f', all_fpga_freqs(i))) = i;
end
get_fpga_style = @(fMHz) deal( ...
    next_marker( freq_to_style_idx(sprintf('%.2f', fMHz)) ), ...
    FPGA_colors( mod(freq_to_style_idx(sprintf('%.2f', fMHz))-1, size(FPGA_colors,1)) + 1, :) ...
);

map_fpga_label = @(fMHz) ...
    (abs(fMHz - 0.10) <= freq_tol) * 1 + (abs(fMHz - 0.10) > freq_tol) * 2;
% 1 => Exact (0.10 MHz), 2 => Overclocked

%% =================== MASTER LEGEND / ORDER ===================
master_keys   = {};
master_labels = {};

if isfield(S,'GPU') && all(isfield(S.GPU,{'x','y','y_lower','y_upper'}))
    master_keys{end+1}   = 'ucsb_gpu';  master_labels{end+1} = 'GPU (exact)';
end
if isfield(S,'CPU') && all(isfield(S.CPU,{'x','y','y_lower','y_upper'}))
    master_keys{end+1}   = 'ucsb_cpu';  master_labels{end+1} = 'CPU';
end
for i = 1:numel(all_fpga_freqs)
    f = all_fpga_freqs(i);
    fld = strrep(sprintf('f_%0.2fMHz', f),'.','p');
    if isfield(S,'FPGA') && isfield(S.FPGA, fld)
        master_keys{end+1}  = sprintf('fpga_%.2f', f);
        if map_fpga_label(f) == 1
            master_labels{end+1} = 'DSIM-1 (conservative)';
        elseif abs(f - 50.00) <= freq_tol
            master_labels{end+1} = 'Overclocked DSIM-1';
        else
            master_labels{end+1} = sprintf('DSIM-1, %.2f MHz (inexact)', f);
        end
    end
end

%% ================================== FIGURE 1: MCS ==================================
ax_fig1 = [];
if make_fig1
    figure('Name','Residual vs Annealing Time (MCS)','Color','w');
    set(gcf,'Position',[100,100,980,700]); hold on;
    ax_fig1 = gca;
end

legendHandles1 = []; legendEntries1 = {};
x_mcs_all = [];
mcs_series = struct('key',{},'freq_MHz',{},'label',{},'x',{},'y',{},'color',{},'marker',{});

for kk = 1:numel(master_keys)
    key = master_keys{kk};
    lbl = master_labels{kk};

    enabled = (strcmp(key,'ucsb_gpu') && plot_mcs.ucsb_gpu) || ...
              (strcmp(key,'ucsb_cpu') && plot_mcs.ucsb_cpu);
    if ~enabled && local_startsWith(key,'fpga_')
        f = str2double(extractAfter(key,'fpga_'));
        enabled = plot_mcs.ucsb_fpga && ismembertol(f, want_freqs_mcs, freq_tol);
    end
    if ~enabled, continue; end

    switch key
        case 'ucsb_gpu'
            if ~isfield(S,'GPU') || ~all(isfield(S.GPU,{'x','y','y_lower','y_upper'})), continue; end
            xx  = S.GPU.x(:).';
            yy  = S.GPU.y(:).';
            ylo = S.GPU.y_lower(:).';
            yhi = S.GPU.y_upper(:).';
            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker','d', ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col_gpu, ...
                    'MarkerFaceColor', tint(col_gpu,face_alpha), ...
                    'MarkerEdgeColor', col_gpu);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
            end
            mcs_series(end+1) = struct('key',key,'freq_MHz',NaN,'label',lbl,'x',xx,'y',yy,'color',col_gpu,'marker','d');

        case 'ucsb_cpu'
            if ~isfield(S,'CPU') || ~all(isfield(S.CPU,{'x','y','y_lower','y_upper'})), continue; end
            xx  = S.CPU.x(:).';
            yy  = S.CPU.y(:).';
            ylo = S.CPU.y_lower(:).';
            yhi = S.CPU.y_upper(:).';
            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker','s', ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col_cpu2, ...
                    'MarkerFaceColor', tint(col_cpu2,face_alpha), ...
                    'MarkerEdgeColor', col_cpu2);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
            end
            mcs_series(end+1) = struct('key',key,'freq_MHz',NaN,'label',lbl,'x',xx,'y',yy,'color',col_cpu2,'marker','s');

        otherwise
            f = str2double(extractAfter(key,'fpga_'));
            if ~ismembertol(f, want_freqs_mcs, freq_tol), continue; end
            fld = strrep(sprintf('f_%0.2fMHz', f),'.','p');
            xx  = S.FPGA.x(:).';
            yy  = S.FPGA.(fld).y(:).';
            ylo = S.FPGA.(fld).y_lower(:).';
            yhi = S.FPGA.(fld).y_upper(:).';
            [mk,col] = get_fpga_style(f);
            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker',mk, ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col, ...
                    'MarkerFaceColor', tint(col,face_alpha), ...
                    'MarkerEdgeColor', col);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
            end
            mcs_series(end+1) = struct('key',key,'freq_MHz',f,'label',lbl,'x',xx,'y',yy,'color',col,'marker',mk);
    end

    x_mcs_all = [x_mcs_all, xx];
    if make_fig1
        legendHandles1 = [legendHandles1, h];
        legendEntries1{end+1} = lbl;
    end
end

if make_fig1
    set(ax_fig1,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
    xlabel('Number of sweeps','FontSize',font_size,'FontWeight','bold');
    ylabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');
    legend(legendHandles1, legendEntries1, 'Location','northeast', ...
        'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    grid on; box on; set(ax_fig1,'FontName','Arial','LineWidth',1.0);
    ax_fig1.XMinorTick='on'; ax_fig1.YMinorTick='on';
    xticks(sweep_values); xtickangle(0)

    x_mcs_all = x_mcs_all(isfinite(x_mcs_all) & x_mcs_all>0);
    if ~isempty(x_mcs_all)
        xmin = min(x_mcs_all); xmax = max(x_mcs_all);
        L0 = log10(xmin); L1 = log10(xmax); dL = L1 - L0;
        xlim(ax_fig1,[10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
    end
    yl = ylim(ax_fig1); Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
    ylim(ax_fig1,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);

    if show_mcs_fits && ~isempty(mcs_series)
        fprintf('=== Power-law fits on MCS plot (rho_E^f ~ A * sweeps^b) ===\n');
        fprintf('min points = %d\n', fit_min_pts_mcs);
        for k = 1:numel(mcs_series)
            ms = mcs_series(k);
            [Ak,bk,mask_fit,ok] = best_powerlaw_fit(ms.x(:), ms.y(:), fit_min_pts_mcs);
            if ~ok
                fprintf('%-22s : (no valid fit)\n', ms.label); continue;
            end
            fprintf('%-22s : b = %.4f\n', ms.label, bk);
            xfit = ms.x(mask_fit); xfit = xfit(isfinite(xfit) & xfit>0);
            if numel(xfit) < 2, continue; end
            tx = logspace(log10(min(xfit)), log10(max(xfit)), 200);
            ty = Ak .* (tx .^ bk);
            plot(ax_fig1, tx, ty, '-', 'Color', ms.color, 'LineWidth', 2, 'HandleVisibility','off');
            if contains(ms.label, 'DSIM')   % slope label along the fitted line
                xc  = 10^mean(log10([min(xfit) max(xfit)]));
                apx = getpixelposition(ax_fig1);
                ang = atand(bk * (apx(4)/diff(log10(ylim(ax_fig1)))) / (apx(3)/diff(log10(xlim(ax_fig1)))));
                if contains(ms.label, 'Overclocked'), va = 'bottom'; yo = 1.25; else, va = 'top'; yo = 1/1.25; end
                text(ax_fig1, xc, yo*Ak*xc^bk, sprintf('\\kappa_f \\approx %.2f', -bk), 'Rotation', ang, ...
                    'HorizontalAlignment','center', 'VerticalAlignment', va, ...
                    'FontSize', font_size, 'FontWeight','bold', 'FontName','Arial');
            end
        end
        fprintf('\n');
    end

    % ---- DECADE residual ticks ONLY; do NOT affect padding ----
    ticks1 = decade_ticks_from_limits(ylim(ax_fig1));
    if ~isempty(ticks1)
        if tick_skip_energy > 1
            ticks1 = ticks1(1:tick_skip_energy:end);
        end
        set(ax_fig1,'YTick',ticks1);
    end

    orient(gcf, 'landscape');
    print(gcf, 'Fig4a.pdf', '-dpdf', '-bestfit');
end

%% =================== FIGURE 2: Residual vs On-Chip Time (X=time) ===================
yr_s = 365.2425*24*3600;
series = struct('key',{},'label',{},'x_years',{},'x_fit_years',{},'overhead_years',{}, ...
                'y',{},'ylo',{},'yhi',{},'color',{},'marker',{},'isCPU',{},'isRef',{}, ...
                'Ak',{},'bk',{},'mask_fit',{},'fit_ok',{},'t_proj',{},'t_meas',{}, ...
                'isASIC',{},'b_override',{},'b_source',{});

% --- DATA PREPARATION (GPU / CPU / FPGA) ---
for kk = 1:numel(master_keys)
    key = master_keys{kk};
    lbl = master_labels{kk};

    enabled = (strcmp(key,'ucsb_gpu') && plot_wc.ucsb_gpu) || ...
              (strcmp(key,'ucsb_cpu') && plot_wc.ucsb_cpu);
    if ~enabled && local_startsWith(key,'fpga_')
        f = str2double(extractAfter(key,'fpga_'));
        enabled = plot_wc.ucsb_fpga && ismembertol(f, want_freqs_wc, freq_tol);
    end
    if ~enabled, continue; end

    switch key
        case 'ucsb_gpu'
            x_mcs = S.GPU.x(:)'; y = S.GPU.y(:)'; ylo = S.GPU.y_lower(:)'; yhi = S.GPU.y_upper(:)';
            t_sec        = gpu_overhead_sec + gpu_seconds_per_mcs .* x_mcs;
            x_years      = t_sec / yr_s;
            x_net_years  = max(x_years - gpu_overhead_sec/yr_s, eps);
            series(end+1) = struct('key',key,'label',lbl, ...
                'x_years', x_years, 'x_fit_years', x_net_years, 'overhead_years', gpu_overhead_sec/yr_s, ...
                'y', y, 'ylo', ylo, 'yhi', yhi, ...
                'color', col_gpu, 'marker', 'd', 'isCPU', true, 'isRef', false, ...
                'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, 't_proj', NaN, 't_meas', NaN, ...
                'isASIC', false, 'b_override', NaN, 'b_source', '');

        case 'ucsb_cpu'
            x_mcs = S.CPU.x(:)'; y = S.CPU.y(:)'; ylo = S.CPU.y_lower(:)'; yhi = S.CPU.y_upper(:)';
            t_sec        = cpu_overhead_sec + cpu_seconds_per_mcs .* x_mcs;
            x_years      = t_sec / yr_s;
            x_net_years  = max(x_years - cpu_overhead_sec/yr_s, eps);
            series(end+1) = struct('key',key,'label',lbl, ...
                'x_years', x_years, 'x_fit_years', x_net_years, 'overhead_years', cpu_overhead_sec/yr_s, ...
                'y', y, 'ylo', ylo, 'yhi', yhi, ...
                'color', col_cpu2, 'marker', 's', 'isCPU', true, 'isRef', false, ...
                'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, 't_proj', NaN, 't_meas', NaN, ...
                'isASIC', false, 'b_override', NaN, 'b_source', '');

        otherwise
            f = str2double(extractAfter(key,'fpga_'));
            if ~ismembertol(f, want_freqs_wc, freq_tol), continue; end
            fld = strrep(sprintf('f_%0.2fMHz', f),'.','p');
            x_mcs = S.FPGA.x(:)';  y = S.FPGA.(fld).y(:)'; ylo = S.FPGA.(fld).y_lower(:)'; yhi = S.FPGA.(fld).y_upper(:)';
            t_sec        = ucsb_fpga_offset_sec + x_mcs./(f*1e6);
            x_years      = t_sec/yr_s;
            x_net_years  = max(x_years - ucsb_fpga_offset_sec/yr_s, eps);
            [mk,col] = get_fpga_style(f);
            series(end+1) = struct('key',key,'label',lbl, ...
                'x_years', x_years, 'x_fit_years', x_net_years, 'overhead_years', ucsb_fpga_offset_sec/yr_s, ...
                'y', y, 'ylo', ylo, 'yhi', yhi, ...
                'color', col, 'marker', mk, 'isCPU', false, 'isRef', false, ...
                'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, 't_proj', NaN, 't_meas', NaN, ...
                'isASIC', false, 'b_override', NaN, 'b_source', '');
    end
end

% Add ASIC projections (pure projections; CPU y-curve as baseline)
if isfield(S,'CPU') && all(isfield(S.CPU,{'x','y','y_lower','y_upper'}))
    x_mcs_cpu = S.CPU.x(:)'; y_cpu = S.CPU.y(:)'; ylo_cpu = S.CPU.y_lower(:)'; yhi_cpu = S.CPU.y_upper(:)';

    for ii = 1:numel(asic_specs)
        fMHz = asic_specs(ii).freq_MHz;
        t_sec_asic       = asic_overhead_sec + x_mcs_cpu./(fMHz*1e6);
        x_years_asic     = t_sec_asic/yr_s;
        x_net_years_asic = max(x_years_asic - asic_overhead_sec/yr_s, eps);

        series(end+1) = struct('key',asic_specs(ii).key,'label',asic_specs(ii).label, ...
            'x_years', x_years_asic, 'x_fit_years', x_net_years_asic, 'overhead_years', asic_overhead_sec/yr_s, ...
            'y', y_cpu, 'ylo', ylo_cpu, 'yhi', yhi_cpu, ...
            'color', col_asic, 'marker', '^', 'isCPU', false, 'isRef', false, ...
            'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, 't_proj', NaN, 't_meas', NaN, ...
            'isASIC', true, 'b_override', NaN, 'b_source', asic_specs(ii).slope_from_key);
    end
end

% Choose reference (lowest residual, non-ASIC)
y_target = NaN;
if ~isempty(series)
    mask_nonAsic = ~[series.isASIC];
    idx_nonAsic  = find(mask_nonAsic);
    min_vals     = arrayfun(@(s) min(s.y(isfinite(s.y) & s.y>0)), series(mask_nonAsic));
    [y_target, rel_idx] = min(min_vals);
    ref_idx = idx_nonAsic(rel_idx);
    series(ref_idx).isRef = true;
    [~, ref_min_idx] = min(series(ref_idx).y);
    t_ref_measured = series(ref_idx).x_years(ref_min_idx);
    series(ref_idx).t_meas = t_ref_measured;
end

% Fits & projections
t_proj_all = [];
if ~isempty(series) && show_wc_projections
    fprintf('\n=== Power-law fits on on-chip plot (rho_E^f ~ A * t^b, net time) ===\n');
    fprintf('min points = %d\n', fit_min_pts_time);

    for k = 1:numel(series)
        if series(k).isASIC, continue; end
        s = series(k);
        xf = s.x_fit_years;
        [Ak,bk,mask_fit,ok] = best_powerlaw_fit(xf, s.y, fit_min_pts_time);
        series(k).Ak        = Ak;
        series(k).bk        = bk;
        series(k).mask_fit  = mask_fit;
        series(k).fit_ok    = ok;

        if ok
            fprintf('%-22s : b = %.4f\n', s.label, bk);
        else
            fprintf('%-22s : (no valid fit)\n', s.label);
        end
    end

    get_b_from_key = @(kstr) local_get_b_from_series_key(series, kstr);

    fprintf('\n=== ASIC slope selection (editable via asic_specs(ii).slope_manual) ===\n');

    for ii = 1:numel(asic_specs)
        idxA = find(strcmp({series.key}, asic_specs(ii).key), 1);
        if isempty(idxA), continue; end

        if ~isnan(asic_specs(ii).slope_manual)
            b_use = asic_specs(ii).slope_manual;
            src   = 'manual';
        else
            b_try = get_b_from_key(asic_specs(ii).slope_from_key);
            if isfinite(b_try)
                b_use = b_try;
                src   = asic_specs(ii).slope_from_key;
            else
                b_cpu = get_b_from_key('ucsb_cpu');
                if isfinite(b_cpu)
                    b_use = b_cpu;
                    src   = 'ucsb_cpu (fallback)';
                else
                    b_use = NaN;
                    src   = 'n/a';
                end
            end
        end

        series(idxA).b_override = b_use;
        series(idxA).b_source   = src;

        if isfinite(b_use)
            fprintf('%-22s : b = %.4f   (from %s)\n', series(idxA).label, b_use, src);
        else
            fprintf('%-22s : b = (no valid slope source)\n', series(idxA).label);
        end
    end
    fprintf('\n');

    fprintf('=== ASIC power-law fits with fixed slope (rho_E^f ~ A * t^b, net time) ===\n');
    for k = 1:numel(series)
        if ~series(k).isASIC, continue; end
        s = series(k);

        if ~isfinite(s.b_override)
            series(k).fit_ok = false;
            fprintf('%-22s : (no valid fit)\n', s.label);
            continue;
        end

        xf = s.x_fit_years;
        [Ak,mask_fit,ok] = powerlaw_fit_fixed_slope(xf, s.y, s.b_override, fit_min_pts_time);
        series(k).Ak       = Ak;
        series(k).bk       = s.b_override;
        series(k).mask_fit = mask_fit;
        series(k).fit_ok   = ok;

        if ok
            fprintf('%-22s : b = %.4f   (source: %s)\n', s.label, series(k).bk, series(k).b_source);
        else
            fprintf('%-22s : (no valid fit)\n', s.label);
        end
    end
    fprintf('\n');

    for k = 1:numel(series)
        s = series(k);
        if s.fit_ok && ~s.isRef && isfinite(y_target) && y_target > 0
            t_proj_net = (y_target / s.Ak)^(1/s.bk);
            t_proj_tot = t_proj_net + s.overhead_years;
            if isfinite(t_proj_tot) && t_proj_tot > 0
                series(k).t_proj = t_proj_tot;
                t_proj_all(end+1) = t_proj_tot;
            else
                series(k).t_proj = NaN;
            end
        end
    end
end

%% ----- FIGURE 2: Residual vs On-Chip Time (X=time) -----
shared_time_ticks  = [];
shared_resid_ticks = [];

if make_fig2 && ~isempty(series)
    figure('Name','Residual vs annealing time','Color','w');
    set(gcf,'Position',[120,120,980,700]); hold on;

    legendHandles2 = []; legendEntries2 = {};

    for k = 1:numel(series)
        s = series(k);
        if s.isASIC, continue; end
        h = errorbar(s.x_years, s.y, s.y - s.ylo, s.yhi - s.y, ...
            'LineStyle','none','Marker',s.marker, ...
            'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', s.color, ...
            'MarkerFaceColor', tint(s.color,face_alpha), ...
            'MarkerEdgeColor', s.color);
        if isprop(h,'CapSize'), h.CapSize = cap_size; end
        legendHandles2 = [legendHandles2, h];
        legendEntries2{end+1} = s.label;
    end

    if show_wc_projections
        for k = 1:numel(series)
            s = series(k);
            if ~s.fit_ok || any(strcmp(s.label, asic_hide)), continue; end

            xfit_net = s.x_fit_years(s.mask_fit);
            xfit_net = xfit_net(isfinite(xfit_net) & xfit_net>0);
            if numel(xfit_net) < 2, continue; end

            start_net = min(xfit_net);
            end_net   = max(xfit_net);

            if isfinite(s.t_proj) && s.t_proj > 0
                end_net = max(end_net, max(eps, s.t_proj - s.overhead_years));
            end
            if end_net <= start_net
                end_net = start_net * 10^(1/50);
            end

            tx_net = logspace(log10(start_net), log10(end_net), 250);
            yx     = s.Ak .* (tx_net .^ s.bk);
            tx_tot = tx_net + s.overhead_years;

            if s.isASIC, fit_ls = '--'; else, fit_ls = '-'; end

            plot(tx_tot, yx, fit_ls, 'LineWidth', 2, 'Color', s.color, 'HandleVisibility', 'off');

            if show_target_stars && ~s.isRef && isfinite(s.t_proj) && s.t_proj > 0 && isfinite(y_target) && y_target>0
                plot(s.t_proj, y_target, 'p', 'MarkerSize', marker_size, 'LineWidth', 2, ...
                    'MarkerFaceColor', s.color, 'MarkerEdgeColor', s.color, ...
                    'Color', s.color, 'HandleVisibility','off');
            end
        end
    end

    set(gca,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
    xlabel('Annealing time (per run)','FontSize',font_size,'FontWeight','bold');
    ylabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');
    legend(legendHandles2, legendEntries2, 'Location','northeast', ...
        'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    grid on; box on; set(gca,'FontName','Arial','LineWidth',1.0);
    ax2 = gca; ax2.XMinorTick='on'; ax2.YMinorTick='on';

    x_all_years = [];
    for k = 1:numel(series), x_all_years = [x_all_years; series(k).x_years(:)]; end
    if show_wc_projections && ~isempty(t_proj_all), x_all_years = [x_all_years(:); t_proj_all(:)]; end
    x_all_years = x_all_years(isfinite(x_all_years) & x_all_years>0);
    if ~isempty(x_all_years)
        L0 = log10(min(x_all_years)); L1 = log10(max(x_all_years)); dL = L1 - L0;
        xlim(ax2,[10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
    end
    yl = ylim(ax2); Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
    ylim(ax2,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);

    ticks_mandatory = [];
    for k = 1:numel(series)
        if any(strcmp(series(k).label, asic_hide)), continue; end
        if show_wc_projections && isfinite(series(k).t_proj) && series(k).t_proj > 0
            ticks_mandatory(end+1) = series(k).t_proj;
        else
            valid = isfinite(series(k).x_years) & series(k).x_years > 0;
            if any(valid), ticks_mandatory(end+1) = max(series(k).x_years(valid)); end
        end
    end
    if ~isempty(ticks_mandatory)
        min_custom = min(ticks_mandatory);
        candidates = 10.^(-9:3:3) ./ yr_s;   % filler ticks at round seconds, every third decade: 1 ns, 1 us, 1 ms, 1 s, 1000 s
        ticks_defaults = candidates(candidates < min_custom * 0.5);
        shared_time_ticks = unique([ticks_defaults, ticks_mandatory]);
    end

    if ~isempty(shared_time_ticks)
        xl = xlim(ax2);
        ticks_to_show = shared_time_ticks(shared_time_ticks >= xl(1) & shared_time_ticks <= xl(2));
        ticks_to_show = uniquetol(ticks_to_show, 1e-12, 'DataScale', 1);

        ticks_sec = ticks_to_show * yr_s;
        ticks_sec = round(ticks_sec, 3, 'significant');
        ticks_to_show = unique(ticks_sec / yr_s);
        ticks_to_show = sort(ticks_to_show);

        if numel(ticks_to_show) > 1
            logt = log10(ticks_to_show);
            keep = true(size(logt));
            last = logt(1);
            min_log_gap = 1;
            for ii = 2:numel(logt)
                if logt(ii) - last < min_log_gap
                    keep(ii) = false;
                else
                    last = logt(ii);
                end
            end
            ticks_to_show = ticks_to_show(keep);
        end

        set(ax2,'XTick', ticks_to_show, 'XTickLabel', make_mixed_labels_from_years(ticks_to_show));
        xtickangle(0);
    end

    shared_resid_ticks = decade_ticks_from_limits(ylim(ax2));
    if ~isempty(shared_resid_ticks)
        if tick_skip_energy > 1
            shared_resid_ticks = shared_resid_ticks(1:tick_skip_energy:end);
        end
        set(ax2,'YTick', shared_resid_ticks);
    end

    if ~isempty(shared_resid_ticks) && ~isempty(ax_fig1) && isvalid(ax_fig1)
        set(ax_fig1,'YTick', shared_resid_ticks);
    end

    % Dashed target lines ([] = single line at the lowest residual)
    if isempty(rho_targets_paper), rho_lines = y_target(isfinite(y_target) & y_target > 0); else, rho_lines = rho_targets_paper; end
    xl2 = xlim(ax2); yl2 = ylim(ax2); apx = getpixelposition(ax2);
    for r = rho_lines
        yline(ax2, r,'--','LineWidth',1.5,'Color',[0.3 0.3 0.3],'HandleVisibility','off');
        text(ax2, xl2(1)*(xl2(2)/xl2(1))^0.015, 1.06*r, sprintf('\\rho_E^* = %g', r), 'VerticalAlignment','bottom', ...
            'FontSize', font_size-8, 'FontWeight','bold', 'FontName','Arial');
    end
    for k = 1:numel(series)   % label along the projected ASIC line
        s = series(k);
        if ~s.isASIC || ~s.fit_ok || any(strcmp(s.label, asic_hide)), continue; end
        yc  = 10^mean(log10(yl2));
        xc  = (yc/s.Ak)^(1/s.bk) + s.overhead_years;
        ang = atand(s.bk * (apx(4)/diff(log10(yl2))) / (apx(3)/diff(log10(xl2))));
        text(ax2, xc, yc/1.15, 'ASIC (projected, exact)', 'Rotation', ang, 'HorizontalAlignment','center', ...
            'VerticalAlignment','top', 'FontSize', font_size-6, 'FontWeight','bold', 'FontName','Arial');
    end

    orient(gcf, 'landscape');
    print(gcf, 'Fig4b.pdf', '-dpdf', '-bestfit');
end

%% =================== FIGURE 3: On-Chip Time vs Residual (Y=time) ===================
if make_fig3 && ~isempty(series)
    figure('Name','Per-Run On-Chip Time vs Residual (UCSB + ASIC)','Color','w');
    set(gcf,'Position',[140,140,980,700]); hold on;

    legendHandles3 = []; legendEntries3 = {};

    for k = 1:numel(series)
        s = series(k);
        if s.isASIC, continue; end
        h = plot(s.y, s.x_years, ...
            'LineStyle','none','Marker',s.marker, ...
            'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', s.color, ...
            'MarkerFaceColor', tint(s.color,face_alpha), ...
            'MarkerEdgeColor', s.color);
        legendHandles3 = [legendHandles3, h];
        legendEntries3{end+1} = s.label;
    end

    if show_wc_projections
        for k = 1:numel(series)
            s = series(k);
            if ~s.fit_ok, continue; end

            xfit_net = s.x_fit_years(s.mask_fit);
            xfit_net = xfit_net(isfinite(xfit_net) & xfit_net>0);
            if numel(xfit_net) < 2, continue; end

            start_net = min(xfit_net);
            end_net   = max(xfit_net);

            if isfinite(s.t_proj) && s.t_proj > 0
                end_net = max(end_net, max(eps, s.t_proj - s.overhead_years));
            end
            if end_net <= start_net
                end_net = start_net * 10^(1/50);
            end

            tx_net = logspace(log10(start_net), log10(end_net), 250);
            y_res  = s.Ak .* (tx_net .^ s.bk);
            tx_tot = tx_net + s.overhead_years;

            if s.isASIC, fit_ls = '--'; else, fit_ls = '-'; end

            plot(y_res, tx_tot, fit_ls, 'LineWidth', 2, 'Color', s.color, 'HandleVisibility', 'off');

            if ~s.isRef && isfinite(s.t_proj) && s.t_proj>0 && isfinite(y_target) && y_target>0
                plot(y_target, s.t_proj, 'p', 'MarkerSize', marker_size, 'LineWidth', 2, ...
                    'MarkerFaceColor', s.color, 'MarkerEdgeColor', s.color, ...
                    'Color', s.color, 'HandleVisibility','off');
            end
        end
    end

    set(gca,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
    xlabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');
    ylabel('Annealing time (per run)','FontSize',font_size,'FontWeight','bold');
    legend(legendHandles3, legendEntries3, 'Location','best', ...
        'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    grid on; box on; set(gca,'FontName','Arial','LineWidth',1.0);
    ax3 = gca; ax3.XMinorTick='on'; ax3.YMinorTick='on';

    x_all_resid = [];
    for k = 1:numel(series), x_all_resid = [x_all_resid; series(k).y(:)]; end
    if show_wc_projections && isfinite(y_target) && y_target>0
        x_all_resid = [x_all_resid; y_target];
    end
    x_all_resid = x_all_resid(isfinite(x_all_resid) & x_all_resid>0);
    if ~isempty(x_all_resid)
        Lx0 = log10(min(x_all_resid)); Lx1 = log10(max(x_all_resid)); dLx = Lx1 - Lx0;
        xlim(ax3,[10^(Lx0 - dLx*(x_buffer_pct/100)), 10^(Lx1 + dLx*(x_buffer_pct/100))]);
    end
    set(ax3,'XDir','reverse');

    y_all_years = [];
    for k = 1:numel(series)
        s = series(k);
        y_all_years = [y_all_years; series(k).x_years(:)];
        if show_wc_projections && isfinite(s.t_proj) && s.t_proj>0
            y_all_years = [y_all_years; s.t_proj];
        end
    end
    y_all_years = y_all_years(isfinite(y_all_years) & y_all_years>0);
    if ~isempty(y_all_years)
        Ly0 = log10(min(y_all_years)); Ly1 = log10(max(y_all_years)); dLy = Ly1 - Ly0;
        ylim(ax3,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);
    end

    if ~isempty(shared_time_ticks)
        yl = ylim(ax3);
        ticks_y = shared_time_ticks(shared_time_ticks >= yl(1) & shared_time_ticks <= yl(2));
        ticks_y = uniquetol(ticks_y, 1e-12, 'DataScale', 1);
        ticks_sec = ticks_y * yr_s;
        ticks_sec = round(ticks_sec, 3, 'significant');
        ticks_y   = unique(ticks_sec / yr_s);
        ticks_y   = sort(ticks_y);

        if numel(ticks_y) > 1
            logt = log10(ticks_y);
            keep = true(size(logt));
            last = logt(1);
            min_log_gap = 1;
            for ii = 2:numel(logt)
                if logt(ii) - last < min_log_gap
                    keep(ii) = false;
                else
                    last = logt(ii);
                end
            end
            ticks_y = ticks_y(keep);
        end

        set(ax3,'YTick',ticks_y,'YTickLabel',make_mixed_labels_from_years(ticks_y));
    end

    ticks_x = decade_ticks_from_limits(xlim(ax3));
    if ~isempty(ticks_x)
        if tick_skip_energy > 1
            ticks_x = ticks_x(1:tick_skip_energy:end);
        end
        set(ax3,'XTick',ticks_x);
    end

    if isfinite(y_target) && y_target>0
        xline(y_target,'--','LineWidth',1.5,'Color',[0.3 0.3 0.3],'HandleVisibility','off');
    end

    orient(gcf, 'landscape');
    print(gcf, sprintf('annealing_time_vs_residual_L%d.pdf', instance_size), '-dpdf', '-bestfit');
end

%% =================== FIGURE 4: kappa_f vs (f_comm / f_pbit) ===================
% Requirements:
% - log-log
% - y-axis: slope, kappa_f  (define kappa_f = -b so it's positive)
% - x-axis: comm/p-bit freq ratio (f_comm / f_pbit)
% - plot power-law fit line (solid line)
% - legend: ONLY frequency (no "Exact"/"Overclocked")

if make_fig4 && ~isempty(mcs_series)
    ratio_x   = [];
    kappa_f   = [];
    lab4      = {};
    col4      = [];
    mk4       = {};

    for k = 1:numel(mcs_series)
        ms = mcs_series(k);

        % Only FPGA points
        if ~isfinite(ms.freq_MHz) || ms.freq_MHz <= 0
            continue;
        end

        [~, bk, ~, ok] = best_powerlaw_fit(ms.x(:), ms.y(:), fit_min_pts_mcs);
        if ~ok || ~isfinite(bk)
            continue;
        end

        kap = -bk;
        if ~(isfinite(kap) && kap > 0)
            continue;
        end

        ratio_x(end+1) = f_comm_MHz ./ ms.freq_MHz;
        kappa_f(end+1) = kap;

        lab4{end+1}   = pretty_freq_label(ms.freq_MHz);
        col4(end+1,:) = ms.color;
        mk4{end+1}    = ms.marker;
    end

    if ~isempty(ratio_x)
        [ratio_x, idxS] = sort(ratio_x(:));
        kappa_f = kappa_f(idxS);
        lab4    = lab4(idxS);
        col4    = col4(idxS,:);
        mk4     = mk4(idxS);

        figure('Name','kappa_f vs f_{comm}/f_{pbit}','Color','w');
        set(gcf,'Position',[160,160,980,700]); hold on;

        hPts = gobjects(1,numel(ratio_x));
        for i = 1:numel(ratio_x)
            hPts(i) = plot(ratio_x(i), kappa_f(i), ...
                'LineStyle','none', ...
                'Marker', mk4{i}, ...
                'MarkerSize', marker_size, ...
                'LineWidth', line_width, ...
                'Color', col4(i,:), ...
                'MarkerEdgeColor', col4(i,:), ...
                'MarkerFaceColor', tint(col4(i,:), face_alpha));
        end

        ax4 = gca;
        set(ax4,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
        xlabel('comm/p-bit freq ratio','FontSize',font_size,'FontWeight','bold');
        ylabel('slope, \kappa_f','FontSize',font_size,'FontWeight','bold');
        grid on; box on; set(ax4,'FontName','Arial','LineWidth',1.0);
        ax4.XMinorTick='on'; ax4.YMinorTick='on';

        [A4, alpha4, ok4] = powerlaw_fit_xy(ratio_x(:), kappa_f(:), fit_min_pts_kappa);
        if ok4
            tx = logspace(log10(min(ratio_x)), log10(max(ratio_x)), 250);
            ty = A4 .* (tx .^ alpha4);
            hFit = plot(tx, ty, '-', 'LineWidth', 2, 'Color', [0.3 0.3 0.3]);
            legend([hPts(:); hFit], [lab4(:); {'Power-law fit'}], ...
                'Location','best', 'FontSize',legend_fs, 'FontWeight','bold','Box','off');
        else
            legend(hPts, lab4, 'Location','best', 'FontSize',legend_fs, 'FontWeight','bold','Box','off');
        end

        xl = xlim(ax4);
        if all(isfinite(xl)) && all(xl>0)
            L0 = log10(xl(1)); L1 = log10(xl(2)); dL = L1 - L0;
            if dL == 0, dL = 1; end
            xlim(ax4,[10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
        end

        yl = ylim(ax4);
        if all(isfinite(yl)) && all(yl>0)
            Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
            if dLy == 0, dLy = 1; end
            ylim(ax4,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);
        end

        orient(gcf,'landscape');
        print(gcf, sprintf('kappa_vs_freq_ratio_L%d.pdf', instance_size), '-dpdf', '-bestfit');
    else
        fprintf('=== FIG 4: No valid FPGA slopes found to plot. ===\n');
    end
end

%% ========= Exact inversion & tables =========
targets = 0.00:0.0001:0.1;

if exist('mcs_series','var') && ~isempty(mcs_series)
    fprintf('\n=== MCS required to reach targets (exact inversion of plotted curves) ===\n');
    for k = 1:numel(mcs_series)
        ms = mcs_series(k);
        x_at = inv_x_for_targets_loglog(ms.x, ms.y, targets);
        fprintf('%-18s : ', ms.label);
        for t = 1:numel(targets)
            if isfinite(x_at(t))
                fprintf('%s @ %.4g  ', fmt_sweeps(x_at(t)), targets(t));
            else
                fprintf('n/a @ %.4g  ', targets(t));
            end
        end
        fprintf('\n');
    end
end

if exist('series','var') && ~isempty(series)
    fprintf('\n=== On-chip time per run to reach targets (exact inversion of plotted curves) ===\n');
    for k = 1:numel(series)
        s = series(k);
        x_at_years = inv_x_for_targets_loglog(s.x_years, s.y, targets);
        labels = make_mixed_labels_from_years(x_at_years);
        fprintf('%-22s : ', s.label);
        for t = 1:numel(targets)
            if isfinite(x_at_years(t))
                fprintf('%s @ %.4g  ', labels{t}, targets(t));
            else
                fprintf('n/a @ %.4g  ', targets(t));
            end
        end
        fprintf('\n');
    end
end
fprintf('\n');

%% === New Table: FPGA 50 MHz vs 0.1 MHz Benchmark ===
idx_fpga01 = find(strcmp({series.key}, 'fpga_0.10'), 1);
idx_fpga50 = find(strcmp({series.key}, 'fpga_50.00'), 1);

if ~isempty(idx_fpga01) && ~isempty(idx_fpga50)
    t_01 = inv_x_for_targets_loglog(series(idx_fpga01).x_years, series(idx_fpga01).y, targets);
    t_50 = inv_x_for_targets_loglog(series(idx_fpga50).x_years, series(idx_fpga50).y, targets);

    speedup = t_01 ./ t_50;

    fprintf('=== DSIM-1: overclocked (50 MHz) versus conservative (0.1 MHz) ===\n');
    hdr = sprintf('%-10s | %-15s | %-15s | %-10s\n', 'Target', 'Time(0.1M)', 'Time(50M)', 'Speedup');
    fprintf('%s', hdr);
    fprintf('%s\n', repmat('-', 1, numel(hdr)-1));

    lbl_01 = make_mixed_labels_from_years(t_01);
    lbl_50 = make_mixed_labels_from_years(t_50);

    for t = 1:numel(targets)
        s_spd = fmt_factor(speedup(t));
        fprintf('%-10.4g | %-15s | %-15s | %-10s\n', targets(t), lbl_01{t}, lbl_50{t}, s_spd);
    end
    fprintf('\n');
else
    fprintf('\nCannot generate 50 vs 0.1 comparison: One or both series are not plotted.\n');
end

%% =================== SUPPLEMENTARY TABLE S3: PROJECTED ASIC ROW ===================
% Time to rho* = 0.005 read from the plotted 100 MHz ASIC line of Fig. 4b, and the GPU
% time from the measured GPU points (log-log interpolation, as in the table).
rho_table = 0.005;                 % target of Supplementary Table S3
P_gpu_W   = 148;                   % GPU power in Supplementary Table S3
P_asic_W  = 5.5;                   % projected ASIC power in Supplementary Table S3
k_asic = find(strcmp({series.label}, 'ASIC (100 MHz)'), 1);
s_asic = series(k_asic);
t_asic = ((rho_table/s_asic.Ak)^(1/s_asic.bk) + s_asic.overhead_years) * yr_s;
t_gpu  = inv_x_for_targets_loglog(S.GPU.x(:)', S.GPU.y(:)', rho_table) * gpu_seconds_per_mcs;
fprintf('\n=== Supplementary Table S3, projected ASIC row (rho* = %.3g) ===\n', rho_table);
fprintf('GPU time to target     : %.4g s\n', t_gpu);
fprintf('ASIC time to target    : %.4g ms\n', 1e3*t_asic);
fprintf('Speedup vs GPU         : %.0f x\n', t_gpu/t_asic);
fprintf('GPU energy to target   : %.4g kJ\n', 1e-3*P_gpu_W*t_gpu);
fprintf('ASIC energy to target  : %.3g J\n', P_asic_W*t_asic);
fprintf('Energy saving vs GPU   : %.0f x\n\n', (P_gpu_W*t_gpu)/(P_asic_W*t_asic));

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
    if nargin < 3, min_pts = 2; end   % default = 2
    x = x(:); y = y(:);
    mask_valid = isfinite(x) & x>0 & isfinite(y) & y>0;
    mask_best  = false(size(x));
    if nnz(mask_valid) < min_pts, return; end
    xv = x(mask_valid); yv = y(mask_valid);

    if numel(unique(xv)) < 2, return; end  % need at least 2 distinct x

    Lx = log10(xv); Ly = log10(yv);
    p  = polyfit(Lx, Ly, 1);
    bk = p(1); Ak = 10^(p(2));

    % rule: require decay
    if ~(isfinite(bk) && bk < 0), Ak = NaN; bk = NaN; return; end

    mask_best(mask_valid) = true;
    ok = true;
end

function [Ak,mask_best,ok] = powerlaw_fit_fixed_slope(x, y, bk_fixed, min_pts)
    ok = false; Ak = NaN;
    if nargin < 4, min_pts = 2; end   % default = 2
    x = x(:); y = y(:);
    mask_valid = isfinite(x) & x>0 & isfinite(y) & y>0;
    mask_best  = false(size(x));
    if nnz(mask_valid) < min_pts, return; end
    if ~(isfinite(bk_fixed) && bk_fixed < 0), return; end

    xv = x(mask_valid); yv = y(mask_valid);
    if numel(unique(xv)) < 2, return; end

    Lx = log10(xv); Ly = log10(yv);
    a = mean(Ly - bk_fixed.*Lx);
    Ak = 10.^a;

    if ~isfinite(Ak) || Ak<=0, Ak = NaN; return; end
    mask_best(mask_valid) = true;
    ok = true;
end

function b = local_get_b_from_series_key(series, keystr)
    b = NaN;
    idx = find(strcmp({series.key}, keystr), 1);
    if isempty(idx), return; end
    if isfield(series(idx),'fit_ok') && series(idx).fit_ok && isfinite(series(idx).bk)
        b = series(idx).bk;
    end
end

function labels = make_mixed_labels_from_years(ticks_y)
    yr = 365.2425*24*3600; mo = 30.436875*24*3600; d=24*3600; h=3600; mn=60;
    ms = 1e-3; us = 1e-6; ns = 1e-9;
    labels = cell(size(ticks_y));
    for i = 1:numel(ticks_y)
        sec = ticks_y(i)*yr;
        if      ~isfinite(sec) || sec<=0, labels{i} = 'n/a'; continue; end
        if      sec >= yr,  u = sec/yr;  sfx = 'y';
        elseif  sec >= mo,  u = sec/mo;  sfx = 'mo';
        elseif  sec >= d,   u = sec/d;   sfx = 'd';
        elseif  sec >= h,   u = sec/h;   sfx = 'h';
        elseif  sec >= mn,  u = sec/mn;  sfx = 'm';
        elseif  sec >= 1,   u = sec;     sfx = 's';
        elseif  sec >= ms,  u = sec/ms;  sfx = 'ms';
        elseif  sec >= us,  u = sec/us;  sfx = [char(181) 's'];
        else                u = sec/ns;  sfx = 'ns';
        end
        labels{i} = [fmt_short(u) sfx];
    end
end

function s = fmt_short(x)
    if ~isfinite(x) || x<=0, s="n/a"; return; end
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

function xs = inv_x_for_targets_loglog(x, y, targets)
    targets = targets(:).';
    xs = NaN(size(targets));
    mask = isfinite(x) & x>0 & isfinite(y) & (y>=0);
    x = x(mask); y = y(mask);
    if numel(x) < 2, return; end
    [x, idx] = sort(x(:)); y = y(idx);
    y_env = y;
    for i = 2:numel(y_env)
        y_env(i) = min(y_env(i-1), y_env(i));
    end
    pos = y_env(y_env>0);
    if isempty(pos), return; end
    y_min_pos = min(pos);
    y_eps = max(1e-16, 0.1*y_min_pos);
    y_env(y_env<=0) = y_eps;
    lx = log10(x); ly = log10(y_env);
    keep = true(size(ly));
    for i = 2:numel(ly)
        if ly(i) >= ly(i-1)
            keep(i-1) = false;
        end
    end
    lx = lx(keep); ly = ly(keep);
    if numel(lx) < 2, return; end
    ly_min = min(ly); ly_max = max(ly);
    for t = 1:numel(targets)
        lt = log10(targets(t));
        if lt >= ly_max
            xs(t) = NaN;
        elseif lt <= ly_min
            lx1 = lx(end-1); lx2 = lx(end);
            ly1 = ly(end-1); ly2 = ly(end);
            if ly2 == ly1
                lxt = lx2 + (lt - ly2);
            else
                slope = (lx2 - lx1) / (ly2 - ly1);
                lxt = lx2 + slope * (lt - ly2);
            end
            xs(t) = 10.^lxt;
        else
            lxt = interp1(ly, lx, lt, 'linear');
            xs(t) = 10.^lxt;
        end
    end
end

function s = fmt_sweeps(n)
    if ~isfinite(n) || n<=0, s = 'n/a'; return; end
    k = round(log10(n));
    if abs(n - 10^k) <= 0.015*10^k
        s = sprintf('10^%d', k);
    else
        if n >= 1e6
            s = sprintf('%.3g', n);
        else
            s = sprintf('%.0f', n);
        end
    end
end

function s = fmt_factor(f)
    if ~isfinite(f) || f<=0
        s = 'n/a';
    else
        if f >= 1000
            s = sprintf('%.3g×', f);
        elseif f >= 100
            s = sprintf('%.1f×', f);
        elseif f >= 10
            s = sprintf('%.2f×', f);
        else
            s = sprintf('%.3f×', f);
        end
    end
end

function tf = local_startsWith(str, prefix)
    if iscell(str)
        tf = cellfun(@(s) strncmp(s, prefix, numel(prefix)), str);
    else
        tf = strncmp(str, prefix, numel(prefix));
    end
end

function lbl = pretty_freq_label(fMHz)
    if ~isfinite(fMHz) || fMHz <= 0
        lbl = 'n/a';
        return;
    end
    if abs(fMHz - round(fMHz)) < 1e-9
        lbl = sprintf('%.0f MHz', fMHz);
    else
        lbl = sprintf('%.2f MHz', fMHz);
        lbl = regexprep(lbl,'0+ MHz',' MHz');
        lbl = regexprep(lbl,'\. MHz',' MHz');
    end
end

function [A,alpha,ok] = powerlaw_fit_xy(x, y, min_pts)
    if nargin < 3, min_pts = 2; end   % default = 2
    ok = false; A = NaN; alpha = NaN;

    x = x(:); y = y(:);
    m = isfinite(x) & x>0 & isfinite(y) & y>0;
    if nnz(m) < min_pts, return; end

    x2 = x(m); y2 = y(m);
    if numel(unique(x2)) < 2, return; end

    lx = log10(x2);
    ly = log10(y2);

    p = polyfit(lx, ly, 1);
    alpha = p(1);
    A = 10^(p(2));

    ok = isfinite(A) && A>0 && isfinite(alpha);
end
