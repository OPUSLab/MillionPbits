% Function to calculate the communication cost for a given order
function cost = calculate_weighted_cost(order, W, partitions, distanceMatrix)
    numPartitions = length(order);
    boundaryNodesFromTo = cell(numPartitions, numPartitions);
    
    % Reorder partitions based on the current order
    reorderedPartitions = zeros(size(partitions));
    for i = 1:numPartitions
        reorderedPartitions(partitions == i) = order(i);
    end
    
    % Determine boundary nodes for the current order
    for i = 1:length(W)
        for j = find(W(i, :))
            if reorderedPartitions(i) ~= reorderedPartitions(j)
                fromPartition = reorderedPartitions(i);
                toPartition = reorderedPartitions(j);
                boundaryNodesFromTo{fromPartition, toPartition} = unique([boundaryNodesFromTo{fromPartition, toPartition}, i]);
            end
        end
    end
    
    % Calculate the cost
    cost = 0;
    for fromPart = 1:numPartitions
        for toPart = 1:numPartitions
            if fromPart ~= toPart
                relevantBoundaryNodes = boundaryNodesFromTo{fromPart, toPart}; % Nodes are already unique
                cost = cost + numel(relevantBoundaryNodes) * distanceMatrix(fromPart, toPart);
            end
        end
    end
    % order
    % boundaryNodesFromTo 
    % distanceMatrix
    % cost
end
