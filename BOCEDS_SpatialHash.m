function [ClustersOut, OutliersOut, clus] = BOCEDS_SpatialHash(varargin)
%BOCEDS_SPATIALHASH BOCEDS with Spatial Hashing for O(1) Cluster Lookup
%
% PROBLEM: Original BOCEDS computes distance to ALL clusters for every sample
%          This is O(n*C) where C = number of clusters
%
% SOLUTION: Spatial hashing divides space into grid cells
%           Only check clusters in nearby cells -> O(1) average case
%
% BEST FOR: Large number of clusters (>100)
%
% Author: Spatial Hash BOCEDS Project

persistent clusters outliers grid config sampleCount

% Initialize
if isempty(clusters) || ~isstruct(clusters)
    clusters = struct();
    outliers = struct();
    sampleCount = 0;
    grid = struct();
    config = struct();
end

%% Parameters
MinRad = varargin{1}(1);
MaxRad = varargin{1}(2);
MinClusSize = varargin{1}(3);
Decay = varargin{1}(4);

NewSample = varargin{2};
numDims = length(NewSample);
sampleCount = sampleCount + 1;

% Grid cell size (should be >= MaxRadius for correctness)
if isempty(config) || ~isfield(config, 'cellSize')
    config.cellSize = MaxRad * 1.5;  % Cell size
    config.numDims = numDims;
end

ClusterChanged = 0;
lc = 0;

%% Main Logic
if isempty(fieldnames(clusters))
    % First cluster
    clusters.Centre = NewSample;
    clusters.Count = 1;
    clusters.Macro = 1;
    clusters.Life = 1;
    clusters.Edge = {1};
    clusters.Radi = MinRad;
    clusters.CellKey = {getCellKey(NewSample)};  % Store cell key
    
    % Add to grid
    grid = addToGrid(grid, 1, NewSample);
    lc = 1;
else
    % Find nearby clusters using spatial hash
    [nearbyIdx, nearbyDist] = findNearbyCluster(NewSample);
    
    if ~isempty(nearbyIdx)
        % Check if within radius
        cIdx = nearbyIdx;
        if nearbyDist < clusters.Radi(cIdx)
            % Assign to cluster
            ClusterChanged = cIdx;
            lc = cIdx;
            clusters.Count(cIdx) = clusters.Count(cIdx) + 1;
            
            r = clusters.Radi(cIdx);
            halfR = r * 0.5;
            
            if nearbyDist > halfR
                % Update center
                oldCentre = clusters.Centre(cIdx, :);
                n = clusters.Count(cIdx);
                newCentre = ((n-1) * oldCentre + NewSample) / n;
                clusters.Centre(cIdx, :) = newCentre;
                
                % Update grid if cell changed
                oldKey = clusters.CellKey{cIdx};
                newKey = getCellKey(newCentre);
                if ~strcmp(oldKey, newKey)
                    grid = removeFromGrid(grid, cIdx, oldKey);
                    grid = addToGrid(grid, cIdx, newCentre);
                    clusters.CellKey{cIdx} = newKey;
                end
                
                % Update radius
                cr = (nearbyDist - halfR) / halfR;
                newRad = min(r + cr/Decay, MaxRad);
                clusters.Radi(cIdx) = newRad;
            end
            
            % Life update
            clusters.Life(cIdx) = clusters.Life(cIdx) + (((1 - nearbyDist/r) * 100) / Decay) + (1/Decay);
        else
            % Create new cluster
            [lc, ClusterChanged] = createNewCluster(NewSample, MinRad);
        end
    else
        % No nearby clusters, create new
        [lc, ClusterChanged] = createNewCluster(NewSample, MinRad);
    end
    
    % Decay and cleanup (less frequent)
    clusters.Life = clusters.Life - (1/Decay);
    
    if mod(sampleCount, 100) == 0
        cleanupDeadClusters();
    end
end

% Update graph
if ClusterChanged > 0 && ClusterChanged <= size(clusters.Centre,1)
    if clusters.Count(ClusterChanged) >= MinClusSize && mod(sampleCount, 10) == 0
        updateGraph(ClusterChanged);
    end
end

ClustersOut = clusters;
OutliersOut = outliers;
clus = lc;

%% ==================== SPATIAL HASH FUNCTIONS ====================

    function key = getCellKey(point)
        % Convert point to grid cell key
        % Prefix with 'c' to ensure valid MATLAB field name
        cellIdx = floor(point / config.cellSize);
        key = ['c' sprintf('%d_', cellIdx)];
        % Replace negative signs with 'n' for valid field name
        key = strrep(key, '-', 'n');
    end

    function g = addToGrid(g, clusterIdx, centre)
        key = getCellKey(centre);
        if isfield(g, key)
            g.(key) = unique([g.(key), clusterIdx]);
        else
            g.(key) = clusterIdx;
        end
    end

    function g = removeFromGrid(g, clusterIdx, key)
        if isfield(g, key)
            g.(key)(g.(key) == clusterIdx) = [];
            if isempty(g.(key))
                g = rmfield(g, key);
            end
        end
    end

    function [nearestIdx, nearestDist] = findNearbyCluster(point)
        nearestIdx = [];
        nearestDist = inf;
        
        % Get neighboring cells (27 cells in 3D, but we check dynamically)
        baseCellIdx = floor(point / config.cellSize);
        
        % Check current cell and neighbors
        offsets = [-1, 0, 1];
        
        % Generate all neighbor combinations for first 3 dimensions
        % (for high-dim, we limit to most important dims)
        checkDims = min(3, numDims);
        
        for d1 = offsets
            for d2 = offsets
                for d3 = offsets
                    offset = zeros(1, numDims);
                    if checkDims >= 1, offset(1) = d1; end
                    if checkDims >= 2, offset(2) = d2; end
                    if checkDims >= 3, offset(3) = d3; end
                    
                    neighborCell = baseCellIdx + offset;
                    key = sprintf('%d_', neighborCell);
                    
                    if isfield(grid, key)
                        candidateIdx = grid.(key);
                        for cIdx = candidateIdx
                            if cIdx <= size(clusters.Centre, 1)
                                d = sqrt(sum((point - clusters.Centre(cIdx,:)).^2));
                                if d < nearestDist
                                    nearestDist = d;
                                    nearestIdx = cIdx;
                                end
                            end
                        end
                    end
                end
            end
        end
        
        % Fallback: if no nearby found, do full search (rare)
        if isempty(nearestIdx) && size(clusters.Centre,1) > 0
            dists = sqrt(sum((clusters.Centre - point).^2, 2));
            [nearestDist, nearestIdx] = min(dists);
        end
    end

    function [newIdx, changed] = createNewCluster(sample, radius)
        NumClusts = size(clusters.Centre, 1) + 1;
        newIdx = NumClusts;
        changed = NumClusts;
        
        clusters.Centre(NumClusts, :) = sample;
        clusters.Count(NumClusts, 1) = 1;
        clusters.Macro(NumClusts, 1) = NumClusts;
        clusters.Life(NumClusts, 1) = 1 + (1/Decay);
        clusters.Edge{NumClusts, 1} = max([clusters.Edge{:}]) + 1;
        clusters.Radi(NumClusts, 1) = radius;
        clusters.CellKey{NumClusts, 1} = getCellKey(sample);
        
        grid = addToGrid(grid, NumClusts, sample);
    end

    function cleanupDeadClusters()
        if ~isfield(clusters, 'Life') || isempty(clusters.Life)
            return;
        end
        
        deadMask = clusters.Life < 0;
        if ~any(deadMask)
            return;
        end
        
        deadIdx = find(deadMask);
        
        % Remove from grid
        for i = deadIdx'
            if i <= length(clusters.CellKey)
                grid = removeFromGrid(grid, i, clusters.CellKey{i});
            end
        end
        
        % Save significant to outliers
        for i = deadIdx'
            if clusters.Count(i) >= MinClusSize
                if isempty(fieldnames(outliers)) || isempty(outliers.Centre)
                    outliers.Centre = clusters.Centre(i, :);
                    outliers.Count = clusters.Count(i);
                    outliers.Macro = clusters.Macro(i);
                    outliers.Life = 1;
                    outliers.Radi = clusters.Radi(i);
                else
                    n = size(outliers.Centre, 1) + 1;
                    outliers.Centre(n, :) = clusters.Centre(i, :);
                    outliers.Count(n, 1) = clusters.Count(i);
                    outliers.Macro(n, 1) = clusters.Macro(i);
                    outliers.Life(n, 1) = 1;
                    outliers.Radi(n, 1) = clusters.Radi(i);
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
        clusters.CellKey = clusters.CellKey(keepMask);
        
        % Rebuild grid (indices changed)
        grid = struct();
        for i = 1:size(clusters.Centre, 1)
            key = getCellKey(clusters.Centre(i, :));
            clusters.CellKey{i} = key;
            grid = addToGrid(grid, i, clusters.Centre(i, :));
        end
        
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
                    for n = neighbors
                        if n <= NumClusts && clusters.Macro(n) == 0 && ~ismember(n, queue)
                            queue = [queue, n];
                        end
                    end
                end
                head = head + 1;
            end
        end
    end

    function updateGraph(changedIdx)
        if changedIdx > size(clusters.Centre, 1)
            return;
        end
        
        NumClusts = size(clusters.Centre, 1);
        centre = clusters.Centre(changedIdx, :);
        r1 = clusters.Radi(changedIdx);
        
        for i = 1:NumClusts
            if i == changedIdx || clusters.Count(i) < MinClusSize
                continue;
            end
            
            dist = sqrt(sum((centre - clusters.Centre(i, :)).^2));
            r2 = clusters.Radi(i);
            
            if r1 == r2
                threshold = 1.5 * r1;
            elseif r1 > r2
                threshold = r1 + 0.5 * r2;
            else
                threshold = 0.5 * r1 + r2;
            end
            
            if dist < threshold
                clusters.Edge{i} = unique([clusters.Edge{i}, changedIdx]);
                clusters.Edge{changedIdx} = unique([clusters.Edge{changedIdx}, i]);
            end
        end
        
        % Update macro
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

end
