% =====================================================================
% plot_FigS14.m  -  Supplementary Fig. 14: subgraph energies of the 18 FPGAs with boundary links disconnected (DSIM-2, Pegasus P103).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS14
% =====================================================================
%% P103 multi runs
%  cut_weights 0 : residual energy per spin vs MCS and kappa_f      (Results_multi_P103_<f>MHz)
%  cut_weights 1 : subgraph energy vs MCS, one panel per partition  (Results_multi_P103_<f>MHz_cut0)
clc; clearvars; close all;

cut_weights       = 1;
siemens_freqs_MHz = [1.89, 3, 5];
instance_range    = 0:9;
runs_per_instance = 10;
sweep_values      = [1e2 1e3 1e4 1e5 1e6 1e7];   % cut_weights 0: the last budget is the reference, not fitted
final_beta        = 15.5;
parts_per_fpga    = 4;      % FPGA k holds METIS partitions 4k-3 .. 4k (constraints/top_constrained_beta_mult.rdc)
partition_file    = './partitions/metis_partitions_P103_72parts.mat';
gpu_dir           = './P103_GPU_samples_lfsr';   % unpartitioned GPU reference with the hardware p-bit (LFSR), plotted when cut_weights = 0
gpu_ref_dirs      = {gpu_dir, './P103_GPU_samples'};   % all GPU runs (LFSR and earlier Philox) enter the best-known reference energy

%% --- partition ---
load(partition_file, 'partitions');
partitions = partitions(:)';
num_pbits  = numel(partitions);
num_parts  = numel(unique(partitions));
fpga_of    = ceil(partitions / parts_per_fpga); num_fpgas = max(fpga_of);   % FPGA of every p-bit
[~, shuffle_indices] = sort(partitions);   % hardware order: partition by partition
num_freqs  = numel(siemens_freqs_MHz);
num_inst   = numel(instance_range);
if cut_weights, root_fmt = './Results_multi_P103_%gMHz_cut0'; nE = num_fpgas;
else,           root_fmt = './Results_multi_P103_%gMHz';      nE = 1; end
if cut_weights, data_file = './data/subgraph_energy_P103.mat'; else, data_file = './data/residual_energy_P103.mat'; end   % plot data
use_data = isfile(data_file);

%% --- best energy of every run: E{fi}(instance, sweeps, run, partition) ---
if ~use_data
E = cell(1, num_freqs);
for fi = 1:num_freqs
    E{fi} = NaN(num_inst, numel(sweep_values), runs_per_instance, nE);
    for ii = 1:num_inst
        inst_dir = fullfile(sprintf(root_fmt, siemens_freqs_MHz(fi)), sprintf('id%03d', instance_range(ii)));
        if ~exist(inst_dir, 'dir'), fprintf('  missing: %s\n', inst_dir); continue; end
        fprintf('  %s\n', inst_dir);
        inst = load(sprintf('./instances/EA_P103_id%03d.mat', instance_range(ii)), 'J', 'h');
        W = sparse(inst.J); h = inst.h(:)';
        if cut_weights   % keep only the edges inside a partition
            [wi, wj, wv] = find(W); keep = partitions(wi) == partitions(wj);
            W = sparse(wi(keep), wj(keep), wv(keep), num_pbits, num_pbits);
        end
        for si = 1:numel(sweep_values)
            for r = 1:runs_per_instance
                f = fullfile(inst_dir, sprintf('results_run_%d_beta_%.3f_sweeps_%d_binary.txt', r, final_beta, sweep_values(si)));
                if ~exist(f, 'file'), continue; end
                states = read_states(f, num_pbits);
                best = Inf(1, nE);
                for k = 1:size(states,1)
                    m = zeros(num_pbits,1);
                    m(shuffle_indices) = 2*states(k,:)' - 1;
                    e_site = -0.5 * m .* (W*m) - m .* h';
                    if cut_weights, e = accumarray(fpga_of(:), e_site, [num_fpgas 1])';   % subgraph energy of each FPGA
                    else,           e = sum(e_site); end
                    best = min(best, e);
                end
                E{fi}(ii, si, r, :) = best;
            end
        end
    end
end

else
    load(data_file, 'E');
end

%% --- figure style (paper) ---
marker_pool = {'o','s','d','^','v','>','<','p','h','x','+'};
face_alpha  = 0.4;
tint        = @(c,a) (1-a)*[1 1 1] + a*c;
[~, order]  = sort(siemens_freqs_MHz); style_idx(order) = 1:num_freqs;   % style follows frequency order
rng(1234);

if ~cut_weights
    %% ===== residual energy per spin vs MCS =====
    fs = 24; legend_fs = 24; marker_size = 12; line_width = 1.5; cap_size = 6;
    y_buffer_pct = 15; x_buffer_pct = 10;
    colors = [0.00 0.20 0.80; 0.50 0.00 0.60; 0.00 0.60 0.35; 0.70 0.20 0.20; 0.25 0.25 0.25; 0.30 0.30 0.70; 0.20 0.60 0.80];
    % GPU final states (paper format): one line per run, character i = spin i, '1' = +1
    if ~use_data
    E_gpu = NaN(num_inst, numel(sweep_values), runs_per_instance);
    for ii = 1:num_inst
        inst = load(sprintf('./instances/EA_P103_id%03d.mat', instance_range(ii)), 'J');
        W = sparse(inst.J);
        for si = 1:numel(sweep_values)
            f = fullfile(gpu_dir, sprintf('instance_%02d', instance_range(ii)), ...
                sprintf('samples_all_J%04d_sweeps%d_runs%d.txt', instance_range(ii), sweep_values(si), runs_per_instance));
            if ~exist(f, 'file'), continue; end
            txt = strsplit(strtrim(fileread(f)), {'\r','\n'});
            for r = 1:min(numel(txt), runs_per_instance)
                m = 2*double(txt{r}(:) == '1') - 1;
                E_gpu(ii, si, r) = -0.5*(m'*(W*m));
            end
        end
    end
    fprintf('  GPU: %d final states read\n', nnz(isfinite(E_gpu)));
    % reference = best energy ever found per instance: every state in every Results_multi_P103_* folder
    % (any clock, all weights or cut weights, any budget, any run) and every GPU file, finished or not
    E_ref = NaN(num_inst, 1);
    roots = dir('./Results_multi_P103_*'); roots = roots([roots.isdir]);
    for ii = 1:num_inst
        id = instance_range(ii);
        inst = load(sprintf('./instances/EA_P103_id%03d.mat', id), 'J', 'h');
        W = sparse(inst.J); h = inst.h(:)';
        files = {};
        for k = 1:numel(roots)
            d = dir(fullfile(roots(k).folder, roots(k).name, sprintf('id%03d', id), 'results_run_*.txt'));
            files = [files, cellfun(@(a,b) fullfile(a,b), {d.folder}, {d.name}, 'UniformOutput', false)]; %#ok<AGROW>
        end
        for g = 1:numel(gpu_ref_dirs)
            d = dir(fullfile(gpu_ref_dirs{g}, sprintf('instance_%02d', id), 'samples_all_*'));
            files = [files, cellfun(@(a,b) fullfile(a,b), {d.folder}, {d.name}, 'UniformOutput', false)]; %#ok<AGROW>
        end
        best = Inf;
        for k = 1:numel(files)
            txt = strsplit(strtrim(fileread(files{k})), {'\r','\n'});
            for r = 1:numel(txt)
                l = txt{r}; q = strfind(l, '''b');
                if isempty(q)   % GPU: character i = spin i, '1' = +1
                    m = 2*double(l(:) == '1') - 1;
                else            % Siemens: <N>'b<bits>, MSB first, hardware order
                    b = l(q+2:end); if numel(b) ~= num_pbits, continue; end
                    m = zeros(num_pbits,1); m(shuffle_indices) = 2*double(b(end:-1:1)' == '1') - 1;
                end
                if numel(m) ~= num_pbits, continue; end
                best = min(best, -0.5*(m'*(W*m)) - h*m);
            end
        end
        E_ref(ii) = best;
        fprintf('  instance %d: E_ref = %.0f from %d files\n', id, best, numel(files));
    end
    else
        S_repo = load(data_file, 'E_gpu', 'RES'); E_gpu = double(S_repo.E_gpu); E_ref = double(S_repo.RES.E_ref(:));
    end
    fit_idx = 1:numel(sweep_values)-1;
    RES = struct('x', sweep_values(fit_idx), 'freqs_MHz', siemens_freqs_MHz, 'E_ref', E_ref);
    fig = figure('Color','w'); set(fig, 'Position', [100, 100, 980, 700]); hold on;
    ax = gca; hL = []; lblL = {};
    series = [{E_gpu}, E];                                      % GPU first, then one series per frequency
    for fi = 0:num_freqs
        rho = mean((series{fi+1} - E_ref) / num_pbits, 3, 'omitnan');   % per-instance mean over runs
        Y = NaN(1, numel(fit_idx)); Ylo = Y; Yhi = Y;
        for i = fit_idx
            v = rho(:, i); v = v(~isnan(v));
            if isempty(v), continue; end
            Y(i) = mean(v); Ylo(i) = Y(i); Yhi(i) = Y(i);
            if numel(v) > 1, ci = bootci(1000, {@mean, v}); Ylo(i) = ci(1); Yhi(i) = ci(2); end
        end
        if fi == 0   % GPU reference
            lbl = 'GPU (exact)'; fld = 'GPU'; mk = 'd'; col = [0.85 0.325 0.098];
        else
            lbl = sprintf('DSIM-2 (%.2f MHz)', siemens_freqs_MHz(fi)/4);   % p-bit clock = clock / 4 colors
            fld = strrep(sprintf('f_%0.2fMHz', siemens_freqs_MHz(fi)), '.', 'p');
            k   = style_idx(fi);
            mk  = marker_pool{mod(k-1, numel(marker_pool)) + 1};
            col = colors(mod(k-1, size(colors,1)) + 1, :);
        end
        ok = isfinite(Y) & Y > 0;
        if nnz(ok) < 2, fprintf('  [%s] no data\n', lbl); continue; end
        pf = polyfit(log10(RES.x(ok)), log10(Y(ok)), 1);
        kappa = -pf(1);
        fprintf('  [%s] kappa_f = %.4f\n', lbl, kappa);
        RES.(fld) = struct('Y', Y, 'Ylo', Ylo, 'Yhi', Yhi, 'kappa', kappa);
        hh = errorbar(RES.x, Y, Y - Ylo, Yhi - Y, 'LineStyle','none', 'Marker', mk, ...
            'LineWidth', line_width, 'MarkerSize', marker_size, 'Color', col, ...
            'MarkerFaceColor', tint(col, face_alpha), 'MarkerEdgeColor', col);
        if isprop(hh,'CapSize'), hh.CapSize = cap_size; end
        hL(end+1) = hh; lblL{end+1} = lbl; %#ok<AGROW>
        xf = logspace(log10(min(RES.x(ok))), log10(max(RES.x(ok))), 200);
        plot(ax, xf, 10.^polyval(pf, log10(xf)), '-', 'Color', col, 'LineWidth', 2, 'HandleVisibility', 'off');
    end
    set(ax, 'XScale', 'log', 'YScale', 'log', 'FontSize', fs, 'FontWeight', 'bold');
    xlabel('Number of sweeps', 'FontSize', fs, 'FontWeight', 'bold');
    ylabel('Residual energy, \rho_E^f', 'FontSize', fs, 'FontWeight', 'bold');
    if ~isempty(hL), legend(hL, lblL, 'Location', 'northeast', 'FontSize', legend_fs, 'FontWeight', 'bold', 'Box', 'off'); end
    grid on; box on; set(ax, 'FontName', 'Arial', 'LineWidth', 1.0, 'XMinorTick', 'on', 'YMinorTick', 'on');
    xticks(ax, RES.x); xtickangle(0);
    L0 = log10(min(RES.x)); L1 = log10(max(RES.x)); dL = L1 - L0;
    xlim(ax, [10^(L0 - dL*(x_buffer_pct/100)), 10^(L1 + dL*(x_buffer_pct/100))]);
    yl = ylim(ax); Ly0 = log10(yl(1)); Ly1 = log10(yl(2)); dLy = Ly1 - Ly0;
    ylim(ax, [10^(Ly0 - dLy*(y_buffer_pct/100)), 10^(Ly1 + dLy*(y_buffer_pct/100))]);
    yl = ylim(ax); ty = 10.^(ceil(log10(yl(1))):floor(log10(yl(2))));
    if ~isempty(ty), set(ax, 'YTick', ty); end
    orient(fig, 'landscape');
    print(fig, 'FigS13.pdf', '-dpdf', '-bestfit');
    if ~use_data, save(data_file, 'RES', 'E', 'E_gpu', 'sweep_values', 'siemens_freqs_MHz', 'instance_range', 'runs_per_instance'); end
else
    %% ===== subgraph energy vs MCS per partition =====
    fs = 18; legend_fs = 16; marker_size = 9; line_width = 1.5; cap_size = 3;
    y_buffer_pct = 8; x_buffer_pct = 6;
    colors = [0.0000 0.4470 0.7410; 0.4940 0.1840 0.5560; 0.3010 0.7450 0.9330; 0.9290 0.6940 0.1250; ...
              0.6350 0.0780 0.1840; 0.2500 0.2500 0.2500; 0.3000 0.3000 0.7000; 0.2000 0.6000 0.8000];
    SUB = struct('x', sweep_values, 'freqs_MHz', siemens_freqs_MHz);
    for fi = 1:num_freqs
        Y = NaN(num_fpgas, numel(sweep_values)); Ylo = Y; Yhi = Y;
        for p = 1:num_fpgas
            for i = 1:numel(sweep_values)
                blk = reshape(E{fi}(:, i, :, p), num_inst, runs_per_instance);
                if num_inst > 1, v = mean(blk, 2, 'omitnan'); else, v = blk(:); end   % per-instance means
                v = v(~isnan(v));
                if isempty(v), continue; end
                Y(p,i) = mean(v); Ylo(p,i) = Y(p,i); Yhi(p,i) = Y(p,i);
                if numel(v) > 1, ci = bootci(1000, {@mean, v}); Ylo(p,i) = ci(1); Yhi(p,i) = ci(2); end
            end
        end
        SUB.(strrep(sprintf('f_%0.2fMHz', siemens_freqs_MHz(fi)), '.', 'p')) = struct('Y', Y, 'Ylo', Ylo, 'Yhi', Yhi);
    end
    % 18 FPGAs on a 3 x 6 grid with one shared y range: labels and ticks only on the outer panels, one legend on top
    nrows = 3; ncols = ceil(num_fpgas / nrows);
    L = 0.075; R = 0.01; B = 0.10; T = 0.10; gx = 0.012; gy = 0.055;           % margins and gaps (figure fraction)
    w = (1 - L - R - (ncols-1)*gx) / ncols; hgt = (1 - B - T - (nrows-1)*gy) / nrows;
    allY = []; for fi = 1:num_freqs, S = SUB.(strrep(sprintf('f_%0.2fMHz', siemens_freqs_MHz(fi)), '.', 'p')); allY = [allY; S.Ylo(:); S.Yhi(:)]; end %#ok<AGROW>
    allY = allY(isfinite(allY)); yl = [min(allY) max(allY)]; dy = diff(yl); yl = yl + [-1 1]*dy*(y_buffer_pct/100);
    st = 10^floor(log10(diff(yl)/4)) * [1 2 5 10]; st = st(find(diff(yl)./st <= 6, 1));   % 4 to 6 ticks
    yt = ceil(yl(1)/st)*st : st : yl(2);
    L0 = log10(min(sweep_values)); L1 = log10(max(sweep_values)); dL = L1 - L0;
    xl = [10.^(L0 - dL*(x_buffer_pct/100)), 10.^(L1 + dL*(x_buffer_pct/100))];
    xt = 10.^(ceil(L0):2:floor(L1));                                              % 10^2, 10^4, 10^6
    fig = figure('Color','w', 'Units','pixels', 'Position', [50, 50, 1800, 950]);
    hL = [];
    for p = 1:num_fpgas
        r = ceil(p / ncols); c = p - (r-1)*ncols;
        ax = axes('Position', [L + (c-1)*(w+gx), 1 - T - r*hgt - (r-1)*gy, w, hgt]); hold(ax, 'on');
        for fi = 1:num_freqs
            S = SUB.(strrep(sprintf('f_%0.2fMHz', siemens_freqs_MHz(fi)), '.', 'p'));
            if all(isnan(S.Y(p,:))), continue; end
            k   = style_idx(fi);
            mk  = marker_pool{mod(k-1, numel(marker_pool)) + 1};
            col = colors(mod(k-1, size(colors,1)) + 1, :);
            hh = errorbar(sweep_values, S.Y(p,:), S.Y(p,:) - S.Ylo(p,:), S.Yhi(p,:) - S.Y(p,:), ...
                'LineStyle','-', 'Marker', mk, 'LineWidth', line_width, 'MarkerSize', marker_size, ...
                'Color', col, 'MarkerFaceColor', tint(col, face_alpha), 'MarkerEdgeColor', col, ...
                'DisplayName', sprintf('%.2f MHz', siemens_freqs_MHz(fi)/4));   % p-bit clock
            if isprop(hh,'CapSize'), hh.CapSize = cap_size; end
            if p == 1, hL(end+1) = hh; end %#ok<AGROW>
        end
        set(ax, 'XScale', 'log', 'YScale', 'linear', 'FontSize', fs-2, 'FontWeight', 'bold', 'FontName', 'Arial', ...
            'LineWidth', 1.0, 'XMinorTick', 'off', 'YMinorTick', 'off', 'XLim', xl, 'YLim', yl, 'XTick', xt, 'YTick', yt);
        grid(ax, 'on'); box(ax, 'on');
        if r < nrows, set(ax, 'XTickLabel', {}); end
        if c > 1,     set(ax, 'YTickLabel', {});
        else, try, ax.YAxis.Exponent = floor(log10(max(abs(yl)))); catch, end      % x10^n tick style of the paper
        end
        text(ax, 0.95, 0.92, sprintf('FPGA %d', p), 'Units', 'normalized', 'HorizontalAlignment', 'right', ...
            'FontSize', fs-3, 'FontWeight', 'bold', 'FontName', 'Arial');
    end
    annotation(fig, 'textbox', [L, 0.005, 1-L-R, 0.04], 'String', 'Number of sweeps', 'EdgeColor', 'none', ...
        'HorizontalAlignment', 'center', 'FontSize', fs, 'FontWeight', 'bold', 'FontName', 'Arial');
    axl = axes('Position', [0 0 1 1], 'Visible', 'off');
    text(axl, 0.018, B + (1-B-T)/2, 'Subgraph energy', 'Rotation', 90, 'HorizontalAlignment', 'center', ...
        'FontSize', fs, 'FontWeight', 'bold', 'FontName', 'Arial');
    lg = legend(hL, 'Orientation', 'horizontal', 'FontSize', legend_fs, 'FontWeight', 'bold', 'Box', 'off');
    set(lg, 'Units', 'normalized'); lp = get(lg, 'Position'); set(lg, 'Position', [0.5 - lp(3)/2, 1 - T/2 - lp(4)/2, lp(3), lp(4)]);
    set(fig, 'PaperUnits','inches', 'PaperSize',[1800 950]/96, 'PaperPosition',[0 0 1800 950]/96);   % page = figure
    print(fig, 'FigS14.pdf', '-dpdf');
    if ~use_data, save(data_file, 'SUB', 'E', 'sweep_values', 'siemens_freqs_MHz', 'instance_range', 'runs_per_instance'); end
end

%% --- read one result file: one state per line, 251328'b<bits> MSB first -> LSB first ---
function S = read_states(file, n)
    txt = strsplit(strtrim(fileread(file)), {'\r','\n'});
    txt = txt(~cellfun(@isempty, txt));
    S = false(numel(txt), n);
    for k = 1:numel(txt)
        b = txt{k}(strfind(txt{k}, '''b')+2:end);
        b = b(end:-1:1) == '1';
        m = min(n, numel(b));
        S(k,1:m) = b(1:m);
    end
end
