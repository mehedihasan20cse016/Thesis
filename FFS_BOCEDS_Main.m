%% Fast Feature Selection BOCEDS (FFS-BOCEDS)
% Simplified approach: Train feature selector once, then run fast
%
% Key differences from ensemble approach:
%   - Feature selection done ONCE during warmup (not per-sample)
%   - 10-100x faster than online ensemble methods
%   - More stable clustering results
%   - Three methods: 'variance', 'correlation', 'hybrid', 'pca'
%
% Author: FFS-BOCEDS Project
% Date: 2025

clear;
clear functions;
clc;

fprintf('=================================================================\n');
fprintf('     FFS-BOCEDS: Fast Feature Selection + BOCEDS\n');
fprintf('=================================================================\n\n');

%% ==================== CONFIGURATION ====================
% Data Configuration
DataFile = 'KDDCUP.csv';
OriginalFeatures = 38;

% Feature Selection Configuration
TargetFeatures = 20;              % Target number of features to keep
FSMethod = 'hybrid';              % 'variance', 'correlation', 'pca', 'hybrid'
WarmupSamples = 10000;            % Samples for training feature selector

% BOCEDS Parameters (tuned for reduced features)
MinRadius = 0.06;
MaxRadius = 0.15;
Fade = 1500;
MinThreshold = 5;

% Processing Configuration
MaxSamples = 490000;
SaveInterval = 10000;
OutputPrefix = 'FFS_KDD_M_';

%% ==================== INITIALIZATION ====================
fprintf('Step 1: Loading data info...\n');

if ~exist(DataFile, 'file')
    error('Data file %s not found!', DataFile);
end

% Get total samples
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
fprintf('  Total samples to process: %d\n\n', Total_Data);

%% ==================== FEATURE SELECTION (ONE-TIME) ====================
fprintf('Step 2: Training Feature Selector (%s method)...\n', FSMethod);
tic;

% Load warmup data
WarmupData = csvread(DataFile, 0, 0, [0, 0, WarmupSamples-1, OriginalFeatures-1]);

% Compute normalization parameters from warmup
GlobalMin = min(WarmupData, [], 1);
GlobalMax = max(WarmupData, [], 1);
GlobalRange = GlobalMax - GlobalMin;
GlobalRange(GlobalRange < 1e-10) = 1;

% Normalize warmup data
WarmupNorm = (WarmupData - GlobalMin) ./ GlobalRange;

% Train feature selector (ONE TIME ONLY)
FastFeatureSelector('reset');
[selectedFeatures, ~, fsStats] = FastFeatureSelector('train', WarmupNorm, TargetFeatures, FSMethod);

trainTime = toc;
fprintf('  Training completed in %.2f seconds\n', trainTime);
fprintf('  Selected %d features: [%s]\n', length(selectedFeatures), num2str(selectedFeatures));
fprintf('  Dimension reduction: %.1f%%\n\n', fsStats.reduction_percent);

% Clear warmup data
clear WarmupData WarmupNorm;

%% ==================== MAIN PROCESSING ====================
fprintf('Step 3: Running BOCEDS with selected features...\n\n');

% Initialize BOCEDS
Outliers = [];
Clusters = [];
CL = zeros(SaveInterval, 3);

% Reset BOCEDS state
clear BOCEDS_Pre;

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
        [chunkStartIdx - 1, 0, chunkEndIdx - 1, OriginalFeatures]);
    
    GroundTruth = ChunkData(:, OriginalFeatures + 1);
    ChunkData = ChunkData(:, 1:OriginalFeatures);
    
    % Normalize chunk (using global parameters)
    ChunkNorm = (ChunkData - GlobalMin) ./ GlobalRange;
    
    % Process each sample
    for i = 1:currentChunkSize
        processedCount = processedCount + 1;
        clIdx = clIdx + 1;
        
        % Apply feature selection (FAST - just indexing)
        fullSample = ChunkNorm(i, :);
        reducedSample = fullSample(selectedFeatures);
        
        % Run BOCEDS on reduced features
        [Clusters, Outliers, clus] = BOCEDS_Pre(...
            [MinRadius, MaxRadius, MinThreshold, Fade], reducedSample);
        
        % Store result
        CL(clIdx, 1) = processedCount;
        CL(clIdx, 2) = GroundTruth(i);
        CL(clIdx, 3) = clus;
        
        % Save batch
        if mod(processedCount, SaveInterval) == 0
            batchIdx = batchIdx + 1;
            
            % Process labels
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
            
            % Save
            startSample = processedCount - SaveInterval + 1;
            filename = sprintf('%s%d_%d.csv', OutputPrefix, startSample, processedCount);
            dlmwrite(filename, CLout);
            
            % Progress
            currentTime = toc(totalStartTime);
            speed = processedCount / currentTime;
            eta = (Total_Data - processedCount) / speed;
            
            numClusters = 0;
            if ~isempty(Clusters) && isfield(Clusters, 'Centre')
                numClusters = size(Clusters.Centre, 1);
            end
            
            fprintf('Batch %3d | %6d/%d | Clusters: %3d | Speed: %.0f/s | ETA: %.1fm\n', ...
                batchIdx, processedCount, Total_Data, numClusters, speed, eta/60);
            
            CL = zeros(SaveInterval, 3);
            clIdx = 0;
        end
    end
    
    chunkStartIdx = chunkEndIdx + 1;
    clear ChunkData ChunkNorm GroundTruth;
end

totalTime = toc(totalStartTime);

%% ==================== SUMMARY ====================
fprintf('\n=================================================================\n');
fprintf('                    FFS-BOCEDS COMPLETE\n');
fprintf('=================================================================\n');
fprintf('  Total samples:         %d\n', processedCount);
fprintf('  Total time:            %.2f seconds\n', totalTime);
fprintf('  Speed:                 %.0f samples/second\n', processedCount/totalTime);
fprintf('  Feature reduction:     %d -> %d (%.1f%%)\n', ...
    OriginalFeatures, TargetFeatures, fsStats.reduction_percent);
fprintf('  Method:                %s\n', FSMethod);
fprintf('  Selected features:     [%s]\n', num2str(selectedFeatures));
fprintf('  Output prefix:         %s\n', OutputPrefix);
fprintf('=================================================================\n');

% Save metadata
metadata = struct();
metadata.method = FSMethod;
metadata.selectedFeatures = selectedFeatures;
metadata.totalTime = totalTime;
metadata.samplesProcessed = processedCount;
metadata.speed = processedCount / totalTime;
save('FFS_BOCEDS_Metadata.mat', 'metadata');
