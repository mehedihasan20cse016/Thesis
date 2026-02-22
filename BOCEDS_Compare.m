%% BOCEDS Comparison Runner
% Run and compare different BOCEDS versions
%
% Instructions:
%   1. Just run this file: >> BOCEDS_Compare
%   2. Results will be saved and displayed

clear;
clear functions;
clc;

fprintf('=================================================================\n');
fprintf('              BOCEDS VERSION COMPARISON\n');
fprintf('=================================================================\n\n');

%% Configuration
DataFile = 'KDDCUP.csv';
Features = 38;

% BOCEDS Parameters
MinRadius = 0.07;
MaxRadius = 0.12;
Fade = 1000;
MinThreshold = 8;

% Test Configuration
TestSamples = 490000;   % Use 50K samples for quick test (change to 490000 for full)
SaveInterval = 10000;

%% Check data file
if ~exist(DataFile, 'file')
    error('Data file %s not found! Place KDDCUP.csv in current folder.', DataFile);
end

%% Load and normalize data
fprintf('Loading data...\n');
DataIn = csvread(DataFile, 0, 0, [0, 0, TestSamples-1, Features]);
GroundTruth = DataIn(:, Features + 1);
DataIn = DataIn(:, 1:Features);

% Normalize
Mins = min(DataIn, [], 1);
Maxs = max(DataIn, [], 1);
Range = Maxs - Mins;
Range(Range < 1e-10) = 1;
DataNorm = (DataIn - Mins) ./ Range;

fprintf('Loaded %d samples with %d features\n\n', TestSamples, Features);

%% Select which version to run
fprintf('Select version to run:\n');
fprintf('  1. Original BOCEDS (BOCEDS_Pre)\n');
fprintf('  2. Online Optimized (BOCEDS_Pre_Online)\n');
fprintf('  3. Spatial Hash (BOCEDS_SpatialHash)\n');
fprintf('  4. Advanced Q1 Methods (BOCEDS_Advanced) - ADWIN, DBSTREAM, Reservoir\n');
fprintf('  5. CluStream++ (BOCEDS_CluStreamPP) - Pyramidal Time, CF-Tree, CUSUM\n');
fprintf('  6. Run ALL and compare\n\n');

choice = input('Enter choice (1-6) [default=2]: ');
if isempty(choice)
    choice = 2;
end

versions = {};
switch choice
    case 1
        versions = {'original'};
    case 2
        versions = {'online'};
    case 3
        versions = {'spatial'};
    case 4
        versions = {'advanced'};
    case 5
        versions = {'clustream'};
    case 6
        versions = {'original', 'online', 'spatial', 'advanced', 'clustream'};
    otherwise
        versions = {'online'};
end

%% Run selected versions
results = struct();

for v = 1:length(versions)
    version = versions{v};
    fprintf('\n--- Running: %s ---\n', upper(version));
    
    % Clear persistent variables
    clear BOCEDS_Pre BOCEDS_Pre_Online BOCEDS_SpatialHash
    
    % Set output prefix based on version
    switch version
        case 'original'
            OutputPrefix = 'KDD_M_';
        case 'online'
            OutputPrefix = 'OPT_KDD_M_';
        case 'spatial'
            OutputPrefix = 'SPATIAL_KDD_M_';
        case 'advanced'
            OutputPrefix = 'ADV_KDD_M_';
        case 'clustream'
            OutputPrefix = 'CLU_KDD_M_';
    end
    
    % Initialize
    CL = zeros(TestSamples, 3);
    clIdx = 0;
    
    tic;
    for idx = 1:TestSamples
        sample = DataNorm(idx, :);
        
        switch version
            case 'original'
                [Clusters, Outliers, clus] = BOCEDS_Pre(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], sample);
            case 'online'
                [Clusters, Outliers, clus] = BOCEDS_Pre_Online(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], sample);
            case 'spatial'
                [Clusters, Outliers, clus] = BOCEDS_SpatialHash(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], sample);
            case 'advanced'
                [Clusters, Outliers, clus] = BOCEDS_Advanced(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], sample);
            case 'clustream'
                [Clusters, Outliers, clus] = BOCEDS_CluStreamPP(...
                    [MinRadius, MaxRadius, MinThreshold, Fade], sample);
        end
        
        CL(idx, 1) = idx;
        CL(idx, 2) = GroundTruth(idx);
        CL(idx, 3) = clus;
        clIdx = clIdx + 1;
        
        % Save batch every SaveInterval
        if mod(idx, SaveInterval) == 0
            % Process labels
            CLout = CL(idx-SaveInterval+1:idx, :);
            if ~isempty(Clusters) && isfield(Clusters, 'Macro')
                N = size(Clusters.Centre, 1);
                for j = 1:SaveInterval
                    if CLout(j, 3) <= N && CLout(j, 3) > 0
                        CLout(j, 3) = Clusters.Macro(CLout(j, 3));
                    else
                        CLout(j, 3) = 0;
                    end
                end
            end
            
            % Save to file
            startSample = idx - SaveInterval + 1;
            filename = sprintf('%s%d_%d.csv', OutputPrefix, startSample, idx);
            dlmwrite(filename, CLout);
        end
        
        % Progress
        if mod(idx, 10000) == 0
            elapsed = toc;
            speed = idx / elapsed;
            fprintf('  %d/%d samples | %.0f samples/sec\n', idx, TestSamples, speed);
        end
    end
    elapsedTime = toc;
    
    % Store results
    results.(version).time = elapsedTime;
    results.(version).speed = TestSamples / elapsedTime;
    results.(version).clusters = size(Clusters.Centre, 1);
    results.(version).CL = CL;
    
    fprintf('  Completed: %.2f sec, %.0f samples/sec, %d clusters\n', ...
        elapsedTime, results.(version).speed, results.(version).clusters);
end

%% Display comparison
fprintf('\n=================================================================\n');
fprintf('                     RESULTS SUMMARY\n');
fprintf('=================================================================\n\n');

fprintf('%-15s | %10s | %12s | %10s\n', 'Version', 'Time (s)', 'Speed (/s)', 'Clusters');
fprintf('%-15s-|-%10s-|-%12s-|-%10s\n', '---------------', '----------', '------------', '----------');

versionNames = fieldnames(results);
for v = 1:length(versionNames)
    name = versionNames{v};
    fprintf('%-15s | %10.2f | %12.0f | %10d\n', ...
        name, results.(name).time, results.(name).speed, results.(name).clusters);
end

if length(versionNames) > 1 && isfield(results, 'original')
    fprintf('\nSpeedup vs Original:\n');
    baseTime = results.original.time;
    for v = 1:length(versionNames)
        name = versionNames{v};
        if ~strcmp(name, 'original')
            speedup = baseTime / results.(name).time;
            fprintf('  %s: %.2fx faster\n', name, speedup);
        end
    end
end

fprintf('\n=================================================================\n');
fprintf('Done! Run BOCEDS_Eva.m to evaluate accuracy.\n');
fprintf('=================================================================\n');
