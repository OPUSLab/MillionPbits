% =====================================================================
% plot_Fig5.m  -  Fig. 5a and Fig. 5b: residual energy versus sweeps and versus annealing time at one million p-bits (DSIM-2, L = 100).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_Fig5
% =====================================================================
clc; clearvars; close all;
rng(1234)

%% =================== GLOBAL SWITCHES ===================
enable_asic_projection = true;  % master switch: enable/disable ASIC projections

%% =================== FIT CONTROL ===================
min_fit_pts = 3;  % MINIMUM number of points required for any power-law fit

%% =================== FIGURE GENERATION SWITCHES ===================
make_fig1 = true;   % Plot Residual vs MCS (Figure 1)
make_fig2 = true;   % Plot Residual vs On-chip time (Figure 2)
make_fig3 = false;   % Plot On-chip time vs Residual (Figure 3)

%% =================== USER SWITCHES ===================
plot_mcs = struct( ...
    'ucsb_gpu',  true, ...
    'ucsb_cpu',  false, ...
    'siemens',   true ...
);
plot_wc = struct( ...
    'ucsb_gpu',  false, ...
    'ucsb_cpu',  false, ...
    'siemens',   true ...
);
plot_wc_swapped = struct( ...
    'siemens',   true ...
);

show_wc_projections = true;   % compute projections + stars + extend fits to stars
show_target_stars   = false;  % stars at the target
show_mcs_fits = true;         % power-law fits on FIGURE 1

%% =================== TICK CONTROL ===================
tick_skip_time   = 4;
tick_skip_energy = 1;  % can be used to decimate residual ticks if desired

%% =================== CHOOSE WHICH SIEMENS FREQS TO SHOW ===================
siemens_freq_whitelist_mcs = [2.00,6];   % or []
siemens_freq_whitelist_wc  = [2.00,6];   % or []
freq_tol = 1e-6;

%% =================== CHOOSE WHICH SWEEPS TO KEEP ===================
sweep_whitelist = [1e2 1e3 1e4 1e5 1e6 1e7];

%% =================== USER PARAMETERS ===================
instance_size = 100;  num_pbits = instance_size^3; %#ok<NASGU>
wallclock_inputs_file = sprintf('./data/residual_energy_L%d.mat', instance_size);

% -------- Per-run timing --------
gpu_seconds_per_mcs = 9.392e-6;
gpu_overhead_sec    = 0.225;

cpu_seconds_per_mcs = 9.26938e-4;
cpu_overhead_sec    = 0.008497;

siemens_overhead_sec = 0*2;

% ============ ASIC projections via struct (two lines) ============
% Slopes taken from 1 MHz (2.00 MHz raw) and 3 MHz (6.00 MHz raw) Siemens,
% but ASIC frequencies are 100 MHz and 300 MHz.
asic_specs = [ ...
    struct('key','asic_100MHz', 'label','ASIC (100 MHz)', ...
           'freq_MHz',100, 'src_freq_MHz',2.00, 'slope_manual',NaN), ...
    struct('key','asic_300MHz', 'label','ASIC (300 MHz)', ...
           'freq_MHz',300, 'src_freq_MHz',2.00, 'slope_manual',NaN) ...
];
asic_hide = {'ASIC (300 MHz)'};   % used for the axis range only
asic_overhead_sec = 0*2.19;

% Axis padding (percent, log-space)
y_buffer_pct  = 15;
x_buffer_pct  = 10;

rho_targets_paper = [0.05, 0.01];   % dashed target lines of Fig. 5b

%% =================== STYLES ===================
font_size   = 24;
legend_fs   = 24;

% marker + errorbar sizing
marker_size = 12;     % bigger markers
line_width  = 1.5;    % error bars / marker stroke
cap_size    = 6;      % errorbar caps

col_gpu  = [0.85, 0.325, 0.098]; % GPU orange
col_cpu2 = [0.25, 0.25, 0.25];   % CPU dark gray
col_asic = [0.00, 0.60, 0.00];   % ASIC green

Siemens_colors = [ ...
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

% Face tint: lighter inside, darker edge
face_alpha = 0.4;  % 0 = white, 1 = original color
tint = @(c,a) (1-a)*[1 1 1] + a*c;

%% =================== LOAD FROM THE EXPORTED MAT ===================
if ~exist(wallclock_inputs_file,'file')
    error('Export MAT not found: %s', wallclock_inputs_file);
end
data = load(wallclock_inputs_file);
WI = data.WallclockInputs;

if ~isfield(WI,'Siemens')
    error('No Siemens field found in WallclockInputs.');
end
S_siemens = WI.Siemens;

if isfield(S_siemens,'x')
    sweep_values = S_siemens.x(:).';
elseif isfield(WI,'sweep_values')
    sweep_values = WI.sweep_values(:).';
else
    error('No sweep grid for Siemens found in export.');
end

%% =================== FILTER: KEEP ONLY WHITELISTED SWEEPS ===================
sweep_keep_mask = true(size(sweep_values));
if ~isempty(sweep_whitelist)
    sweep_keep_mask = ismember(sweep_values, sweep_whitelist);
    sweep_values = sweep_values(sweep_keep_mask);
end

%% --------- UCSB CPU/GPU data ----------
S_ucsb = [];
if isfield(WI,'UCSB')
    S_ucsb = WI.UCSB;
    if ~isfield(S_ucsb,'CPU') && isfield(S_ucsb,'CPU_x')
        CPU = struct();
        CPU.x       = S_ucsb.CPU_x;
        CPU.y       = S_ucsb.CPU_y;
        CPU.y_lower = S_ucsb.CPU_y_lower;
        CPU.y_upper = S_ucsb.CPU_y_upper;
        S_ucsb.CPU  = CPU;
    end
    if ~isfield(S_ucsb,'GPU') && isfield(S_ucsb,'GPU_x')
        GPU = struct();
        GPU.x       = S_ucsb.GPU_x;
        GPU.y       = S_ucsb.GPU_y;
        GPU.y_lower = S_ucsb.GPU_y_lower;
        GPU.y_upper = S_ucsb.GPU_y_upper;
        S_ucsb.GPU  = GPU;
    end
end
hasCPU = ~isempty(S_ucsb) && isfield(S_ucsb,'CPU') && all(isfield(S_ucsb.CPU,{'x','y','y_lower','y_upper'}));
hasGPU = ~isempty(S_ucsb) && isfield(S_ucsb,'GPU') && all(isfield(S_ucsb.GPU,{'x','y','y_lower','y_upper'}));

%% =================== AVAILABLE & REQUESTED SIEMENS FREQS ===================
if ~isfield(S_siemens,'freqs_MHz') || isempty(S_siemens.freqs_MHz)
    error('Siemens.freqs_MHz is missing or empty in export.');
end
all_freqs = unique(sort(S_siemens.freqs_MHz(:).'));

if plot_mcs.siemens
    if isempty(siemens_freq_whitelist_mcs)
        want_freqs_mcs = all_freqs;
    else
        want_freqs_mcs = [];
        for f = siemens_freq_whitelist_mcs
            [dmin, idx] = min(abs(all_freqs - f));
            if dmin <= freq_tol
                want_freqs_mcs(end+1) = all_freqs(idx); %#ok<AGROW>
            end
        end
        want_freqs_mcs = unique(want_freqs_mcs);
    end
else
    want_freqs_mcs = [];
end

if plot_wc.siemens || plot_wc_swapped.siemens
    if isempty(siemens_freq_whitelist_wc)
        want_freqs_wc = all_freqs;
    else
        want_freqs_wc = [];
        for f = siemens_freq_whitelist_wc
            [dmin, idx] = min(abs(all_freqs - f));
            if dmin <= freq_tol
                want_freqs_wc(end+1) = all_freqs(idx); %#ok<AGROW>
            end
        end
        want_freqs_wc = unique(want_freqs_wc);
    end
else
    want_freqs_wc = [];
end

freq_to_style_idx = containers.Map('KeyType','char','ValueType','int32');
for i = 1:numel(all_freqs)
    freq_to_style_idx(sprintf('%.2f', all_freqs(i))) = i;
end
get_siemens_style = @(fMHz) deal( ...
    next_marker( freq_to_style_idx(sprintf('%.2f', fMHz)) ), ...
    Siemens_colors( mod(freq_to_style_idx(sprintf('%.2f', fMHz))-1, size(Siemens_colors,1)) + 1, :) ...
);

should_process_mcs = plot_mcs.ucsb_gpu || plot_mcs.ucsb_cpu || (~isempty(want_freqs_mcs) && plot_mcs.siemens);
should_process_wc  = plot_wc.ucsb_gpu  || plot_wc.ucsb_cpu  || (~isempty(want_freqs_wc)  && plot_wc.siemens) || (plot_wc_swapped.siemens && ~isempty(want_freqs_wc));

%% =================== FIGURE 1: MCS plot (Residual vs MCS) ===================
mcs_series = struct('freq',{},'label',{},'x',{},'y',{},'color',{},'marker',{});
fig1 = []; ax1 = [];

if should_process_mcs
    if make_fig1
        fig1 = figure('Name','Residual vs Annealing Time (MCS)','Color','w');
        set(fig1,'Position',[100,100,980,700]); hold on;
        ax1 = gca;
    end
    legendHandles1 = []; legendEntries1 = {};
    x_mcs_all = [];

    % ---- 1) UCSB GPU ----
    if hasGPU && plot_mcs.ucsb_gpu
        xx_gpu  = S_ucsb.GPU.x(:).';
        yy_gpu  = S_ucsb.GPU.y(:).';
        ylo_gpu = S_ucsb.GPU.y_lower(:).';
        yhi_gpu = S_ucsb.GPU.y_upper(:).';
        if ~isempty(sweep_whitelist)
            msk = ismember(xx_gpu, sweep_values);
            xx_gpu  = xx_gpu(msk);
            yy_gpu  = yy_gpu(msk);
            ylo_gpu = ylo_gpu(msk);
            yhi_gpu = yhi_gpu(msk);
        end
        if make_fig1
            h_gpu = errorbar(xx_gpu, yy_gpu, yy_gpu - ylo_gpu, yhi_gpu - yy_gpu, ...
                'LineStyle','none','Marker','d', ...
                'LineWidth', line_width, 'MarkerSize', marker_size, ...
                'Color', col_gpu, ...
                'MarkerFaceColor', tint(col_gpu,face_alpha), ...
                'MarkerEdgeColor', col_gpu);
            if isprop(h_gpu,'CapSize'), h_gpu.CapSize = cap_size; end
            legendHandles1(end+1) = h_gpu; %#ok<AGROW>
            legendEntries1{end+1} = 'GPU (exact)'; %#ok<AGROW>
        end
        mcs_series(end+1) = struct('freq',NaN,'label','GPU (exact)','x',xx_gpu,'y',yy_gpu,'color',col_gpu,'marker','d'); %#ok<SAGROW>
        x_mcs_all = [x_mcs_all, xx_gpu]; %#ok<AGROW>
    end

    % ---- 2) UCSB CPU ----
    if hasCPU && plot_mcs.ucsb_cpu
        xx_cpu  = S_ucsb.CPU.x(:).';
        yy_cpu  = S_ucsb.CPU.y(:).';
        ylo_cpu = S_ucsb.CPU.y_lower(:).';
        yhi_cpu = S_ucsb.CPU.y_upper(:).';
        if ~isempty(sweep_whitelist)
            msk = ismember(xx_cpu, sweep_values);
            xx_cpu  = xx_cpu(msk);
            yy_cpu  = yy_cpu(msk);
            ylo_cpu = ylo_cpu(msk);
            yhi_cpu = yhi_cpu(msk);
        end
        if make_fig1
            h_cpu = errorbar(xx_cpu, yy_cpu, yy_cpu - ylo_cpu, yhi_cpu - yy_cpu, ...
                'LineStyle','none','Marker','s', ...
                'LineWidth', line_width, 'MarkerSize', marker_size, ...
                'Color', col_cpu2, ...
                'MarkerFaceColor', tint(col_cpu2,face_alpha), ...
                'MarkerEdgeColor', col_cpu2);
            if isprop(h_cpu,'CapSize'), h_cpu.CapSize = cap_size; end
            legendHandles1(end+1) = h_cpu; %#ok<AGROW>
            legendEntries1{end+1} = 'CPU'; %#ok<AGROW>
        end
        mcs_series(end+1) = struct('freq',NaN,'label','CPU','x',xx_cpu,'y',yy_cpu,'color',col_cpu2,'marker','s'); %#ok<SAGROW>
        x_mcs_all = [x_mcs_all, xx_cpu]; %#ok<AGROW>
    end

    % ---- 3) Siemens freqs ----
    if plot_mcs.siemens && ~isempty(want_freqs_mcs)
        for i = 1:numel(all_freqs)
            f = all_freqs(i);
            if ~ismembertol(f, want_freqs_mcs, freq_tol), continue; end
            fld = strrep(sprintf('f_%0.2fMHz', f),'.','p');
            if ~isfield(S_siemens, fld)
                warning('Missing field S_siemens.%s for freq %.2f MHz. Skipping.', fld, f);
                continue;
            end
            xx = sweep_values;
            yy_full  = S_siemens.(fld).y(:).';
            ylo_full = S_siemens.(fld).y_lower(:).';
            yhi_full = S_siemens.(fld).y_upper(:).';
            yy  = yy_full(sweep_keep_mask);
            ylo = ylo_full(sweep_keep_mask);
            yhi = yhi_full(sweep_keep_mask);

            [mk,col] = get_siemens_style(f);

            if abs(f - 2.00) <= freq_tol
                lbl = 'DSIM-2 (exact)';
            elseif abs(f - 6.00) <= freq_tol
                lbl = 'Overclocked DSIM-2 (inexact)';
            else
                lbl = sprintf('Overclocked (%.2f MHz)', f/2);
            end

            if make_fig1
                h = errorbar(xx, yy, yy - ylo, yhi - yy, ...
                    'LineStyle','none','Marker',mk, ...
                    'LineWidth', line_width, 'MarkerSize', marker_size, ...
                    'Color', col, ...
                    'MarkerFaceColor', tint(col,face_alpha), ...
                    'MarkerEdgeColor', col);
                if isprop(h,'CapSize'), h.CapSize = cap_size; end
                legendHandles1(end+1) = h; %#ok<AGROW>
                legendEntries1{end+1} = lbl; %#ok<AGROW>
            end
            x_mcs_all = [x_mcs_all, xx]; %#ok<AGROW>
            mcs_series(end+1) = struct('freq',f,'label',lbl,'x',xx,'y',yy,'color',col,'marker',mk); %#ok<SAGROW>
        end
    end

    if make_fig1
        set(ax1,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
        xlabel('Number of sweeps','FontSize',font_size,'FontWeight','bold');
        ylabel('Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');
        if ~isempty(legendHandles1)
            legend(legendHandles1, legendEntries1, 'Location','northeast', ...
                'FontSize',legend_fs, 'FontWeight','bold','Box','off');
        end
        grid on; box on; set(ax1,'FontName','Arial','LineWidth',1.0);
        ax1.XMinorTick='on'; ax1.YMinorTick='on';
        xticks(ax1, sweep_values);
        xtickangle(0)

        % --- LOG-space symmetric padding for MCS ---
        x_mcs_all = x_mcs_all(isfinite(x_mcs_all) & x_mcs_all>0);
        if ~isempty(x_mcs_all)
            xmin = min(x_mcs_all); xmax = max(x_mcs_all);
            L0 = log10(xmin); L1 = log10(xmax); dL = L1 - L0;
            xlim(ax1, [10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
        end
        yl = ylim(ax1); Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
        ylim(ax1, [10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);

        % --- DECADE residual ticks ONLY from padded ylim (does not affect padding) ---
        ticks_y1 = decade_ticks_from_limits(ylim(ax1));
        if tick_skip_energy > 1 && ~isempty(ticks_y1)
            ticks_y1 = ticks_y1(1:tick_skip_energy:end);
        end
        if ~isempty(ticks_y1), set(ax1,'YTick',ticks_y1); end

        % ========= FIGURE 1: slopes + fits =========
        if ~isempty(mcs_series)
            fprintf('=== L=%d: Power-law fits on MCS plot (rho_E^f ~ A * sweeps^b) ===\n', instance_size);
            for k = 1:numel(mcs_series)
                ms = mcs_series(k);
                [Ak,bk,mask_fit,ok] = best_powerlaw_fit(ms.x, ms.y, min_fit_pts);

                if ok
                    fprintf('%-25s : b = %.4f\n', ms.label, bk);
                else
                    fprintf('%-25s : (no valid fit)\n', ms.label);
                end

                if show_mcs_fits && ok
                    xfit = ms.x(mask_fit);
                    xfit = xfit(isfinite(xfit) & xfit>0);
                    if numel(xfit) >= 2
                        tx = logspace(log10(min(xfit)), log10(max(xfit)), 200);
                        ty = Ak .* (tx .^ bk);
                        plot(ax1, tx, ty, '-', 'Color', ms.color, 'LineWidth', 2, 'HandleVisibility','off');
                        if contains(ms.label, 'DSIM')   % slope label along the fitted line
                            xc  = 10^mean(log10([min(xfit) max(xfit)]));
                            apx = getpixelposition(ax1);
                            ang = atand(bk * (apx(4)/diff(log10(ylim(ax1)))) / (apx(3)/diff(log10(xlim(ax1)))));
                            if contains(ms.label, 'Overclocked'), va = 'bottom'; yo = 1.25; else, va = 'top'; yo = 1/1.25; end
                            text(ax1, xc, yo*Ak*xc^bk, sprintf('\\kappa_f \\approx %.2f', -bk), 'Rotation', ang, ...
                                'HorizontalAlignment','center', 'VerticalAlignment', va, ...
                                'FontSize', font_size, 'FontWeight','bold', 'FontName','Arial');
                        end
                    end
                end
            end
            fprintf('\n');
        else
            fprintf('=== L=%d: Power-law fits on MCS plot: (no MCS series built) ===\n\n', instance_size);
        end

        orient(gcf, 'landscape');
        print(gcf, 'Fig5a.pdf', '-dpdf', '-bestfit');
    end
end

%% =================== DATA PREPARATION: Wall-Clock plots (Per-Run) ===================
yr_s = 365.2425*24*3600;
series = struct('freq',{},'label',{},'x_years',{},'x_fit_years',{},'overhead_years',{}, ...
                'y',{},'ylo',{},'yhi',{},'color',{},'marker',{},'isRef',{}, ...
                'Ak',{},'bk',{},'mask_fit',{},'fit_ok',{},'t_proj',{},'y_star',{},'t_meas',{}, ...
                'isASIC',{});

if should_process_wc
    % ---- 1) GPU ----
    if hasGPU && plot_wc.ucsb_gpu
        sweeps_gpu = S_ucsb.GPU.x(:).';
        y_gpu      = S_ucsb.GPU.y(:).';
        ylo_gpu    = S_ucsb.GPU.y_lower(:).';
        yhi_gpu    = S_ucsb.GPU.y_upper(:).';
        if ~isempty(sweep_whitelist)
            msk = ismember(sweeps_gpu, sweep_values);
            sweeps_gpu = sweeps_gpu(msk);
            y_gpu      = y_gpu(msk);
            ylo_gpu    = ylo_gpu(msk);
            yhi_gpu    = yhi_gpu(msk);
        end
        t_gpu_sec    = gpu_overhead_sec + gpu_seconds_per_mcs .* sweeps_gpu;
        x_gpu_years  = t_gpu_sec / yr_s;
        over_gpu_yrs = gpu_overhead_sec / yr_s;
        x_gpu_net    = max(x_gpu_years - over_gpu_yrs, eps);
        series(end+1) = struct( ...
            'freq', NaN, 'label', 'GPU (exact)', ...
            'x_years', x_gpu_years, 'x_fit_years', x_gpu_net, 'overhead_years', over_gpu_yrs, ...
            'y', y_gpu, 'ylo', ylo_gpu, 'yhi', yhi_gpu, ...
            'color', col_gpu, 'marker', 'd', ...
            'isRef', false, ...
            'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, ...
            't_proj', NaN, 'y_star', NaN, 't_meas', NaN, ...
            'isASIC', false );
    end

    % ---- 2) CPU ----
    if hasCPU && plot_wc.ucsb_cpu
        sweeps_cpu = S_ucsb.CPU.x(:).';
        y_cpu      = S_ucsb.CPU.y(:).';
        ylo_cpu    = S_ucsb.CPU.y_lower(:).';
        yhi_cpu    = S_ucsb.CPU.y_upper(:).';
        if ~isempty(sweep_whitelist)
            msk = ismember(sweeps_cpu, sweep_values);
            sweeps_cpu = sweeps_cpu(msk);
            y_cpu      = y_cpu(msk);
            ylo_cpu    = ylo_cpu(msk);
            yhi_cpu    = yhi_cpu(msk);
        end
        t_cpu_sec    = cpu_overhead_sec + cpu_seconds_per_mcs .* sweeps_cpu;
        x_cpu_years  = t_cpu_sec / yr_s;
        over_cpu_yrs = cpu_overhead_sec / yr_s;
        x_cpu_net    = max(x_cpu_years - over_cpu_yrs, eps);
        series(end+1) = struct( ...
            'freq', NaN, 'label', 'CPU', ...
            'x_years', x_cpu_years, 'x_fit_years', x_cpu_net, 'overhead_years', over_cpu_yrs, ...
            'y', y_cpu, 'ylo', ylo_cpu, 'yhi', yhi_cpu, ...
            'color', col_cpu2, 'marker', 's', ...
            'isRef', false, ...
            'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, ...
            't_proj', NaN, 'y_star', NaN, 't_meas', NaN, ...
            'isASIC', false );
    end

    % ---- 3) Siemens ----
    if (plot_wc.siemens || plot_wc_swapped.siemens) && ~isempty(want_freqs_wc)
        for i = 1:numel(all_freqs)
            f = all_freqs(i);
            if ~ismembertol(f, want_freqs_wc, freq_tol), continue; end
            fld = strrep(sprintf('f_%0.2fMHz', f),'.','p');
            if ~isfield(S_siemens, fld)
                warning('Missing field S_siemens.%s for freq %.2f MHz (wall-clock). Skipping.', fld, f);
                continue;
            end
            sweeps = sweep_values(:).';
            y_full   = S_siemens.(fld).y(:).';
            ylo_full = S_siemens.(fld).y_lower(:).';
            yhi_full = S_siemens.(fld).y_upper(:).';
            y   = y_full(sweep_keep_mask);
            ylo = ylo_full(sweep_keep_mask);
            yhi = yhi_full(sweep_keep_mask);

            t_sec        = siemens_overhead_sec + sweeps./(f/2*1e6);
            x_years      = t_sec / yr_s;
            overhead_yr  = siemens_overhead_sec / yr_s;
            x_net_years  = max(x_years - overhead_yr, eps);

            [mk,col] = get_siemens_style(f);

            if abs(f - 2.00) <= freq_tol
                lbl = 'DSIM-2 (exact)';
            elseif abs(f - 6.00) <= freq_tol
                lbl = 'Overclocked DSIM-2 (inexact)';
            else
                lbl = sprintf('Overclocked (%.2f MHz)', f/2);
            end

            series(end+1) = struct( ...
                'freq', f, 'label', lbl, ...
                'x_years', x_years, 'x_fit_years', x_net_years, 'overhead_years', overhead_yr, ...
                'y', y, 'ylo', ylo, 'yhi', yhi, ...
                'color', col, 'marker', mk, ...
                'isRef', false, ...
                'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, ...
                't_proj', NaN, 'y_star', NaN, 't_meas', NaN, ...
                'isASIC', false );
        end
    end

    % ---- 4) ASIC projections ----
    if enable_asic_projection && (plot_wc.siemens || plot_wc_swapped.siemens)
        for ii = 1:numel(asic_specs)
            src_f = asic_specs(ii).src_freq_MHz;
            fld_asic = strrep(sprintf('f_%0.2fMHz', src_f),'.','p');
            if ~isfield(S_siemens, fld_asic)
                warning('Cannot find Siemens %.2f MHz data for ASIC projection base.', src_f);
                continue;
            end
            sweeps_asic = sweep_values(:).';
            y_asic_full   = S_siemens.(fld_asic).y(:).';
            ylo_asic_full = S_siemens.(fld_asic).y_lower(:).';
            yhi_asic_full = S_siemens.(fld_asic).y_upper(:).';
            y_asic   = y_asic_full(sweep_keep_mask);
            ylo_asic = ylo_asic_full(sweep_keep_mask);
            yhi_asic = yhi_asic_full(sweep_keep_mask);

            t_asic_sec    = asic_overhead_sec + sweeps_asic./(asic_specs(ii).freq_MHz*1e6);
            x_asic_years  = t_asic_sec / yr_s;
            over_asic_yrs = asic_overhead_sec / yr_s;
            x_asic_net    = max(x_asic_years - over_asic_yrs, eps);

            series(end+1) = struct( ...
                'freq', asic_specs(ii).freq_MHz, ...
                'label', asic_specs(ii).label, ...
                'x_years', x_asic_years, ...
                'x_fit_years', x_asic_net, ...
                'overhead_years', over_asic_yrs, ...
                'y', y_asic, 'ylo', ylo_asic, 'yhi', yhi_asic, ...
                'color', col_asic, 'marker', '^', ...
                'isRef', false, ...
                'Ak', NaN, 'bk', NaN, 'mask_fit', [], 'fit_ok', false, ...
                't_proj', NaN, 'y_star', NaN, 't_meas', NaN, ...
                'isASIC', true );
        end
    end
end

t_proj_all = [];
y_target   = NaN;
asic_b_from_data = NaN(1,numel(asic_specs));

if ~isempty(series) && should_process_wc
    % Reference: lowest residual among NON-ASIC series
    mask_nonAsic = ~[series.isASIC];
    idx_nonAsic  = find(mask_nonAsic);
    if ~isempty(idx_nonAsic)
        min_vals = arrayfun(@(s) min(s.y(isfinite(s.y) & s.y>0)), series(mask_nonAsic));
        [y_target, rel_idx] = min(min_vals);
        ref_idx = idx_nonAsic(rel_idx);
        series(ref_idx).isRef = true;
        [~, ref_min_idx] = min(series(ref_idx).y);
        series(ref_idx).t_meas = series(ref_idx).x_years(ref_min_idx);
    end

    if show_wc_projections
        fprintf('=== L=%d: Power-law fits on wall-clock plot (rho_E^f ~ A * t^b, net time) ===\n', instance_size);

        % PASS 1: Fit NON-ASIC, collect slopes for ASIC
        for k = 1:numel(series)
            s = series(k);
            if s.isASIC, continue; end

            xf = s.x_fit_years;
            [Ak,bk,mask_fit,ok] = best_powerlaw_fit(xf, s.y, min_fit_pts);

            series(k).Ak       = Ak;
            series(k).bk       = bk;
            series(k).mask_fit = mask_fit;
            series(k).fit_ok   = ok;

            if ok
                fprintf('%-25s : b = %.4f\n', s.label, bk);
            else
                fprintf('%-25s : (no valid fit)\n', s.label);
            end

            if ok && isfinite(s.freq)
                for ii = 1:numel(asic_specs)
                    if abs(s.freq - asic_specs(ii).src_freq_MHz) <= freq_tol
                        asic_b_from_data(ii) = bk;
                    end
                end
            end

            if ok && ~s.isRef
                t_proj_net = (y_target / Ak)^(1/bk);
                t_proj_tot = t_proj_net + s.overhead_years;
                if isfinite(t_proj_tot) && t_proj_tot > 0
                    series(k).t_proj  = t_proj_tot;
                    series(k).y_star  = y_target;
                    t_proj_all(end+1) = t_proj_tot; %#ok<AGROW>
                end
            end
        end
        fprintf('\n');

        % PASS 2: Fit ASIC with fixed slopes (from struct: data or manual)
        if enable_asic_projection && ~isempty(asic_specs)
            fprintf('=== L=%d: ASIC wall-clock slopes (rho_E^f ~ A * t^b) ===\n', instance_size);

            asic_b_use = NaN(1,numel(asic_specs));
            for ii = 1:numel(asic_specs)
                b_data = asic_b_from_data(ii);
                if isnan(asic_specs(ii).slope_manual)
                    b_use = b_data;
                    if isfinite(b_use)
                        fprintf('%s uses slope from Siemens %.2f MHz (%.2f MHz effective): b = %.4f\n', ...
                            asic_specs(ii).label, asic_specs(ii).src_freq_MHz, asic_specs(ii).src_freq_MHz/2, b_use);
                    else
                        fprintf('%s: no valid data-derived slope found.\n', asic_specs(ii).label);
                    end
                else
                    b_use = asic_specs(ii).slope_manual;
                    fprintf('%s manually overridden slope: b = %.4f (data %.4f)\n', ...
                        asic_specs(ii).label, b_use, b_data);
                end
                asic_b_use(ii) = b_use;
            end
            fprintf('\n');

            fprintf('=== L=%d: ASIC power-law fits with fixed slopes (rho_E^f ~ A * t^b, net time) ===\n', instance_size);
            for ii = 1:numel(asic_specs)
                b_use = asic_b_use(ii);
                if ~isfinite(b_use), continue; end

                for k = 1:numel(series)
                    if series(k).isASIC && isfinite(series(k).freq) && ...
                            abs(series(k).freq - asic_specs(ii).freq_MHz) <= 1e-9
                        s = series(k);
                        xf = s.x_fit_years;

                        [Ak_fixed,mask_fit,ok_fixed] = powerlaw_fit_fixed_slope(xf, s.y, b_use, min_fit_pts);

                        series(k).Ak       = Ak_fixed;
                        series(k).bk       = b_use;
                        series(k).mask_fit = mask_fit;
                        series(k).fit_ok   = ok_fixed;

                        if ok_fixed
                            fprintf('%-25s : b = %.4f\n', s.label, b_use);

                            t_proj_net = (y_target / Ak_fixed)^(1/b_use);
                            t_proj_tot = t_proj_net + s.overhead_years;
                            if isfinite(t_proj_tot) && t_proj_tot > 0
                                series(k).t_proj  = t_proj_tot;
                                series(k).y_star  = y_target;
                                t_proj_all(end+1) = t_proj_tot; %#ok<AGROW>
                            end
                        else
                            fprintf('%-25s : (no valid fit)\n', s.label);
                        end
                    end
                end
            end
            fprintf('\n');
        end
    end
end

%% =================== SHARED TIME TICKS (same logic as before) ===================
shared_time_ticks = [];
if ~isempty(series)
    ticks_mandatory = [];
    for k = 1:numel(series)
        if any(strcmp(series(k).label, asic_hide)), continue; end
        if show_wc_projections && isfinite(series(k).t_proj) && series(k).t_proj > 0
            ticks_mandatory(end+1) = series(k).t_proj; %#ok<AGROW>
        else
            valid = isfinite(series(k).x_years) & series(k).x_years > 0;
            if any(valid)
                ticks_mandatory(end+1) = max(series(k).x_years(valid)); %#ok<AGROW>
            end
        end
    end
    if ~isempty(ticks_mandatory)
        min_custom = min(ticks_mandatory);
        candidates = 10.^(-9:3:3) ./ yr_s;   % filler ticks at round seconds, every third decade: 1 ns, 1 us, 1 ms, 1 s, 1000 s
        ticks_defaults = candidates(candidates < min_custom * 0.5);
        shared_time_ticks = unique([ticks_defaults, ticks_mandatory]);
    end
end

%% =================== FIGURE 2: Residual vs On-chip time (X = time) ===================
ax2 = [];
if make_fig2 && ~isempty(series)
    figure('Name','Residual vs Per-Run On-Chip Time','Color','w');
    set(gcf,'Position',[120,120,980,700]); hold on;
    ax2 = gca;

    legendHandles2 = []; legendEntries2 = {};

    % Main plot: markers-only (+ error bars) for NON-ASIC series
    for k = 1:numel(series)
        s = series(k);
        if s.isASIC, continue; end
        h = errorbar(ax2, s.x_years, s.y, s.y - s.ylo, s.yhi - s.y, ...
            'LineStyle','none','Marker',s.marker, ...
            'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', s.color, ...
            'MarkerFaceColor', tint(s.color,face_alpha), ...
            'MarkerEdgeColor', s.color);
        if isprop(h,'CapSize'), h.CapSize = cap_size; end
        legendHandles2 = [legendHandles2, h]; %#ok<AGROW>
        legendEntries2{end+1} = s.label; %#ok<AGROW>
    end

    % Fits: solid for non-ASIC, dashed for ASIC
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

            fit_ls = '-'; if s.isASIC, fit_ls = '--'; end
            plot(ax2, tx_tot, yx, fit_ls, 'LineWidth', 2, 'Color', s.color, 'HandleVisibility','off');

            if show_target_stars && ~s.isRef && isfinite(s.t_proj) && s.t_proj > 0
                plot(ax2, s.t_proj, y_target, 'p', 'MarkerSize', marker_size, 'LineWidth', 2, ...
                    'MarkerFaceColor', s.color, 'MarkerEdgeColor', s.color, ...
                    'Color', s.color, 'HandleVisibility','off');
            end
        end
    end

    set(ax2,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
    xlabel(ax2,'Annealing time (per run)','FontSize',font_size,'FontWeight','bold');
    ylabel(ax2,'Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');
    if ~isempty(legendHandles2)
        legend(ax2, legendHandles2, legendEntries2, 'Location','northeast', ...
            'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    end
    grid(ax2,'on'); box(ax2,'on'); set(ax2,'FontName','Arial','LineWidth',1.0);
    ax2.XMinorTick='on'; ax2.YMinorTick='on';

    % Limits include projections (padding defines limits)
    x_all_years = [];
    for k = 1:numel(series), x_all_years = [x_all_years; series(k).x_years(:)]; end %#ok<AGROW>
    if show_wc_projections && ~isempty(t_proj_all)
        x_all_years = [x_all_years(:); t_proj_all(:)]; %#ok<AGROW>
    end
    x_all_years = x_all_years(isfinite(x_all_years) & x_all_years>0);
    if ~isempty(x_all_years)
        L0 = log10(min(x_all_years)); L1 = log10(max(x_all_years)); dL = L1 - L0;
        xlim(ax2,[10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
    end
    yl = ylim(ax2); Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
    ylim(ax2,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);

    % Custom X ticks (time)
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
        xtickangle(ax2,0);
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
    print(gcf, 'Fig5b.pdf', '-dpdf', '-bestfit');
end

%% =================== FIGURE 3: On-chip time vs Residual (Y = time) ===================
ax3 = [];
if make_fig3 && ~isempty(series)
    figure('Name','Annealing time vs residual','Color','w');
    set(gcf,'Position',[140,140,980,700]); hold on;
    ax3 = gca;

    legendHandles3 = []; legendEntries3 = {};

    % Main plot: Siemens markers-only
    for k = 1:numel(series)
        s = series(k);
        if (~isfinite(s.freq) && ~s.isASIC), continue; end % skip CPU/GPU
        if s.isASIC, continue; end
        h = plot(ax3, s.y, s.x_years, ...
            'LineStyle','none','Marker',s.marker, ...
            'LineWidth', line_width, 'MarkerSize', marker_size, ...
            'Color', s.color, ...
            'MarkerFaceColor', tint(s.color,face_alpha), ...
            'MarkerEdgeColor', s.color);
        legendHandles3 = [legendHandles3, h]; %#ok<AGROW>
        legendEntries3{end+1} = s.label; %#ok<AGROW>
    end

    % Fits: solid for non-ASIC, dashed for ASIC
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

            fit_ls = '-'; if s.isASIC, fit_ls = '--'; end
            plot(ax3, y_res, tx_tot, fit_ls, 'LineWidth', 2, 'Color', s.color, 'HandleVisibility','off');

            if ~s.isRef && isfinite(s.t_proj) && s.t_proj > 0
                plot(ax3, y_target, s.t_proj, 'p', 'MarkerSize', marker_size, 'LineWidth', 2, ...
                    'MarkerFaceColor', s.color, 'MarkerEdgeColor', s.color, ...
                    'Color', s.color, 'HandleVisibility','off');
            end
        end
    end

    set(ax3,'XScale','log','YScale','log','FontSize',font_size,'FontWeight','bold');
    xlabel(ax3,'Residual energy, \rho_E^f','FontSize',font_size,'FontWeight','bold');
    ylabel(ax3,'Annealing time (per run)','FontSize',font_size,'FontWeight','bold');
    if ~isempty(legendHandles3)
        legend(ax3, legendHandles3, legendEntries3, 'Location','northwest', ...
            'FontSize',legend_fs, 'FontWeight','bold','Box','off');
    end
    grid(ax3,'on'); box(ax3,'on'); set(ax3,'FontName','Arial','LineWidth',1.0);
    ax3.XMinorTick='on'; ax3.YMinorTick='on';

    % X limits (residual) + padding defines limits
    x_all_resid = [];
    for k = 1:numel(series)
        s = series(k);
        if (~isfinite(s.freq) && ~s.isASIC), continue; end
        x_all_resid = [x_all_resid; s.y(:)]; %#ok<AGROW>
    end
    if show_wc_projections && isfinite(y_target) && y_target>0
        x_all_resid = [x_all_resid; y_target]; %#ok<AGROW>
    end
    x_all_resid = x_all_resid(isfinite(x_all_resid) & x_all_resid>0);
    if ~isempty(x_all_resid)
        Lx0 = log10(min(x_all_resid)); Lx1 = log10(max(x_all_resid)); dLx = Lx1 - Lx0;
        xlim(ax3,[10^(Lx0 - dLx*(x_buffer_pct/100)), 10^(Lx1 + dLx*(x_buffer_pct/100))]);
    end
    set(ax3,'XDir','reverse');

    % Y limits (time) + padding defines limits
    y_all_years = [];
    for k = 1:numel(series)
        s = series(k);
        if (~isfinite(s.freq) && ~s.isASIC), continue; end
        y_all_years = [y_all_years; s.x_years(:)]; %#ok<AGROW>
        if show_wc_projections && isfinite(s.t_proj) && s.t_proj>0
            y_all_years = [y_all_years; s.t_proj]; %#ok<AGROW>
        end
    end
    y_all_years = y_all_years(isfinite(y_all_years) & y_all_years>0);
    if ~isempty(y_all_years)
        Ly0 = log10(min(y_all_years)); Ly1 = log10(max(y_all_years)); dLy = Ly1 - Ly0;
        ylim(ax3,[10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);
    end

    % Shared time ticks on Y
    if ~isempty(shared_time_ticks)
        yl = ylim(ax3);
        ticks_y = shared_time_ticks(shared_time_ticks >= min(yl) & shared_time_ticks <= max(yl));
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

    if isfinite(y_target) && y_target>0
        xline(ax3, y_target,'--','LineWidth',1.5,'Color',[0.3 0.3 0.3],'HandleVisibility','off');
    end

    orient(gcf, 'landscape');
    print(gcf, sprintf('annealing_time_vs_residual_L%d.pdf', instance_size), '-dpdf', '-bestfit');
end

%% =================== APPLY THE RESIDUAL DECADE-TICK RULE (SHARED, PADDING-RESPECTING) ===================
% Build shared ticks from the *intersection* of padded limits across:
%   Fig1 Y (residual), Fig2 Y (residual), Fig3 X (residual)
res_axes = {};
if ~isempty(ax1) && isvalid(ax1), res_axes{end+1} = struct('ax',ax1,'which','y'); end %#ok<AGROW>
if ~isempty(ax2) && isvalid(ax2), res_axes{end+1} = struct('ax',ax2,'which','y'); end %#ok<AGROW>
if ~isempty(ax3) && isvalid(ax3), res_axes{end+1} = struct('ax',ax3,'which','x'); end %#ok<AGROW>

shared_resid_ticks = [];

if ~isempty(res_axes)
    lo_all = -Inf;
    hi_all =  Inf;
    for i = 1:numel(res_axes)
        ax = res_axes{i}.ax;
        if strcmp(res_axes{i}.which,'y')
            lim = ylim(ax);
        else
            lim = xlim(ax);
        end
        lim = sort(lim);
        lo_all = max(lo_all, lim(1));
        hi_all = min(hi_all, lim(2));
    end

    if isfinite(lo_all) && isfinite(hi_all) && lo_all > 0 && hi_all > 0 && hi_all > lo_all
        shared_resid_ticks = decade_ticks_from_limits([lo_all hi_all]);
        if tick_skip_energy > 1 && ~isempty(shared_resid_ticks)
            shared_resid_ticks = shared_resid_ticks(1:tick_skip_energy:end);
        end
    end

    % Apply: if shared set exists -> use it; otherwise each axis uses its own decade ticks from its padded limits.
    for i = 1:numel(res_axes)
        ax = res_axes{i}.ax;
        if strcmp(res_axes{i}.which,'y')
            lim = sort(ylim(ax));
            local_ticks = decade_ticks_from_limits(lim);
        else
            lim = sort(xlim(ax));
            local_ticks = decade_ticks_from_limits(lim);
        end

        if tick_skip_energy > 1 && ~isempty(local_ticks)
            local_ticks = local_ticks(1:tick_skip_energy:end);
        end

        if ~isempty(shared_resid_ticks)
            ticks_use = shared_resid_ticks(shared_resid_ticks >= lim(1) & shared_resid_ticks <= lim(2));
        else
            ticks_use = local_ticks;
        end

        if ~isempty(ticks_use)
            if strcmp(res_axes{i}.which,'y')
                set(ax,'YTick',ticks_use);
            else
                set(ax,'XTick',ticks_use);
            end
        end
    end
end

%% ========= Exact, non-parametric target estimates (no fitting) =========
targets = 0.0001:0.0001:10^-1;

if exist('mcs_series','var') && ~isempty(mcs_series)
    fprintf('\n=== L=%d: MCS required to reach targets ===\n', instance_size);
    for k = 1:numel(mcs_series)
        ms = mcs_series(k);
        x_at = inv_x_for_targets_loglog(ms.x, ms.y, targets);
        fprintf('%-20s : ', ms.label);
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
    fprintf('\n=== L=%d: Annealing time (per run) to reach targets ===\n', instance_size);
    for k = 1:numel(series)
        s = series(k);
        x_at_years = inv_x_for_targets_loglog(s.x_years, s.y, targets);
        labels = make_mixed_labels_from_years(x_at_years);
        fprintf('%-25s : ', s.label);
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

%% === DSIM-2: overclocked (3 MHz) versus exact (1 MHz) ===
idx_sync1 = find(strcmp({series.label}, 'DSIM-2 (exact)'), 1);
idx_sync3 = find(strcmp({series.label}, 'Overclocked DSIM-2 (inexact)'), 1);
if isempty(idx_sync1)
    idx_sync1 = find(isfinite([series.freq]) & ~[series.isASIC] & abs([series.freq] - 2.00) <= freq_tol, 1);
end
if isempty(idx_sync3)
    idx_sync3 = find(isfinite([series.freq]) & ~[series.isASIC] & abs([series.freq] - 6.00) <= freq_tol, 1);
end

if ~isempty(idx_sync1) && ~isempty(idx_sync3)
    t_1 = inv_x_for_targets_loglog(series(idx_sync1).x_years, series(idx_sync1).y, targets);
    t_3 = inv_x_for_targets_loglog(series(idx_sync3).x_years, series(idx_sync3).y, targets);
    spd = t_1 ./ t_3;

    lbl_1 = make_mixed_labels_from_years(t_1);
    lbl_3 = make_mixed_labels_from_years(t_3);

    fprintf('=== DSIM-2: overclocked (3 MHz) versus exact (1 MHz) ===\n');
    hdr = sprintf('%-10s | %-15s | %-15s | %-10s\n', 'Target', 'Time(1MHz)', 'Time(3MHz)', 'Speedup');
    fprintf('%s', hdr);
    fprintf('%s\n', repmat('-', 1, numel(hdr)-1));
    for t = 1:numel(targets)
        fprintf('%-10.4g | %-15s | %-15s | %-15s\n', ...
            targets(t), lbl_1{t}, lbl_3{t}, fmt_factor(spd(t)));
    end
    fprintf('\n');
else
    fprintf('=== DSIM-2: overclocked (3 MHz) versus exact (1 MHz) ===\n');
    fprintf('Cannot compute: one of the two DSIM-2 series is missing.\n\n');
end

%% =================== Helpers ===================
function ticks = decade_ticks_from_limits(lim)
    lim = lim(:).';
    if numel(lim) ~= 2, ticks = []; return; end
    if ~all(isfinite(lim)), ticks = []; return; end
    lim = sort(lim);
    lo = lim(1); hi = lim(2);
    if ~(lo > 0 && hi > 0 && hi > lo), ticks = []; return; end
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
    xv = x(mask_valid);
    yv = y(mask_valid);
    Lx = log10(xv);
    Ly = log10(yv);
    p  = polyfit(Lx, Ly, 1);
    bk = p(1);
    Ak = 10^(p(2));
    if ~(isfinite(bk) && bk < 0)
        Ak = NaN; bk = NaN; return;
    end
    mask_best(mask_valid) = true;
    ok = true;
end

function [Ak,mask_best,ok] = powerlaw_fit_fixed_slope(x, y, bk_fixed, min_pts)
    ok = false; Ak = NaN;
    if nargin < 4, min_pts = 3; end
    x = x(:); y = y(:);
    mask_valid = isfinite(x) & x>0 & isfinite(y) & y>0;
    mask_best  = false(size(x));
    if nnz(mask_valid) < min_pts, return; end
    if ~(isfinite(bk_fixed) && bk_fixed < 0), return; end

    xv = x(mask_valid); yv = y(mask_valid);
    Lx = log10(xv); Ly = log10(yv);

    a = mean(Ly - bk_fixed.*Lx);
    Ak = 10.^a;

    if ~isfinite(Ak) || Ak<=0
        Ak = NaN; return;
    end
    mask_best(mask_valid) = true;
    ok = true;
end

function labels = make_mixed_labels_from_years(ticks_y)
    yr = 365.2425*24*3600; mo = 30.436875*24*3600; d=24*3600; h=3600; mn=60;
    ms = 1e-3; us = 1e-6; ns = 1e-9;
    labels = cell(size(ticks_y));
    for i = 1:numel(ticks_y)
        sec = ticks_y(i)*yr;
        if      ~isfinite(sec) || sec<=0, labels{i} = 'n/a';
        elseif sec >= yr,  u = sec/yr;  sfx = 'y';
        elseif sec >= mo,  u = sec/mo;  sfx = 'mo';
        elseif sec >= d,   u = sec/d;   sfx = 'd';
        elseif sec >= h,   u = sec/h;   sfx = 'h';
        elseif sec >= mn,  u = sec/mn;  sfx = 'm';
        elseif sec >= 1,   u = sec;     sfx = 's';
        elseif sec >= ms,  u = sec/ms;  sfx = 'ms';
        elseif sec >= us,  u = sec/us;  sfx = [char(181) 's'];
        else               u = sec/ns;  sfx = 'ns';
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
    [x, idx] = sort(x(:));
    y = y(idx);
    y_env = y;
    for i = 2:numel(y_env)
        y_env(i) = min(y_env(i-1), y_env(i));
    end
    pos = y_env(y_env>0);
    if isempty(pos), return; end
    y_min_pos = min(pos);
    y_eps = max(1e-16, 0.1*y_min_pos);
    y_env(y_env<=0) = y_eps;
    lx = log10(x);
    ly = log10(y_env);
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
