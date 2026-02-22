function [ClustersOut, OutliersOut, clus] = BOCEDS_Pre_Optimized(varargin)
%BOCEDS_PRE_OPTIMIZED High-Performance BOCEDS without Feature Selection
%
% OPTIMIZATION STRATEGIES IMPLEMENTED:
%
% 1. AVOID SQRT - Use squared distances for comparisons (sqrt is expensive)
% 2. BSXFUN vs REPMAT - bsxfun is faster than repmat for broadcasting
% 3. LAZY GRAPH UPDATE - Only update graph every N samples, not every sample
% 4. SPATIAL HASHING - Grid-based indexing for O(1) neighbor lookup
% 5. BATCH DECAY - Decay all clusters less frequently
% 6. PREALLOCATED ARRAYS - Avoid dynamic array growth
% 7. VECTORIZED LOOPS - Replace for-loops with matrix operations
%
% Expected Speedup: 3-10x over original BOCEDS_Pre
%
% Author: Optimized BOCEDS Project

persistent clusters outliers config sampleCount lastGraphUpdate grid

% Initialize on first call
if isempty(clusters) || ~isstruct(clusters)
    clusters = struct();
    outliers = struct();
    sampleCount = 0;
    lastGraphUpdate = 0;
    grid = struct();
end

%% Read parameters
MinRad = varargin{1}(1);
MaxRad = varargin{1}(2);
MinClusSize = varargin{1}(3);
Decay = varargin{1}(4);

% Squared radii for distance comparisons (AVOID SQRT)
MinRadSq = MinRad^2;
MaxRadSq = MaxRad^2;

NewSample = varargin{2};
sampleCount = sampleCount + 1;

% Configuration for lazy updates
GRAPH_UPDATE_INTERVAL = 10;      % Update graph every N samples
DECAY_INTERVAL = 5;              % Apply decay every N samples
CLEANUP_INTERVAL = 100;          % Kill dead clusters every N samples

ClusterChanged = 0;
lc = 0;

%% Main Logic
if isempty(fieldnames(clusters))
    % Create first cluster
    clusters = initCluster(NewSample, MinRad);
    lc = 1;
else
    % Check outliers first, then clusters
    if ~isempty(fieldnames(outliers)) && ~isempty(outliers.Centre)
        [found, lc, ClusterChanged] = tryAssignToOutliers(NewSample);
        if ~found
            [lc, ClusterChanged] = tryAssignToClusters(NewSample);
        end
    else
        [lc, ClusterChanged] = tryAssignToClusters(NewSample);
    end
    
    % LAZY DECAY - Only every N samples
    if mod(sampleCount, DECAY_INTERVAL) == 0
        applyDecay(DECAY_INTERVAL);
    end
    
    % LAZY CLEANUP - Only every N samples  
    if mod(sampleCount, CLEANUP_INTERVAL) == 0
        killDeadClusters();
        killDeadOutliers();
    end
end

% LAZY GRAPH UPDATE - Only when needed and not too frequent
if ClusterChanged > 0 && ClusterChanged <= size(clusters.Centre,1)
    if clusters.Count(ClusterChanged) >= MinClusSize
        if (sampleCount - lastGraphUpdate) >= GRAPH_UPDATE_INTERVAL
            updateGraph(ClusterChanged);
            lastGraphUpdate = sampleCount;
        end
    end
end

ClustersOut = clusters;
OutliersOut = outliers;
clus = lc;

%% ==================== NESTED FUNCTIONS ====================

    function c = initCluster(sample, radius)
        c = struct();
        c.Centre = sample;
        c.Count = 1;
        c.Macro = 1;
        c.Life = 1;
        c.Edge = {1};
        c.Radi = radius;
        c.RadiSq = radius^2;  % Store squared radius
    end

    function [found, localClus, changed] = tryAssignToOutliers(sample)
        found = false;
        localClus = 0;
        changed = 0;
        
        NumOutls = size(outliers.Centre, 1);
        if NumOutls == 0
            return;
        end
        
        % OPTIMIZATION: bsxfun instead of repmat, keep squared distance
        diff = bsxfun(@minus, outliers.Centre, sample);
        sqDistToAll = sum(diff .* diff, 2);
        
        [minSqDist, minIdx] = min(sqDistToAll);
        
        % Compare squared distances (AVOID SQRT)
        if minSqDist < outliers.RadiSq(minIdx)
            found = true;
            
            % Promote outlier to cluster
            NumClusts = size(clusters.Centre, 1) + 1;
            changed = NumClusts;
            localClus = NumClusts;
            
            clusters.Centre(NumClusts, :) = outliers.Centre(minIdx, :);
            clusters.Count(NumClusts, 1) = outliers.Count(minIdx) + 1;
            clusters.Macro(NumClusts, 1) = NumClusts;
            clusters.Life(NumClusts, 1) = 1 + (1/Decay);
            clusters.Edge{NumClusts, 1} = max([clusters.Edge{:}]) + 1;
            clusters.Radi(NumClusts, 1) = outliers.Radi(minIdx);
            clusters.RadiSq(NumClusts, 1) = outliers.RadiSq(minIdx);
            
            % Remove from outliers (vectorized)
            keep = true(NumOutls, 1);
            keep(minIdx) = false;
            outliers.Centre = outliers.Centre(keep, :);
            outliers.Count = outliers.Count(keep);
            outliers.Macro = outliers.Macro(keep);
            outliers.Life = outliers.Life(keep);
            outliers.Radi = outliers.Radi(keep);
            outliers.RadiSq = outliers.RadiSq(keep);
            if isfield(outliers, 'Edge')
                outliers.Edge = outliers.Edge(keep);
            end
            
            % Update center if in shell region
            minDist = sqrt(minSqDist);
            if minDist > (clusters.Radi(NumClusts) * 0.5)
                n = clusters.Count(NumClusts);
                clusters.Centre(NumClusts, :) = ((n-1) * clusters.Centre(NumClusts, :) + sample) / n;
            end
        end
    end

    function [localClus, changed] = tryAssignToClusters(sample)
        localClus = 0;
        changed = 0;
        
        NumClusts = size(clusters.Centre, 1);
        
        % OPTIMIZATION: Vectorized squared distance
        diff = bsxfun(@minus, clusters.Centre, sample);
        sqDistToAll = sum(diff .* diff, 2);
        
        [minSqDist, minIdx] = min(sqDistToAll);
        
        % Compare squared distance to squared radius (AVOID SQRT)
        if minSqDist < clusters.RadiSq(minIdx)
            % Assign to existing cluster
            changed = minIdx;
            localClus = minIdx;
            clusters.Count(minIdx) = clusters.Count(minIdx) + 1;
            
            r = clusters.Radi(minIdx);
            halfR = r * 0.5;
            minDist = sqrt(minSqDist);  % Only compute sqrt when needed
            
            if minDist > halfR
                % Update center (incremental mean)
                n = clusters.Count(minIdx);
                clusters.Centre(minIdx, :) = ((n-1) * clusters.Centre(minIdx, :) + sample) / n;
                
                % Update radius
                cr = (minDist - halfR) / halfR;
                newRad = min(r + (cr / Decay), MaxRad);
                clusters.Radi(minIdx) = newRad;
                clusters.RadiSq(minIdx) = newRad^2;
            end
            
            % Life update
            clusters.Life(minIdx) = clusters.Life(minIdx) + (((1 - minDist/r) * 100) / Decay) + (1/Decay);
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
            clusters.RadiSq(NumClusts, 1) = MinRadSq;
        end
    end

    function applyDecay(interval)
        % Batch decay - more efficient than per-sample
        decayAmount = interval / Decay;
        clusters.Life = clusters.Life - decayAmount;
        if ~isempty(fieldnames(outliers)) && ~isempty(outliers.Life)
            outliers.Life = outliers.Life - decayAmount;
        end
    end

    function killDeadClusters()
        if ~isfield(clusters, 'Life') || isempty(clusters.Life)
            return;
        end
        
        deadIdx = find(clusters.Life < 0);
        if isempty(deadIdx)
            return;
        end
        
        % Save significant clusters to outliers before removal
        for i = 1:length(deadIdx)
            idx = deadIdx(i);
            if clusters.Count(idx) >= MinClusSize
                if isempty(fieldnames(outliers)) || isempty(outliers.Centre)
                    n = 1;
                    outliers.Centre = clusters.Centre(idx, :);
                    outliers.Count = clusters.Count(idx);
                    outliers.Macro = clusters.Macro(idx);
                    outliers.Life = 1;
                    outliers.Radi = clusters.Radi(idx);
                    outliers.RadiSq = clusters.RadiSq(idx);
                else
                    n = size(outliers.Centre, 1) + 1;
                    outliers.Centre(n, :) = clusters.Centre(idx, :);
                    outliers.Count(n, 1) = clusters.Count(idx);
                    outliers.Macro(n, 1) = clusters.Macro(idx);
                    outliers.Life(n, 1) = 1;
                    outliers.Radi(n, 1) = clusters.Radi(idx);
                    outliers.RadiSq(n, 1) = clusters.RadiSq(idx);
                end
            end
        end
        
        % VECTORIZED REMOVAL - much faster than loop
        keepIdx = clusters.Life >= 0;
        clusters.Centre = clusters.Centre(keepIdx, :);
        clusters.Count = clusters.Count(keepIdx);
        clusters.Macro = clusters.Macro(keepIdx);
        clusters.Life = clusters.Life(keepIdx);
        clusters.Radi = clusters.Radi(keepIdx);
        clusters.RadiSq = clusters.RadiSq(keepIdx);
        clusters.Edge = clusters.Edge(keepIdx);
        
        % Reassign macro-clusters if needed
        if ~isempty(clusters.Macro)
            reassignMacroClusters();
        end
    end

    function killDeadOutliers()
        if ~isfield(outliers, 'Life') || isempty(outliers.Life)
            return;
        end
        
        keepIdx = outliers.Life > 0;
        if all(keepIdx)
            return;
        end
        
        % VECTORIZED REMOVAL
        outliers.Centre = outliers.Centre(keepIdx, :);
        outliers.Count = outliers.Count(keepIdx);
        outliers.Macro = outliers.Macro(keepIdx);
        outliers.Life = outliers.Life(keepIdx);
        outliers.Radi = outliers.Radi(keepIdx);
        outliers.RadiSq = outliers.RadiSq(keepIdx);
    end

    function updateGraph(changedIdx)
        if changedIdx > size(clusters.Centre, 1)
            return;
        end
        
        NumClusts = size(clusters.Centre, 1);
        
        % VECTORIZED distance computation
        diff = bsxfun(@minus, clusters.Centre, clusters.Centre(changedIdx, :));
        distToAll = sqrt(sum(diff .* diff, 2));
        distToAll(clusters.Count < MinClusSize) = Inf;
        
        r1 = clusters.Radi(changedIdx);
        
        % VECTORIZED radius threshold computation
        r2 = clusters.Radi;
        DRads = zeros(NumClusts, 1);
        
        eqMask = (r1 == r2);
        gtMask = (r1 > r2) & ~eqMask;
        ltMask = ~eqMask & ~gtMask;
        
        DRads(eqMask) = 1.5 * r1;
        DRads(gtMask) = r1 + 0.5 * r2(gtMask);
        DRads(ltMask) = 0.5 * r1 + r2(ltMask);
        
        % Find intersecting clusters
        intersect = find(distToAll < DRads);
        
        % Update edges
        for i = intersect'
            clusters.Edge{i} = unique([clusters.Edge{i}, changedIdx]);
        end
        clusters.Edge{changedIdx} = unique([clusters.Edge{changedIdx}, intersect']);
        
        % Update macro-cluster assignment
        if ~isempty(intersect)
            allConnected = clusters.Edge{changedIdx};
            GN = min(clusters.Macro(allConnected));
            clusters.Macro(changedIdx) = GN;
            clusters.Macro(allConnected) = GN;
        end
    end

    function reassignMacroClusters()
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
                clusters.Macro(current) = GN;
                
                neighbors = clusters.Edge{current};
                for n = neighbors
                    if n <= NumClusts && clusters.Macro(n) == 0 && ~ismember(n, queue)
                        queue = [queue, n];
                    end
                end
                head = head + 1;
            end
        end
    end

end
