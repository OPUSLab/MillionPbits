function [W, h] = txt_to_sparse(txtfile)
% This function generates a sparse A (W, h) matrix from a txt file.
% It is optimized by reading all data at once and vectorizing the processing.

fid = fopen(txtfile, 'r');
if fid < 0
    error('Cannot open file: %s', txtfile);
end

% Use textscan to read all numbers at once while ignoring lines starting with '#'
data = textscan(fid, '%f %f %f', 'CommentStyle', '#');
fclose(fid);

% Extract the columns
rows = data{1};
cols = data{2};
vals = data{3};

% Determine the matrix size from the maximum index value (adjust for MATLAB 1-indexing)
n = max(max(rows), max(cols)) + 1;

% Create the diagonal vector h: for lines where row == col.
h = zeros(n, 1);
diagMask = (rows == cols);
h(rows(diagMask) + 1) = vals(diagMask);

% For off-diagonal entries: create symmetric pairs.
offDiagMask = (rows ~= cols);
i = [rows(offDiagMask) + 1; cols(offDiagMask) + 1];
j = [cols(offDiagMask) + 1; rows(offDiagMask) + 1];
v = [vals(offDiagMask); vals(offDiagMask)];

% Construct the sparse matrix
W = sparse(i, j, v, n, n);
end
