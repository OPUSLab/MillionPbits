clc;
clearvars;
close all;

instanceSize = 5;  % instance size

JX = kron(diag(ones(instanceSize-1,1),+1)+diag(ones(instanceSize-1,1),-1),eye(instanceSize));
% no PBC along x

JY = kron(eye(instanceSize),diag(ones(instanceSize-1,1),+1)+diag(ones(instanceSize-1,1),-1));
% no PBC along y either

J2D = JX + JY;

J3D = kron(eye(instanceSize), J2D) + kron(diag(ones(instanceSize-1,1),+1) + diag(ones(instanceSize-1,1),-1), eye(instanceSize^2));

% PBC along z
J3D(1:instanceSize^2, instanceSize^3-instanceSize^2+1:instanceSize^3) = eye(instanceSize^2); 
J3D(instanceSize^3-instanceSize^2+1:instanceSize^3, 1:instanceSize^2) = eye(instanceSize^2); 

J3D = sparse(J3D);

% Save the matrix
save(['bay8_periodicz_L' num2str(instanceSize) '.mat'])

G = J3D;
G = tril(G);

% Load the seed
load('./seed_zero_coinflips.mat');
seed_zero_coinflips = seed_zero_coinflips(1:nnz(G));

% Create the directory if it doesn't exist
folderName = ['./instances/size' num2str(instanceSize, '%02d') '/'];
if ~exist(folderName, 'dir')
   mkdir(folderName)
end

AllJs = zeros(nnz(G), 300);

parfor ipar = 1:300
    ipar
    
    % Make all the instances first.
    if ipar == 1
        coin_flips = seed_zero_coinflips(1:nnz(G));
    else
        rng(ipar-1);
        coin_flips = rand(nnz(G), 1);
    end
    
    p = 0.5;
    Js = 1 - 2 * (coin_flips >= p);
    AllJs(:, ipar) = Js;
    
    logical = 1;
    if logical
        J = 0 * G;
        J(G ~= 0) = Js;
    end
    
    J = triu(J + J');
    uq = any(J + J');
    J = J(uq, uq);
    
    % Save the generated instance
    par_save(ipar, J, instanceSize);
end

% Function to save each instance
function par_save(ipar, J, instanceSize)

    [rows, cols, val] = find(triu(-J));  % no need to do triu but doing it for safety
    data_dump = [rows-1, cols-1, val];   % to follow the convention of other sizes

    % Create the directory name based on instanceSize
    folderName = ['./instances/size' num2str(instanceSize, '%02d') '/'];

    % Create the directory if it doesn't exist
    if ~exist(folderName, 'dir')
       mkdir(folderName)
    end

    % Create the filename with the correct directory
    filename = [folderName 'logical_inst_' num2str(ipar-1, '%04d') '.txt'];

    % Open the file and write the data
    fid = fopen(filename, 'w');
    fprintf(fid, '%d %d %f\n', transpose(data_dump));
    fclose(fid);

end
