% =====================================================================
% plot_FigS4a.m  -  Supplementary Fig. 4a: communication cost C_tot of the METIS partition for every ordering of the six clusters on the FPGA chain (L = 37).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS4a
% =====================================================================
clc;
clearvars;
close all

instanceSize = 37;
partitionTool = 'metis'; % 'metis' or 'potts'
cut =  5139;  % <-- Set your desired cut value for potts model


% Folder of the lattice file
instanceFolder = './lattice/';
if ~exist(instanceFolder, 'dir')
    error('instanceFolder does not exist');
end
file_name = fullfile(instanceFolder, sprintf('lattice_L%02d.mat', instanceSize));
load(file_name, 'W');

target = W;
W = sign(abs(target));
if strcmp(partitionTool, 'potts')
    load(sprintf('./partitions/potts_partitions_L%02d_6parts_cut%d.mat', instanceSize, cut));
else
    load(sprintf('./partitions/%s_partitions_L%02d_6parts_default_order.mat', partitionTool, instanceSize));
end

partitions_unique = double(unique(partitions));
numPartitions = double(max(unique(partitions)));
num_pbits = length(W);


% Define the communication capacity (number of pins) between adjacent FPGAs as parameters
pinCounts = [54, 30, 54, 26, 54]; % links FPGA 1-2 ... FPGA 5-6

% Initialize the pin matrix with infinities (since we'll be taking minimum values)
pinMatrix = inf(numPartitions);

% Set the direct communication pin counts
for i = 1:numPartitions-1
    pinMatrix(i, i+1) = pinCounts(i);
    pinMatrix(i+1, i) = pinCounts(i); % Make symmetric
end
% Calculate the pin matrix for all paths based on the bottleneck theory
for i = 1:numPartitions
    for j = i+1:numPartitions
        % take min over the actual pinCounts along the path i->i+1->...->j
        pinMatrix(i, j) = min( pinCounts(i:j-1) );
        pinMatrix(j, i) = pinMatrix(i, j); % Make symmetric
    end
end

% Scale the distance matrix based on the number of pins available for communication
distanceMatrix = zeros(numPartitions);
for i = 1:numPartitions
    for j = 1:numPartitions
        if i ~= j
            distanceMatrix(i, j) = abs(i - j)/pinMatrix(i,j) ;
        end
    end
end

disp('Pin Matrix:');
disp(pinMatrix);
disp('Scaled Distance Matrix:');
disp(distanceMatrix);


% Generate all possible permutations of partition orders
allPermutations = flipud(perms(1:numPartitions));

% Filter out symmetrical permutations using a set
visited = containers.Map('KeyType', 'char', 'ValueType', 'logical');
filteredPermutations = zeros(size(allPermutations));
filteredCount = 0;

for k = 1:size(allPermutations, 1)
    currentOrder = allPermutations(k, :);
    reverseOrder = fliplr(currentOrder);
    orderKey = mat2str(currentOrder);
    reverseOrderKey = mat2str(reverseOrder);
    if ~isKey(visited, reverseOrderKey)
        filteredCount = filteredCount + 1;
        filteredPermutations(filteredCount, :) = currentOrder;
        visited(orderKey) = true;
    end
end

% Remove unused rows in filteredPermutations
filteredPermutations = filteredPermutations(1:filteredCount, :);

% Evaluate each permutation to find the optimal order
data_file = sprintf('./data/communication_cost_%s.mat', partitionTool);   % plotted costs
use_data  = isfile(data_file);
if ~use_data   % recompute from the lattice and the partition
minCost = inf;
optimalOrder = [];
costs = zeros(size(filteredPermutations, 1), 1);
for k = 1:size(filteredPermutations, 1)
    currentOrder = filteredPermutations(k, :);
    currentCost = calculate_weighted_cost(currentOrder, W, partitions, distanceMatrix);
    costs(k) = currentCost;
    if currentCost < minCost
        minCost = currentCost;
        optimalOrder = currentOrder;
    end
end
else
    load(data_file, 'costs', 'minCost', 'optimalOrder');
end

disp('Optimal Partition Order:');
disp(optimalOrder);

% Sort costs and permutations based on cost
[sortedCosts, sortedIdx] = sort(costs);
sortedPermutations = filteredPermutations(sortedIdx, :);

% Plot the sorted costs for all permutations
figure('Color','w','Position',[100,100,900,680]);
bar(sortedCosts);
xlabel('Permutation Index');
ylabel('Communication Cost, {\itC_{tot}}');
set(groot, {'DefaultAxesXColor', 'DefaultAxesYColor', 'DefaultAxesZColor'}, {'k', 'k', 'k'});
set(gca, 'FontName', 'arial', 'FontSize', 20, 'FontWeight', 'bold', 'LineWidth', 1.25);
set(gca, 'OuterPosition', [0.03 0.04 0.95 0.94]);   % margin that keeps the axis labels inside the page

% Adjust y-limit to ensure enough room for labels
maxCost = max(sortedCosts);
ylim([0, maxCost * 1.2]);
xlim([0, numel(sortedCosts) + 1]); xticks(0:50:350);

% Highlight the bar for the optimal order
hold on;
[~, optimalIdx] = min(sortedCosts);
optimalColor = [0 0.8 0.2];
bar(optimalIdx, sortedCosts(optimalIdx), 'FaceColor', optimalColor, 'EdgeColor', optimalColor, 'LineWidth', 1.5);

% Find the index of the default order [1 2 3 4 5 6] in the sorted permutations
defaultOrder = 1:numPartitions;
defaultIdx = find(ismember(sortedPermutations, defaultOrder, 'rows'));
defaultColor = [1 0 0.2];
if defaultIdx ~= optimalIdx, bar(defaultIdx, sortedCosts(defaultIdx), 'FaceColor', defaultColor, 'EdgeColor', defaultColor, 'LineWidth', 1.5); end

% Text labels of the optimal and the default order
xtips1 = 1:length(sortedCosts);
ytips1 = sortedCosts;
labels1 = arrayfun(@(x) sprintf('%s', mat2str(sortedPermutations(x, :))), 1:length(sortedCosts), 'UniformOutput', false);
for k = 1:length(xtips1)
    if k == optimalIdx
        % Label of the optimal order
        text(xtips1(k)+6, maxCost * 0.96, sprintf('Optimal: %s', mat2str(sortedPermutations(optimalIdx, :))), 'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'FontName', 'arial', 'FontSize', 14, 'FontWeight', 'bold', 'Color', optimalColor, 'Rotation', 90);
    elseif k == defaultIdx
        % Label of the default order
        text(xtips1(k)-1, maxCost * 0.96, sprintf('Default: %s', mat2str(defaultOrder)), 'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'FontName', 'arial', 'FontSize', 14, 'FontWeight', 'bold', 'Color', defaultColor, 'Rotation', 90);
    end
end

hold off;
text(0.03, 0.93, sprintf('Best cost = %.0f', minCost), 'Units', 'normalized', 'FontName', 'arial', 'FontSize', 20, 'FontWeight', 'bold');
set(gcf, 'PaperUnits','inches', 'PaperSize',[900 680]/96, 'PaperPosition',[0 0 900 680]/96);   % page = figure
print(gcf, 'FigS4a.pdf', '-dpdf');
