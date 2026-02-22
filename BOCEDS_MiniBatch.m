function [ClustersOut, OutliersOut, clusLabels] = BOCEDS_MiniBatch(varargin)
%BOCEDS_MINIBATCH Mini-Batch Processing for BOCEDS
%
% Instead of processing one sample at a time, this processes mini-batches
% of samples together for significant speedup.
%
% BENEFITS:
%   - Vectorized distance computations across batch
%   - Reduced function call overhead
%   - Better memory locality / cache utilization
%   - Amortized maintenance operations
%
% Usage:
%   [Clusters, Outliers, labels] = BOCEDS_MiniBatch(params, batchData)
%   params = [MinRadius, MaxRadius, MinThreshold, Fade]
%   batchData = N x D matrix of samples
%
% Expected Speedup: 5-20x over sample-by-sample processing
%
% Author: Mini-Batch BOCEDS Project

persistent clusters outliers totalSamples

if isempty(clusters) || ~isstruct(clusters)
    clusters = struct();
    outliers = struct();
    totalSamples = 0;
end

%% Parse inputs
MinRad = varargin{1}(1);
MaxRad = varargin{1}(2);
MinClusSize = varargin{1}(3);
Decay = varargin{1}(4);

BatchData = varargin{2};  % N x D matrix
[batchSize, numFeatures] = size(BatchData);

% Pre-compute squared radii
MinRadSq = MinRad^2;
MaxRadSq = MaxRad^2;

% Output labels for this batch
clusLabels = zeros(batchSize, 1);

%% Initialize if first batch
if isempty(fieldnames(clusters))
    clusters.Centre = BatchData(1, :);
    clusters.Count = 1;
    clusters.Macro = 1;
    clusters.Life = 1;
    clusters.Edge = {1};
    clusters.Radi = MinRad;
    clusters.RadiSq = MinRadSq;
    clusters.SumX = BatchData(1, :);  % For incremental mean
    clusLabels(1) = 1;
    startIdx = 2;
else
    startIdx = 1;
end

%% Process batch in chunks for memory efficiency
CHUNK_SIZE = 100;  % Process 100 samples at a time internally

for chunkStart = startIdx:CHUNK_SIZE:batchSize
    chunkEnd = min(chunkStart + CHUNK_SIZE - 1, batchSize);
    chunkData = BatchData(chunkStart:chunkEnd, :);
    chunkSize = size(chunkData, 1);
    
    % VECTORIZED: Compute distances from all chunk samples to all clusters
    NumClusts = size(clusters.Centre, 1);
    
    if NumClusts > 0
        % Distance matrix: chunkSize x NumClusts
        % Using matrix multiplication trick: ||a-b||^2 = ||a||^2 + ||b||^2 - 2*a*b'
        chunkNormSq = sum(chunkData .^ 2, 2);          % chunkSize x 1
        clustNormSq = sum(clusters.Centre .^ 2, 2)';   % 1 x NumClusts
        crossTerm = chunkData * clusters.Centre';      % chunkSize x NumClusts
        
        sqDistMatrix = bsxfun(@plus, chunkNormSq, clustNormSq) - 2 * crossTerm;
        sqDistMatrix = max(sqDistMatrix, 0);  % Numerical stability
        
        % Find nearest cluster for each sample
        [minSqDists, nearestClust] = min(sqDistMatrix, [], 2);
        
        % Compare with cluster radii
        nearestRadiSq = clusters.RadiSq(nearestClust);
        inCluster = minSqDists < nearestRadiSq;
    else
        inCluster = false(chunkSize, 1);
        nearestClust = ones(chunkSize, 1);
        minSqDists = inf(chunkSize, 1);
    end
    
    % Process each sample (but with precomputed distances)
    for i = 1:chunkSize
        globalIdx = chunkStart + i - 1;
        sample = chunkData(i, :);
        totalSamples = totalSamples + 1;
        
        if inCluster(i)
            % Assign to nearest cluster
            cIdx = nearestClust(i);
            clusLabels(globalIdx) = cIdx;
            
            % Update cluster statistics
            clusters.Count(cIdx) = clusters.Count(cIdx) + 1;
            
            % Update center and radius if in shell region
            r = clusters.Radi(cIdx);
            minDist = sqrt(minSqDists(i));
            halfR = r * 0.5;
            
            if minDist > halfR
                % Incremental mean update
                n = clusters.Count(cIdx);
                clusters.Centre(cIdx, :) = ((n-1) * clusters.Centre(cIdx, :) + sample) / n;
                
                % Radius update
                cr = (minDist - halfR) / halfR;
                newRad = min(r + cr/Decay, MaxRad);
                clusters.Radi(cIdx) = newRad;
                clusters.RadiSq(cIdx) = newRad^2;
            end
            
            % Life update
            clusters.Life(cIdx) = clusters.Life(cIdx) + (((1 - minDist/r) * 100) / Decay) + (1/Decay);
        else
            % Create new cluster
            NumClusts = size(clusters.Centre, 1) + 1;
            clusLabels(globalIdx) = NumClusts;
            
            clusters.Centre(NumClusts, :) = sample;
            clusters.Count(NumClusts, 1) = 1;
            clusters.Macro(NumClusts, 1) = NumClusts;
            clusters.Life(NumClusts, 1) = 1 + (1/Decay);
            clusters.Edge{NumClusts, 1} = max([clusters.Edge{:}]) + 1;
            clusters.Radi(NumClusts, 1) = MinRad;
            clusters.RadiSq(NumClusts, 1) = MinRadSq;
        end
    end
end

%% Batch maintenance (once per batch, not per sample)
% Decay all clusters
decayAmount = batchSize / Decay;
clusters.Life = clusters.Life - decayAmount;

% Kill dead clusters
deadMask = clusters.Life < 0;
if any(deadMask)
    % Save significant ones to outliers
    sigMask = deadMask & (clusters.Count >= MinClusSize);
    if any(sigMask)
        sigIdx = find(sigMask);
        if isempty(fieldnames(outliers)) || isempty(outliers.Centre)
            outliers.Centre = clusters.Centre(sigIdx, :);
            outliers.Count = clusters.Count(sigIdx);
            outliers.Macro = clusters.Macro(sigIdx);
            outliers.Life = ones(sum(sigMask), 1);
            outliers.Radi = clusters.Radi(sigIdx);
            outliers.RadiSq = clusters.RadiSq(sigIdx);
        else
            outliers.Centre = [outliers.Centre; clusters.Centre(sigIdx, :)];
            outliers.Count = [outliers.Count; clusters.Count(sigIdx)];
            outliers.Macro = [outliers.Macro; clusters.Macro(sigIdx)];
            outliers.Life = [outliers.Life; ones(sum(sigMask), 1)];
            outliers.Radi = [outliers.Radi; clusters.Radi(sigIdx)];
            outliers.RadiSq = [outliers.RadiSq; clusters.RadiSq(sigIdx)];
        end
    end
    
    % Remove dead clusters
    keepMask = ~deadMask;
    clusters.Centre = clusters.Centre(keepMask, :);
    clusters.Count = clusters.Count(keepMask);
    clusters.Macro = clusters.Macro(keepMask);
    clusters.Life = clusters.Life(keepMask);
    clusters.Radi = clusters.Radi(keepMask);
    clusters.RadiSq = clusters.RadiSq(keepMask);
    clusters.Edge = clusters.Edge(keepMask);
    
    % Reassign macro clusters
    reassignMacro();
end

% Kill dead outliers
if ~isempty(fieldnames(outliers)) && ~isempty(outliers.Life)
    outliers.Life = outliers.Life - decayAmount;
    keepMask = outliers.Life > 0;
    if ~all(keepMask)
        outliers.Centre = outliers.Centre(keepMask, :);
        outliers.Count = outliers.Count(keepMask);
        outliers.Macro = outliers.Macro(keepMask);
        outliers.Life = outliers.Life(keepMask);
        outliers.Radi = outliers.Radi(keepMask);
        outliers.RadiSq = outliers.RadiSq(keepMask);
    end
end

%% Update graph (once per batch)
updateGraphBatch();

ClustersOut = clusters;
OutliersOut = outliers;

%% ==================== HELPER FUNCTIONS ====================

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

    function updateGraphBatch()
        NumClusts = size(clusters.Centre, 1);
        if NumClusts < 2
            return;
        end
        
        % VECTORIZED: Compute all pairwise distances at once
        % Using matrix form: D_ij^2 = ||c_i||^2 + ||c_j||^2 - 2*c_i*c_j'
        normSq = sum(clusters.Centre .^ 2, 2);
        sqDistMatrix = bsxfun(@plus, normSq, normSq') - 2 * (clusters.Centre * clusters.Centre');
        sqDistMatrix = max(sqDistMatrix, 0);
        distMatrix = sqrt(sqDistMatrix);
        
        % Set small clusters to far
        smallMask = clusters.Count < MinClusSize;
        distMatrix(smallMask, :) = Inf;
        distMatrix(:, smallMask) = Inf;
        distMatrix(eye(NumClusts) == 1) = Inf;  % No self-connections
        
        % Compute threshold matrix based on radii
        r = clusters.Radi;
        [R1, R2] = meshgrid(r, r);
        
        DRads = zeros(NumClusts, NumClusts);
        eqMask = (R1 == R2);
        gtMask = (R1 > R2);
        ltMask = (R1 < R2);
        
        DRads(eqMask) = 1.5 * R1(eqMask);
        DRads(gtMask) = R1(gtMask) + 0.5 * R2(gtMask);
        DRads(ltMask) = 0.5 * R1(ltMask) + R2(ltMask);
        
        % Find connected clusters
        connected = distMatrix < DRads;
        
        % Update edges
        for i = 1:NumClusts
            neighbors = find(connected(i, :));
            clusters.Edge{i} = unique([clusters.Edge{i}, neighbors]);
        end
        
        % Reassign macro-clusters based on connectivity
        reassignMacro();
    end

end
