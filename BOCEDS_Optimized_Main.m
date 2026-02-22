%% Optimized BOCEDS - Multiple Performance Strategies
% Compare different optimization approaches WITHOUT feature selection
%
% Strategies:
%   1. Original BOCEDS (baseline)
%   2. Optimized BOCEDS (avoid sqrt, lazy updates, vectorization)
%   3. Mini-Batch BOCEDS (batch processing)
%
% Author: Optimized BOCEDS Project

clear;
clear functions;
clc;

fprintf('=================================================================\n');
fprintf('     Optimized BOCEDS - Performance Comparison\n');
fprintf('=================================================================\n\n');

%% Configuration
DataFile = 'KDDCUP.csv';
Features = 38;

% BOCEDS Parameters
MinRadius = 0.07;
MaxRadius = 0.12;
Fade = 1000;
MinThreshold = 8;

% Processing
MaxSamples = 490000;
SaveInterval = 10000;

% Select method: 'original', 'optimized', 'minibatch'
METHOD = 'optimized';
MINI_BATCH_SIZE = 100;  % For minibatch method

%% Setup
fprintf('Method: %s\n', upper(METHOD));
fprintf('Loading data info...\n');

fid = fopen(DataFile, 'r');
Total_Data = 0;
while ~feof(fid)
    fgetl(fid);
    Total_Data = Total_Data + 1;
end
fclose(fid);

if MaxSamples > 0
    Total_Data = min(Total_Data, MaxSamples);
end
fprintf('Samples to process: %d\n\n', Total_Data);

% Compute normalization from warmup
fprintf('Computing normalization...\n');
WarmupData = csvread(DataFile, 0, 0, [0, 0, 9999, Features-1]);
GlobalMin = min(WarmupData, [], 1);
GlobalMax = max(WarmupData, [], 1);
GlobalRange = GlobalMax - GlobalMin;
GlobalRange(GlobalRange < 1e-10) = 1;
clear WarmupData;

%% Process based on method
switch lower(METHOD)
    case 'original'
        OutputPrefix = 'KDD_M_';
        clear BOCEDS_Pre;
        
    case 'optimized'
        OutputPrefix = 'OPT_KDD_M_';
        clear BOCEDS_Pre_Optimized;
        
    case 'minibatch'
        OutputPrefix = 'MB_KDD_M_';
        clear BOCEDS_MiniBatch;
end

%% Main Processing
fprintf('Processing...\n\n');

Clusters = [];
Outliers = [];
CL = zeros(SaveInterval, 3);

totalStartTime = tic;
processedCount = 0;
batchIdx = 0;
clIdx = 0;
chunkSize = 10000;
chunkStartIdx = 1;

while chunkStartIdx <= Total_Data
    chunkEndIdx = min(chunkStartIdx + chunkSize - 1, Total_Data);
    currentChunkSize = chunkEndIdx - chunkStartIdx + 1;
    
    % Load chunk
    ChunkData = csvread(DataFile, chunkStartIdx - 1, 0, ...
        [chunkStartIdx - 1, 0, chunkEndIdx - 1, Features]);
    GroundTruth = ChunkData(:, Features + 1);
    ChunkData = ChunkData(:, 1:Features);
    
    % Normalize
    ChunkNorm = (ChunkData - GlobalMin) ./ GlobalRange;
    
    switch lower(METHOD)
        case 'original'
            % Original sample-by-sample
            for i = 1:currentChunkSize
                processedCount = processedCount + 1;
                clIdx = clIdx + 1;
                
                [Clusters, Outliers, clus] = BOCEDS_Pre(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], ChunkNorm(i,:));
                
                CL(clIdx, 1) = processedCount;
                CL(clIdx, 2) = GroundTruth(i);
                CL(clIdx, 3) = clus;
                
                if mod(processedCount, SaveInterval) == 0
                    saveBatch();
                end
            end
            
        case 'optimized'
            % Optimized sample-by-sample
            for i = 1:currentChunkSize
                processedCount = processedCount + 1;
                clIdx = clIdx + 1;
                
                [Clusters, Outliers, clus] = BOCEDS_Pre_Optimized(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], ChunkNorm(i,:));
                
                CL(clIdx, 1) = processedCount;
                CL(clIdx, 2) = GroundTruth(i);
                CL(clIdx, 3) = clus;
                
                if mod(processedCount, SaveInterval) == 0
                    saveBatch();
                end
            end
            
        case 'minibatch'
            % Mini-batch processing
            for mbStart = 1:MINI_BATCH_SIZE:currentChunkSize
                mbEnd = min(mbStart + MINI_BATCH_SIZE - 1, currentChunkSize);
                batchData = ChunkNorm(mbStart:mbEnd, :);
                mbSize = size(batchData, 1);
                
                [Clusters, Outliers, labels] = BOCEDS_MiniBatch(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], batchData);
                
                for i = 1:mbSize
                    processedCount = processedCount + 1;
                    clIdx = clIdx + 1;
                    
                    CL(clIdx, 1) = processedCount;
                    CL(clIdx, 2) = GroundTruth(mbStart + i - 1);
                    CL(clIdx, 3) = labels(i);
                    
                    if mod(processedCount, SaveInterval) == 0
                        saveBatch();
                    end
                end
            end
    end
    
    chunkStartIdx = chunkEndIdx + 1;
    clear ChunkData ChunkNorm GroundTruth;
end

totalTime = toc(totalStartTime);

%% Summary
fprintf('\n=================================================================\n');
fprintf('                    PROCESSING COMPLETE\n');
fprintf('=================================================================\n');
fprintf('  Method:                %s\n', upper(METHOD));
fprintf('  Samples processed:     %d\n', processedCount);
fprintf('  Total time:            %.2f seconds\n', totalTime);
fprintf('  Speed:                 %.0f samples/second\n', processedCount/totalTime);
fprintf('  Output prefix:         %s\n', OutputPrefix);

if ~isempty(Clusters) && isfield(Clusters, 'Centre')
    fprintf('  Final clusters:        %d\n', size(Clusters.Centre, 1));
end
fprintf('=================================================================\n');

%% Nested function for saving
    function saveBatch()
        batchIdx = batchIdx + 1;
        
        CLout = CL(1:clIdx, :);
        if ~isempty(Clusters) && isfield(Clusters, 'Macro')
            N = size(Clusters.Centre, 1);
            for idx2 = 1:clIdx
                if CLout(idx2, 3) <= N && CLout(idx2, 3) > 0
                    CLout(idx2, 3) = Clusters.Macro(CLout(idx2, 3));
                else
                    CLout(idx2, 3) = 0;
                end
            end
        end
        
        startSample = processedCount - SaveInterval + 1;
        filename = sprintf('%s%d_%d.csv', OutputPrefix, startSample, processedCount);
        dlmwrite(filename, CLout);
        
        currentTime = toc(totalStartTime);
        speed = processedCount / currentTime;
        eta = (Total_Data - processedCount) / speed;
        numClusters = 0;
        if ~isempty(Clusters) && isfield(Clusters, 'Centre')
            numClusters = size(Clusters.Centre, 1);
        end
        
        fprintf('Batch %3d | %6d/%d | Clusters: %3d | %.0f/s | ETA: %.1fm\n', ...
            batchIdx, processedCount, Total_Data, numClusters, speed, eta/60);
        
        CL = zeros(SaveInterval, 3);
        clIdx = 0;
    end
