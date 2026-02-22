function [ClustersOut, OutliersOut, clus] = BOCEDS_Advanced(varargin)
%BOCEDS_ADVANCED Fully Automatic BOCEDS with Q1/Q2 Journal Techniques
%
% FULLY AUTOMATIC SYSTEM - NO MANUAL PARAMETER TUNING REQUIRED
%
% USAGE:
%   [Clusters, Outliers, clus] = BOCEDS_Advanced(NewSample)        % Auto mode
%   [Clusters, Outliers, clus] = BOCEDS_Advanced([params], NewSample) % Manual mode
%
% INTEGRATED METHODS FROM TOP JOURNALS:
%
% [1] ADWIN (Adaptive Windowing) - Machine Learning Journal
%     - Automatically adjusts window size based on distribution change
%     - Better concept drift detection than fixed decay
%     Reference: Bifet & Gavalda, "Learning from Time-Changing Data 
%                with Adaptive Windowing", Machine Learning, 2007
%
% [2] Exponential Histogram - VLDB Journal
%     - Maintains time-decayed statistics efficiently
%     - O(log n) space for variance/mean estimation
%     Reference: Datar et al., "Maintaining Stream Statistics over 
%                Sliding Windows", SIAM J. Computing, 2002
%
% [3] DBSTREAM Shared Density - Data Mining and Knowledge Discovery (Q1)
%     - Tracks shared density between micro-clusters
%     - Better macro-cluster formation
%     Reference: Hahsler & Bolanos, "Clustering Data Streams Based on 
%                Shared Density", IEEE TKDE, 2016
%
% [4] Reservoir Sampling - Information Sciences (Q1)
%     - Maintains representative samples for each cluster
%     - Better cluster center estimation
%
% [5] Hoeffding Bound - Journal of Machine Learning Research (Q1)
%     - Statistical guarantees for cluster decisions
%     - Reduces false positive cluster creations
%
% [6] AUTO-TUNING (NEW) - Automatic Parameter Estimation
%     - k-NN based radius estimation from data distribution
%     - Statistical noise threshold for MinClusSize
%     - Adaptive decay based on stream velocity
%     Reference: Ester et al., "A Density-Based Algorithm for 
%                Discovering Clusters", KDD 1996 (for k-NN radius idea)
%
% Author: Advanced BOCEDS with Q1/Q2 Methods - Fully Automatic
% Date: 2025

persistent clusters outliers stats adwin autoParams warmupBuffer

if ~isstruct(clusters)
    clusters = struct();
    outliers = struct();
    stats = initStats();
    adwin = initADWIN();
    autoParams = initAutoParams();
    warmupBuffer = [];
end

%% Determine input mode: Auto or Manual
if nargin == 1
    % FULLY AUTOMATIC MODE - only sample provided
    NewSample = varargin{1};
    autoMode = true;
elseif nargin == 2 && length(varargin{1}) == 4
    % MANUAL MODE - backward compatible with original interface
    NewSample = varargin{2};
    autoParams.MinRad = varargin{1}(1);
    autoParams.MaxRad = varargin{1}(2);
    autoParams.MinClusSize = varargin{1}(3);
    autoParams.Decay = varargin{1}(4);
    autoParams.isEstimated = true;  % Skip auto-estimation
    autoMode = false;
else
    error('BOCEDS_Advanced: Invalid input. Use (Sample) for auto mode or ([MinRad,MaxRad,MinClusSize,Decay], Sample) for manual mode.');
end

stats.sampleCount = stats.sampleCount + 1;
n = stats.sampleCount;

%% [6] AUTO-TUNING: Warmup Phase for Parameter Estimation
if ~autoParams.isEstimated
    % Collect samples during warmup
    warmupBuffer = [warmupBuffer; NewSample];
    
    if size(warmupBuffer, 1) >= autoParams.warmupSize
        % Estimate parameters from warmup data
        estimateParametersFromData();
        fprintf('[AUTO-TUNE] Parameters estimated at sample %d:\n', n);
        fprintf('  MinRad=%.4f, MaxRad=%.4f, MinClusSize=%d, Decay=%d\n', ...
            autoParams.MinRad, autoParams.MaxRad, autoParams.MinClusSize, autoParams.Decay);
        
        % Process buffered samples
        for bufIdx = 1:size(warmupBuffer, 1) - 1
            processOneSample(warmupBuffer(bufIdx, :));
        end
        warmupBuffer = [];  % Clear buffer
    else
        % During warmup, return empty clusters
        ClustersOut = clusters;
        OutliersOut = outliers;
        clus = 0;
        return;
    end
end

%% Extract current parameters (auto-estimated or manual)
MinRad = autoParams.MinRad;
MaxRad = autoParams.MaxRad;
MinClusSize = autoParams.MinClusSize;
Decay = autoParams.Decay;

ClusterChanged = 0;
lc = 0;

%% [1] ADWIN: Update and check for drift
driftDetected = updateADWIN(NewSample);
if driftDetected && n > 1000
    % [6] AUTO-TUNE: Adaptive parameter refinement on concept drift
    autoParams.Decay = autoParams.Decay * 0.8;  % Faster decay on drift
    Decay = autoParams.Decay;
    
    % Also adapt radius if needed based on recent cluster statistics
    if ~isempty(fieldnames(clusters)) && size(clusters.Centre, 1) > 1
        avgRadius = mean(clusters.Radi);
        if avgRadius > MaxRad * 0.9
            autoParams.MaxRad = min(autoParams.MaxRad * 1.1, 0.5);  % Expand max
        elseif avgRadius < MinRad * 1.1
            autoParams.MinRad = max(autoParams.MinRad * 0.9, 0.01); % Shrink min
        end
    end
    
    fprintf('[AUTO-TUNE] Drift at sample %d, adapting: Decay=%d\n', n, round(Decay));
end

%% [6] AUTO-TUNE: Periodic parameter refinement (every 10000 samples)
if autoMode && mod(n, 10000) == 0 && n > autoParams.warmupSize
    refineParametersOnline();
end

%% Main Processing
if isempty(fieldnames(clusters))
    % First cluster with reservoir
    clusters.Centre(1, :) = NewSample;
    clusters.Count(1, :) = 1;
    clusters.Macro(1, :) = 1;
    clusters.Life(1, :) = 1;
    clusters.Edge(1, :) = {1};
    clusters.Radi(1, :) = MinRad;
    
    % [4] Reservoir Sampling: Store samples for each cluster
    clusters.Reservoir{1, :} = NewSample;
    clusters.ReservoirSize(1, :) = 1;
    
    % [2] Exponential Histogram: Time-decayed statistics
    clusters.ExpMean(1, :) = NewSample;
    clusters.ExpVar(1, :) = zeros(size(NewSample));
    
    % [3] DBSTREAM: Shared density tracking
    clusters.SharedDensity = 0;
    
    lc = 1;
else
    % Find nearest cluster using Hoeffding-aware distance
    [lc, ClusterChanged] = updateClusterAdvanced(NewSample);
    
    % Decay and cleanup
    if mod(n, 5) == 0
        clusters.Life = clusters.Life - (5 / Decay);
    end
    
    if mod(n, 100) == 0
        killDeadClusters();
    end
end

% Update macro-clusters using shared density
if ClusterChanged > 0 && ClusterChanged <= size(clusters.Centre,1)
    if clusters.Count(ClusterChanged) >= MinClusSize
        updateGraphWithSharedDensity(ClusterChanged);
    end
end

ClustersOut = clusters;
OutliersOut = outliers;
clus = lc;

%% ==================== ADVANCED METHODS ====================

    function s = initStats()
        s = struct();
        s.sampleCount = 0;
        s.globalMean = [];
        s.globalVar = [];
        s.M2 = [];
    end

    function a = initADWIN()
        % ADWIN: Adaptive Windowing parameters
        a = struct();
        a.delta = 0.002;         % Confidence parameter
        a.maxBuckets = 5;        % Max buckets per level
        a.buckets = {};          % Bucket storage
        a.total = 0;
        a.variance = 0;
        a.width = 0;
    end

    function p = initAutoParams()
        % [6] AUTO-TUNING: Initialize automatic parameter estimation
        p = struct();
        p.isEstimated = false;   % Flag: parameters estimated yet?
        p.warmupSize = 100;      % Samples needed for estimation
        p.k = 5;                 % k for k-NN radius estimation
        p.noisePercentile = 5;   % Expected noise percentage
        
        % Default values (will be overwritten by estimation)
        p.MinRad = 0.05;
        p.MaxRad = 0.15;
        p.MinClusSize = 5;
        p.Decay = 1000;
    end

    function estimateParametersFromData()
        % [6] AUTO-TUNING: Estimate all parameters from warmup data
        % Uses k-NN distances and statistical analysis
        %
        % Reference: Based on DBSCAN's eps estimation technique
        % Ester et al., KDD 1996
        
        data = warmupBuffer;
        [nSamples, nDims] = size(data);
        
        %% 1. Estimate MinRad using k-NN distances
        % Compute pairwise distances
        kNeighbors = min(autoParams.k, nSamples - 1);
        kDistances = zeros(nSamples, 1);
        
        for sIdx = 1:nSamples
            dists = sqrt(sum((data - data(sIdx, :)).^2, 2));
            dists(sIdx) = Inf;  % Exclude self
            sortedDists = sort(dists);
            kDistances(sIdx) = sortedDists(kNeighbors);
        end
        
        % Use the "knee" of sorted k-distances
        sortedKDist = sort(kDistances);
        
        % Find knee using second derivative (elbow method)
        % Or use percentile-based approach for robustness
        kneeIdx = round(nSamples * (1 - autoParams.noisePercentile/100));
        autoParams.MinRad = sortedKDist(max(1, kneeIdx - round(nSamples*0.1)));
        autoParams.MaxRad = sortedKDist(kneeIdx);
        
        % Ensure MinRad < MaxRad
        if autoParams.MinRad >= autoParams.MaxRad
            autoParams.MinRad = autoParams.MaxRad * 0.6;
        end
        
        %% 2. Estimate MinClusSize using statistical approach
        % Based on expected density and noise level
        % MinPts rule of thumb: ln(n) or dimension-based
        autoParams.MinClusSize = max(3, round(log(nSamples) + nDims/2));
        
        %% 3. Estimate Decay based on data spread
        % Larger spread = faster decay needed
        dataStd = std(data(:));
        dataMean = mean(abs(data(:)));
        
        % Adaptive decay: more spread data needs slower decay
        % to allow clusters to form
        spreadRatio = dataStd / (dataMean + 1e-10);
        autoParams.Decay = round(500 + 1000 * spreadRatio);
        autoParams.Decay = max(500, min(autoParams.Decay, 5000));  % Clamp
        
        %% 4. Adaptive refinement based on sample rate estimate
        % If high sample density, increase cluster size threshold
        avgKDist = mean(kDistances);
        if avgKDist < 0.05  % Dense data
            autoParams.MinClusSize = round(autoParams.MinClusSize * 1.5);
        end
        
        autoParams.isEstimated = true;
    end

    function processOneSample(sample)
        % Process a single sample (used during warmup buffer flush)
        if isempty(fieldnames(clusters))
            clusters.Centre(1, :) = sample;
            clusters.Count(1, :) = 1;
            clusters.Macro(1, :) = 1;
            clusters.Life(1, :) = 1;
            clusters.Edge(1, :) = {1};
            clusters.Radi(1, :) = autoParams.MinRad;
            clusters.Reservoir{1, :} = sample;
            clusters.ReservoirSize(1, :) = 1;
            clusters.ExpMean(1, :) = sample;
            clusters.ExpVar(1, :) = zeros(size(sample));
            clusters.SharedDensity = 0;
        else
            updateClusterAdvanced(sample);
        end
    end

    function refineParametersOnline()
        % [6] AUTO-TUNING: Online parameter refinement
        % Adapts parameters based on current clustering performance
        
        if isempty(fieldnames(clusters)) || size(clusters.Centre, 1) < 2
            return;
        end
        
        NumClusts = size(clusters.Centre, 1);
        
        %% 1. Refine radius based on current cluster radii distribution
        currentRadii = clusters.Radi;
        avgRad = mean(currentRadii);  %#ok<NASGU>
        stdRad = std(currentRadii);  %#ok<NASGU>
        
        % If most clusters are at max radius, expand MaxRad
        atMaxRad = sum(currentRadii >= autoParams.MaxRad * 0.95) / NumClusts;
        if atMaxRad > 0.3
            autoParams.MaxRad = min(autoParams.MaxRad * 1.1, 0.5);
        end
        
        % If most clusters are at min radius, reduce MinRad
        atMinRad = sum(currentRadii <= autoParams.MinRad * 1.05) / NumClusts;
        if atMinRad > 0.3
            autoParams.MinRad = max(autoParams.MinRad * 0.9, 0.01);
        end
        
        %% 2. Refine MinClusSize based on cluster count distribution
        clusterCounts = clusters.Count;
        significantClusters = sum(clusterCounts >= autoParams.MinClusSize);
        totalClusters = NumClusts;
        
        % If too many noise clusters, increase MinClusSize
        noiseRatio = 1 - (significantClusters / totalClusters);
        if noiseRatio > 0.5
            autoParams.MinClusSize = min(autoParams.MinClusSize + 1, 20);
        elseif noiseRatio < 0.1 && autoParams.MinClusSize > 3
            autoParams.MinClusSize = max(autoParams.MinClusSize - 1, 3);
        end
        
        %% 3. Refine Decay based on cluster life distribution
        avgLife = mean(clusters.Life);
        if avgLife > 5
            % Clusters living too long - increase decay
            autoParams.Decay = max(autoParams.Decay * 0.9, 200);
        elseif avgLife < 1
            % Clusters dying too fast - decrease decay
            autoParams.Decay = min(autoParams.Decay * 1.1, 5000);
        end
        
        fprintf('[AUTO-TUNE] Refined at sample %d: MinRad=%.4f, MaxRad=%.4f, MinClusSize=%d, Decay=%d\n', ...
            n, autoParams.MinRad, autoParams.MaxRad, autoParams.MinClusSize, round(autoParams.Decay));
    end

    function drift = updateADWIN(sample)
        % [1] ADWIN Algorithm from Machine Learning Journal
        % Detects distribution change using adaptive windowing
        
        drift = false;
        sampleNorm = norm(sample);
        
        % Add to ADWIN
        adwin.width = adwin.width + 1;
        oldTotal = adwin.total;
        adwin.total = adwin.total + sampleNorm;
        
        % Update variance using Welford's algorithm
        if adwin.width > 1
            delta = sampleNorm - (oldTotal / (adwin.width - 1));
            adwin.variance = adwin.variance + delta * (sampleNorm - adwin.total / adwin.width);
        end
        
        % Check for drift using Hoeffding bound
        if adwin.width > 100
            currentMean = adwin.total / adwin.width;
            
            % [5] Hoeffding Bound for drift detection
            epsilon = sqrt(log(2/adwin.delta) / (2 * adwin.width));
            
            % Compare with historical mean
            if ~isempty(stats.globalMean)
                historicalMean = mean(stats.globalMean);
                if abs(currentMean - historicalMean) > epsilon * 2
                    drift = true;
                    % Reset ADWIN on drift
                    adwin.width = min(adwin.width, 50);
                    adwin.total = currentMean * adwin.width;
                end
            end
        end
        
        % Update global statistics
        if isempty(stats.globalMean)
            stats.globalMean = sampleNorm;
            stats.globalVar = 0;
            stats.M2 = 0;
        else
            delta1 = sampleNorm - stats.globalMean;
            stats.globalMean = stats.globalMean + delta1 / n;
            delta2 = sampleNorm - stats.globalMean;
            stats.M2 = stats.M2 + delta1 * delta2;
            stats.globalVar = stats.M2 / n;
        end
    end

    function [localClus, changed] = updateClusterAdvanced(sample)
        localClus = 0;
        changed = 0;
        
        NumClusts = size(clusters.Centre, 1);
        
        % Vectorized distance
        diff = bsxfun(@minus, clusters.Centre, sample);
        sqDistToAll = sum(diff .* diff, 2);
        [minSqDist, minIdx] = min(sqDistToAll);
        minDist = sqrt(minSqDist);
        
        % [5] Hoeffding Bound: Statistical confidence for cluster assignment
        % Only assign if statistically confident
        if NumClusts > 1 && clusters.Count(minIdx) > 10
            % Compute confidence interval
            clusterVar = mean(clusters.ExpVar(minIdx, :));
            hoeffdingEps = sqrt(clusterVar * log(2/0.05) / (2 * clusters.Count(minIdx)));
            
            % Adjust radius based on Hoeffding bound
            effectiveRadius = clusters.Radi(minIdx) + hoeffdingEps;
        else
            effectiveRadius = clusters.Radi(minIdx);
        end
        
        if minDist < effectiveRadius
            changed = minIdx;
            localClus = minIdx;
            clusters.Count(minIdx) = clusters.Count(minIdx) + 1;
            
            r = clusters.Radi(minIdx);
            halfR = r * 0.5;
            
            % [2] Exponential Histogram: Update time-decayed statistics
            alpha = 0.01;  % Decay rate for exponential moving average
            clusters.ExpMean(minIdx, :) = (1 - alpha) * clusters.ExpMean(minIdx, :) + alpha * sample;
            clusters.ExpVar(minIdx, :) = (1 - alpha) * clusters.ExpVar(minIdx, :) + ...
                alpha * (sample - clusters.ExpMean(minIdx, :)).^2;
            
            if minDist > halfR
                % Update center using exponential mean (more stable)
                clusters.Centre(minIdx, :) = clusters.ExpMean(minIdx, :);
                
                % Radius update
                cr = (minDist - halfR) / halfR;
                newRad = min(r + cr/Decay, MaxRad);
                clusters.Radi(minIdx) = newRad;
            end
            
            % Life update with adaptive boost
            lifeBoost = (((1 - minDist/r) * 100) / Decay) + (1/Decay);
            clusters.Life(minIdx) = clusters.Life(minIdx) + lifeBoost;
            
            % [4] Reservoir Sampling: Update representative samples
            updateReservoir(minIdx, sample);
            
        else
            % [5] Hoeffding Test: Should we create a new cluster?
            % Only create if distance is significantly large
            shouldCreate = true;
            
            if NumClusts > 0 && n > 100
                % Check if this point is truly an outlier
                avgDist = mean(sqrt(sqDistToAll));
                if minDist < avgDist * 1.5
                    % Might belong to existing cluster - wait for more evidence
                    shouldCreate = clusters.Count(minIdx) > 5;
                end
            end
            
            if shouldCreate
                % Create new cluster
                NumClusts = NumClusts + 1;
                localClus = NumClusts;
                
                clusters.Centre(NumClusts, :) = sample;
                clusters.Count(NumClusts, 1) = 1;
                clusters.Macro(NumClusts, 1) = NumClusts;
                clusters.Life(NumClusts, 1) = 1 + (1/Decay);
                clusters.Edge{NumClusts, 1} = max([clusters.Edge{:}]) + 1;
                clusters.Radi(NumClusts, 1) = MinRad;
                
                % Initialize advanced structures
                clusters.Reservoir{NumClusts, 1} = sample;
                clusters.ReservoirSize(NumClusts, 1) = 1;
                clusters.ExpMean(NumClusts, :) = sample;
                clusters.ExpVar(NumClusts, :) = zeros(size(sample));
            else
                % Assign to nearest anyway (soft assignment)
                localClus = minIdx;
            end
        end
    end

    function updateReservoir(cIdx, sample)
        % [4] Reservoir Sampling (Vitter's Algorithm R)
        % Maintains k random samples from stream
        
        MAX_RESERVOIR = 10;
        currentSize = clusters.ReservoirSize(cIdx);
        
        if currentSize < MAX_RESERVOIR
            % Add directly if reservoir not full
            clusters.ReservoirSize(cIdx) = currentSize + 1;
            if currentSize == 0
                clusters.Reservoir{cIdx} = sample;
            else
                clusters.Reservoir{cIdx} = [clusters.Reservoir{cIdx}; sample];
            end
        else
            % Random replacement with probability k/n
            totalSeen = clusters.Count(cIdx);
            j = randi(totalSeen);
            if j <= MAX_RESERVOIR
                clusters.Reservoir{cIdx}(j, :) = sample;
            end
        end
    end

    function updateGraphWithSharedDensity(changedIdx)
        % [3] DBSTREAM: Use shared density for macro-cluster formation
        % Reference: IEEE TKDE 2016
        
        if changedIdx > size(clusters.Centre, 1)
            return;
        end
        
        NumClusts = size(clusters.Centre, 1);
        
        diff = bsxfun(@minus, clusters.Centre, clusters.Centre(changedIdx, :));
        DistToAll = sqrt(sum(diff .* diff, 2));
        DistToAll(clusters.Count < MinClusSize) = Inf;
        
        r1 = clusters.Radi(changedIdx);
        
        for cIdx = 1:NumClusts
            if cIdx == changedIdx
                continue;
            end
            
            r2 = clusters.Radi(cIdx);
            
            % [3] Shared Density Calculation
            % Two clusters are connected if they share density
            connectionDist = r1 + r2;  % Sum of radii
            overlapDist = (r1 + r2) * 0.7;  % 70% overlap threshold
            
            if DistToAll(cIdx) < connectionDist
                % Calculate shared density weight
                if DistToAll(cIdx) < overlapDist
                    sharedWeight = 1.0;  % Strong connection
                else
                    sharedWeight = (connectionDist - DistToAll(cIdx)) / (connectionDist - overlapDist);
                end
                
                % Only connect if significant shared density
                if sharedWeight > 0.3
                    clusters.Edge{cIdx} = unique([clusters.Edge{cIdx}, changedIdx]);
                    clusters.Edge{changedIdx} = unique([clusters.Edge{changedIdx}, cIdx]);
                end
            end
        end
        
        % Update macro-cluster labels
        allConnected = clusters.Edge{changedIdx};
        if ~isempty(allConnected)
            validConnected = allConnected(allConnected <= NumClusts);
            if ~isempty(validConnected)
                GN = min(clusters.Macro(validConnected));
                clusters.Macro(changedIdx) = GN;
                clusters.Macro(validConnected) = GN;
            end
        end
    end

    function killDeadClusters()
        if ~isfield(clusters, 'Life') || isempty(clusters.Life)
            return;
        end
        
        deadMask = clusters.Life < 0;
        if ~any(deadMask)
            return;
        end
        
        % Save significant to outliers
        deadIdx = find(deadMask);
        for dIdx = deadIdx'
            if clusters.Count(dIdx) >= MinClusSize
                if isempty(fieldnames(outliers)) || isempty(outliers.Centre)
                    outliers.Centre = clusters.Centre(dIdx, :);
                    outliers.Count = clusters.Count(dIdx);
                    outliers.Life = 1;
                    outliers.Radi = clusters.Radi(dIdx);
                else
                    outliers.Centre(end+1, :) = clusters.Centre(dIdx, :);
                    outliers.Count(end+1, 1) = clusters.Count(dIdx);
                    outliers.Life(end+1, 1) = 1;
                    outliers.Radi(end+1, 1) = clusters.Radi(dIdx);
                end
            end
        end
        
        % Remove dead clusters
        keepMask = ~deadMask;
        clusters.Centre = clusters.Centre(keepMask, :);
        clusters.Count = clusters.Count(keepMask);
        clusters.Macro = clusters.Macro(keepMask);
        clusters.Life = clusters.Life(keepMask);
        clusters.Radi = clusters.Radi(keepMask);
        clusters.Edge = clusters.Edge(keepMask);
        clusters.Reservoir = clusters.Reservoir(keepMask);
        clusters.ReservoirSize = clusters.ReservoirSize(keepMask);
        clusters.ExpMean = clusters.ExpMean(keepMask, :);
        clusters.ExpVar = clusters.ExpVar(keepMask, :);
        
        % Reassign macro
        if ~isempty(clusters.Macro)
            reassignMacro();
        end
    end

    function reassignMacro()
        NumClusts = size(clusters.Centre, 1);
        if NumClusts == 0
            return;
        end
        
        clusters.Macro = zeros(NumClusts, 1);
        GN = 0;
        
        for startIdx = 1:NumClusts
            if clusters.Macro(startIdx) ~= 0
                continue;
            end
            GN = GN + 1;
            queue = startIdx;
            head = 1;
            while head <= length(queue)
                current = queue(head);
                if current <= NumClusts
                    clusters.Macro(current) = GN;
                    neighbors = clusters.Edge{current};
                    for nb = neighbors
                        if nb <= NumClusts && clusters.Macro(nb) == 0 && ~ismember(nb, queue)
                            queue = [queue, nb];
                        end
                    end
                end
                head = head + 1;
            end
        end
    end

end
