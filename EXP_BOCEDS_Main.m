%% Expert Feature Selection BOCEDS (EXP-BOCEDS)
% Uses domain knowledge - known important KDD features
% FASTEST approach - zero feature selection computation!
%
% Author: EXP-BOCEDS Project

clear;
clear functions;
clc;

fprintf('=================================================================\n');
fprintf('     EXP-BOCEDS: Expert Feature Selection + BOCEDS\n');
fprintf('=================================================================\n\n');

%% ==================== CONFIGURATION ====================
DataFile = 'KDDCUP.csv';
OriginalFeatures = 38;

% Feature Selection: 'minimal'(10), 'compact'(20), 'balanced'(25), 'full'(38)
FeatureLevel = 'compact';

% BOCEDS Parameters
MinRadius = 0.06;
MaxRadius = 0.14;
Fade = 1500;
MinThreshold = 5;

% Processing
MaxSamples = 490000;
SaveInterval = 10000;
OutputPrefix = 'EXP_KDD_M_';

%% ==================== GET EXPERT FEATURES ====================
fprintf('Step 1: Using Expert Feature Selection...\n');
[selectedFeatures, featureNames] = KDD_ExpertFeatures(FeatureLevel);
fprintf('  Selected %d features\n', length(selectedFeatures));
fprintf('  Reduction: %.1f%%\n\n', (1 - length(selectedFeatures)/OriginalFeatures)*100);

%% ==================== LOAD NORMALIZATION PARAMS ====================
fprintf('Step 2: Computing normalization from sample...\n');
WarmupSize = 10000;
WarmupData = csvread(DataFile, 0, 0, [0, 0, WarmupSize-1, OriginalFeatures-1]);
GlobalMin = min(WarmupData, [], 1);
GlobalMax = max(WarmupData, [], 1);
GlobalRange = GlobalMax - GlobalMin;
GlobalRange(GlobalRange < 1e-10) = 1;
clear WarmupData;
fprintf('  Done\n\n');

%% ==================== GET TOTAL SAMPLES ====================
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

%% ==================== MAIN PROCESSING ====================
fprintf('Step 3: Processing %d samples...\n\n', Total_Data);

clear BOCEDS_Pre;
Outliers = [];
Clusters = [];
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
        [chunkStartIdx - 1, 0, chunkEndIdx - 1, OriginalFeatures]);
    GroundTruth = ChunkData(:, OriginalFeatures + 1);
    ChunkData = ChunkData(:, 1:OriginalFeatures);
    
    % Normalize
    ChunkNorm = (ChunkData - GlobalMin) ./ GlobalRange;
    
    for i = 1:currentChunkSize
        processedCount = processedCount + 1;
        clIdx = clIdx + 1;
        
        % Expert feature selection (just indexing - INSTANT)
        reducedSample = ChunkNorm(i, selectedFeatures);
        
        % Run BOCEDS
        [Clusters, Outliers, clus] = BOCEDS_Pre(...
            [MinRadius, MaxRadius, MinThreshold, Fade], reducedSample);
        
        CL(clIdx, 1) = processedCount;
        CL(clIdx, 2) = GroundTruth(i);
        CL(clIdx, 3) = clus;
        
        if mod(processedCount, SaveInterval) == 0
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
    end
    
    chunkStartIdx = chunkEndIdx + 1;
end

totalTime = toc(totalStartTime);

%% ==================== SUMMARY ====================
fprintf('\n=================================================================\n');
fprintf('                    EXP-BOCEDS COMPLETE\n');
fprintf('=================================================================\n');
fprintf('  Samples processed:     %d\n', processedCount);
fprintf('  Total time:            %.2f seconds\n', totalTime);
fprintf('  Speed:                 %.0f samples/second\n', processedCount/totalTime);
fprintf('  Features:              %d -> %d (%s level)\n', ...
    OriginalFeatures, length(selectedFeatures), FeatureLevel);
fprintf('  Output:                %s*.csv\n', OutputPrefix);
fprintf('=================================================================\n');
