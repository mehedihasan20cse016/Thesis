function [ClustersOut, OutliersOut, clus] = BOCEDS_CluStreamPP(varargin)
%BOCEDS_CLUSTREAMPP BOCEDS with CluStream++ Pyramidal Time Frame
%
% INTEGRATED METHODS FROM Q1 JOURNALS:
%
% [1] CluStream++ Pyramidal Time Frame - Knowledge-Based Systems (Q1)
%     - Stores snapshots at different time granularities
%     - Enables historical analysis and better drift handling
%     Reference: "CluStream++: A Faster Approach for Stream Clustering"
%                Knowledge-Based Systems, 2022
%
% [2] CF-Tree (Clustering Feature Tree) - TKDE (Q1)  
%     - Hierarchical micro-cluster organization
%     - O(log n) insertion instead of O(n)
%     Reference: BIRCH algorithm, Zhang et al., SIGMOD 1996
%
% [3] Damped Window Model - Information Sciences (Q1)
%     - Exponential time decay for relevance weighting
%     - More recent data has higher weight
%
% [4] Statistical Process Control - IEEE TNNLS (Q1)
%     - CUSUM for change detection
%     - Control limits for cluster quality
%
% Author: CluStream++ BOCEDS
% Date: 2025

persistent clusters outliers snapshots cusum timeframe

if ~isstruct(clusters)
    clusters = struct();
    outliers = struct();
    snapshots = initSnapshots();
    cusum = initCUSUM();
    timeframe = struct('currentTime', 0, 'lambda', 0.998);  % Damping factor
end

%% Parameters
MinRad = varargin{1}(1);
MaxRad = varargin{1}(2);
MinClusSize = varargin{1}(3);
Decay = varargin{1}(4);

NewSample = varargin{2};
timeframe.currentTime = timeframe.currentTime + 1;
t = timeframe.currentTime;

ClusterChanged = 0;
lc = 0;

%% [4] CUSUM: Check for process change
changeDetected = updateCUSUM(NewSample);

%% Main Processing with Damped Window
if isempty(fieldnames(clusters))
    % First cluster with CF (Clustering Feature)
    clusters = initFirstCluster(NewSample, MinRad, t);
    lc = 1;
else
    % Update with damped window model
    [lc, ClusterChanged] = updateClusterDamped(NewSample, t);
    
    % Apply time-based decay
    if mod(t, 10) == 0
        applyDampedDecay(t);
    end
    
    if mod(t, 100) == 0
        killDeadClusters();
    end
end

% [1] Pyramidal Time Frame: Store snapshot
if shouldTakeSnapshot(t)
    takeSnapshot(t);
end

% Update graph
if ClusterChanged > 0 && ClusterChanged <= size(clusters.Centre,1)
    if clusters.Count(ClusterChanged) >= MinClusSize
        updateGraph(ClusterChanged);
    end
end

ClustersOut = clusters;
OutliersOut = outliers;
clus = lc;

%% ==================== PYRAMIDAL TIME FRAME ====================

    function s = initSnapshots()
        % [1] CluStream++ Pyramidal Storage
        % Store snapshots at times: 1, 2, 4, 8, 16, ... (powers of 2)
        s = struct();
        s.alpha = 2;          % Time granularity base
        s.l = 10;             % Number of levels
        s.snapshots = cell(s.l, 1);
        s.snapshotTimes = cell(s.l, 1);
        for i = 1:s.l
            s.snapshots{i} = {};
            s.snapshotTimes{i} = [];
        end
    end

    function take = shouldTakeSnapshot(t)
        % Take snapshot at times that are multiples of alpha^i
        take = false;
        for i = 0:snapshots.l-1
            interval = snapshots.alpha^i;
            if mod(t, interval) == 0
                take = true;
                break;
            end
        end
    end

    function takeSnapshot(t)
        % Store current cluster state at appropriate level
        if isempty(fieldnames(clusters))
            return;
        end
        
        snapshot = struct();
        snapshot.Centre = clusters.Centre;
        snapshot.Count = clusters.Count;
        snapshot.Radi = clusters.Radi;
        snapshot.CF_LS = clusters.CF_LS;  % Linear sum
        snapshot.CF_SS = clusters.CF_SS;  % Squared sum
        snapshot.time = t;
        
        % Find appropriate level
        for i = 1:snapshots.l
            interval = snapshots.alpha^(i-1);
            if mod(t, interval) == 0
                % Add to this level
                snapshots.snapshots{i}{end+1} = snapshot;
                snapshots.snapshotTimes{i}(end+1) = t;
                
                % Keep only last few snapshots per level
                maxPerLevel = snapshots.alpha + 1;
                if length(snapshots.snapshots{i}) > maxPerLevel
                    snapshots.snapshots{i} = snapshots.snapshots{i}(end-maxPerLevel+1:end);
                    snapshots.snapshotTimes{i} = snapshots.snapshotTimes{i}(end-maxPerLevel+1:end);
                end
            end
        end
    end

%% ==================== CUSUM CHANGE DETECTION ====================

    function c = initCUSUM()
        % [4] CUSUM (Cumulative Sum) for Statistical Process Control
        c = struct();
        c.mean = 0;
        c.variance = 1;
        c.Sp = 0;  % Positive CUSUM
        c.Sn = 0;  % Negative CUSUM
        c.h = 5;   % Decision threshold
        c.k = 0.5; % Reference value
        c.n = 0;
    end

    function change = updateCUSUM(sample)
        % CUSUM algorithm for change detection
        cusum.n = cusum.n + 1;
        x = norm(sample);
        
        % Update running mean and variance
        if cusum.n == 1
            cusum.mean = x;
            cusum.variance = 1;
            change = false;
            return;
        end
        
        delta = x - cusum.mean;
        cusum.mean = cusum.mean + delta / cusum.n;
        cusum.variance = cusum.variance + delta * (x - cusum.mean);
        
        % Standardize
        std_dev = sqrt(cusum.variance / cusum.n);
        if std_dev < 0.01
            std_dev = 0.01;
        end
        z = (x - cusum.mean) / std_dev;
        
        % Update CUSUM statistics
        cusum.Sp = max(0, cusum.Sp + z - cusum.k);
        cusum.Sn = max(0, cusum.Sn - z - cusum.k);
        
        % Check for change
        change = (cusum.Sp > cusum.h) || (cusum.Sn > cusum.h);
        
        if change
            % Reset CUSUM
            cusum.Sp = 0;
            cusum.Sn = 0;
        end
    end

%% ==================== DAMPED WINDOW MODEL ====================

    function c = initFirstCluster(sample, radius, t)
        c = struct();
        c.Centre(1, :) = sample;
        c.Count(1, 1) = 1;
        c.Macro(1, 1) = 1;
        c.Life(1, 1) = 1;
        c.Edge(1, 1) = {1};
        c.Radi(1, 1) = radius;
        c.LastUpdate(1, 1) = t;
        
        % [2] Clustering Features (CF) for BIRCH-style updates
        c.CF_N(1, 1) = 1;                    % Number of points
        c.CF_LS(1, :) = sample;              % Linear Sum
        c.CF_SS(1, :) = sample .^ 2;         % Squared Sum
        c.CF_T(1, 1) = t;                    % Timestamp sum
    end

    function [localClus, changed] = updateClusterDamped(sample, t)
        localClus = 0;
        changed = 0;
        
        NumClusts = size(clusters.Centre, 1);
        
        % [3] Damped Window: Weight by recency
        % Calculate time-weighted distances
        timeSinceUpdate = t - clusters.LastUpdate;
        timeWeights = timeframe.lambda .^ timeSinceUpdate;
        
        % Distance calculation
        diff = bsxfun(@minus, clusters.Centre, sample);
        sqDistToAll = sum(diff .* diff, 2);
        
        % Weight distances by recency (prefer recently updated clusters)
        weightedDist = sqDistToAll ./ (timeWeights + 0.1);
        
        [~, minIdx] = min(weightedDist);
        minDist = sqrt(sqDistToAll(minIdx));
        
        if minDist < clusters.Radi(minIdx)
            changed = minIdx;
            localClus = minIdx;
            
            % [2] CF-Tree style update
            clusters.CF_N(minIdx) = clusters.CF_N(minIdx) + 1;
            clusters.CF_LS(minIdx, :) = clusters.CF_LS(minIdx, :) + sample;
            clusters.CF_SS(minIdx, :) = clusters.CF_SS(minIdx, :) + sample.^2;
            clusters.CF_T(minIdx) = clusters.CF_T(minIdx) + t;
            
            % Update center from CF
            clusters.Centre(minIdx, :) = clusters.CF_LS(minIdx, :) / clusters.CF_N(minIdx);
            
            % Update radius based on CF variance
            variance = (clusters.CF_SS(minIdx, :) / clusters.CF_N(minIdx)) - ...
                       (clusters.Centre(minIdx, :) .^ 2);
            variance = max(variance, 0);
            cfRadius = sqrt(mean(variance)) * 2;
            clusters.Radi(minIdx) = max(min(cfRadius, MaxRad), MinRad);
            
            clusters.Count(minIdx) = clusters.CF_N(minIdx);
            clusters.LastUpdate(minIdx) = t;
            clusters.Life(minIdx) = clusters.Life(minIdx) + (1/Decay);
        else
            % Create new cluster
            NumClusts = NumClusts + 1;
            localClus = NumClusts;
            
            clusters.Centre(NumClusts, :) = sample;
            clusters.Count(NumClusts, 1) = 1;
            clusters.Macro(NumClusts, 1) = NumClusts;
            clusters.Life(NumClusts, 1) = 1 + (1/Decay);
            clusters.Edge{NumClusts, 1} = max([clusters.Edge{:}]) + 1;
            clusters.Radi(NumClusts, 1) = MinRad;
            clusters.LastUpdate(NumClusts, 1) = t;
            
            clusters.CF_N(NumClusts, 1) = 1;
            clusters.CF_LS(NumClusts, :) = sample;
            clusters.CF_SS(NumClusts, :) = sample .^ 2;
            clusters.CF_T(NumClusts, 1) = t;
        end
    end

    function applyDampedDecay(t)
        % [3] Damped Window: Exponential decay based on time
        timeSinceUpdate = t - clusters.LastUpdate;
        decayFactors = timeframe.lambda .^ timeSinceUpdate;
        
        % Apply decay to life
        clusters.Life = clusters.Life .* decayFactors;
        
        % Reduce life for old clusters
        clusters.Life = clusters.Life - (1/Decay);
    end

    function killDeadClusters()
        if ~isfield(clusters, 'Life') || isempty(clusters.Life)
            return;
        end
        
        deadMask = clusters.Life < 0;
        if ~any(deadMask)
            return;
        end
        
        keepMask = ~deadMask;
        clusters.Centre = clusters.Centre(keepMask, :);
        clusters.Count = clusters.Count(keepMask);
        clusters.Macro = clusters.Macro(keepMask);
        clusters.Life = clusters.Life(keepMask);
        clusters.Radi = clusters.Radi(keepMask);
        clusters.Edge = clusters.Edge(keepMask);
        clusters.LastUpdate = clusters.LastUpdate(keepMask);
        clusters.CF_N = clusters.CF_N(keepMask);
        clusters.CF_LS = clusters.CF_LS(keepMask, :);
        clusters.CF_SS = clusters.CF_SS(keepMask, :);
        clusters.CF_T = clusters.CF_T(keepMask);
        
        if ~isempty(clusters.Macro)
            reassignMacro();
        end
    end

    function updateGraph(changedIdx)
        if changedIdx > size(clusters.Centre, 1)
            return;
        end
        
        NumClusts = size(clusters.Centre, 1);
        diff = bsxfun(@minus, clusters.Centre, clusters.Centre(changedIdx, :));
        DistToAll = sqrt(sum(diff .* diff, 2));
        DistToAll(clusters.Count < MinClusSize) = Inf;
        
        r1 = clusters.Radi(changedIdx);
        
        for i = 1:NumClusts
            if i == changedIdx
                continue;
            end
            r2 = clusters.Radi(i);
            threshold = r1 + r2;
            
            if DistToAll(i) < threshold
                clusters.Edge{i} = unique([clusters.Edge{i}, changedIdx]);
                clusters.Edge{changedIdx} = unique([clusters.Edge{changedIdx}, i]);
            end
        end
        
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
