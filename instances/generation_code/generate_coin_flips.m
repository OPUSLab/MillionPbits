clc
clearvars
close all


rng(0);
num_seeds = 1e7;
seed_zero_coinflips = rand(num_seeds, 1);
save('seed_zero_coinflips.mat', 'seed_zero_coinflips');
