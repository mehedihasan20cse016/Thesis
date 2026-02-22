%% Evaluation of ALL BOCEDS Versions
% This script evaluates and compares all three BOCEDS versions:
%   1. Original BOCEDS (KDD_M_)
%   2. Online Optimized (OPT_KDD_M_)  
%   3. Spatial Hash (SPATIAL_KDD_M_)
%
% Metrics:
% [1] Accuracy (Hungarian Mapping)
% [2] Purity (Weighted Precision)
% [3] Precision (Global Weighted)
% [4] Recall (Global Weighted, Penalized by Noise)
% [5] F-Measure (Cluster-wise Weighted Aggregation)
% [6] Jaccard Index
% [7] Fowlkes-Mallows Index
% [8] Rand Index

clear;
clc;

fprintf('=================================================================\n');
fprintf('       BOCEDS ALL VERSIONS - EVALUATION & COMPARISON\n');
fprintf('=================================================================\n\n');

%% --- CONFIGURATION ---
BatchSize = 10000;          
DataFile  = 'KDDCUP.csv';   

% Define all versions to evaluate
versions = {
    'Original',     'KDD_M_';
    'Optimized',    'OPT_KDD_M_';
    'Spatial',      'SPATIAL_KDD_M_';
    'Advanced',     'ADV_KDD_M_';
    'CluStream',    'CLU_KDD_M_'
};

% Check which versions have output files
fprintf('Checking available results...\n');
availableVersions = {};
availablePrefixes = {};

for v = 1:size(versions, 1)
    testFile = sprintf('%s1_10000.csv', versions{v, 2});
    if exist(testFile, 'file')
        fprintf('  [✓] %s (%s)\n', versions{v, 1}, versions{v, 2});
        availableVersions{end+1} = versions{v, 1};
        availablePrefixes{end+1} = versions{v, 2};
    else
        fprintf('  [✗] %s - No files found\n', versions{v, 1});
    end
end

if isempty(availableVersions)
    fprintf('\nNo result files found! Run BOCEDS_Compare first to generate results.\n');
    fprintf('Or run individual main files:\n');
    fprintf('  - BOCEDS_Main.m (generates KDD_M_*.csv)\n');
    fprintf('  - BOCEDS_Optimized_Main.m (generates OPT_KDD_M_*.csv)\n');
    return;
end

fprintf('\nEvaluating %d version(s)...\n\n', length(availableVersions));

% Load Data Info
if exist(DataFile, 'file')
    DataIn = csvread(DataFile);
    TotalSamples = size(DataIn, 1);
else
    warning('KDDCUP.csv not found. Assuming 494,021 samples.');
    TotalSamples = 494021;
end

NumBatches = floor(TotalSamples / BatchSize);

%% --- STORAGE FOR ALL VERSIONS ---
allResults = struct();

for v = 1:length(availableVersions)
    versionName = availableVersions{v};
    FilePrefix = availablePrefixes{v};
    
    fprintf('\n============================================================\n');
    fprintf('  Evaluating: %s (Prefix: %s)\n', versionName, FilePrefix);
    fprintf('============================================================\n');
    fprintf('Batch Range\t\tAcc\tPurity\tPrec\tRecall\tF1\tJaccard\tF-M\tRand\n');
    
    results = zeros(NumBatches, 8);
    batchCount = 0;
    
    for i = 1:NumBatches
        startIdx = (i-1)*BatchSize + 1;
        endIdx = i*BatchSize;
        
        filename = sprintf('%s%d_%d.csv', FilePrefix, startIdx, endIdx);
        
        if exist(filename, 'file')
            try
                data = csvread(filename);
                
                if isempty(data)
                    continue;
                end
                
                if size(data, 2) >= 3
                    ground_truth = data(:, 2);
                    predicted_clusters = data(:, 3);
                else
                    ground_truth = data(:, 1);
                    predicted_clusters = data(:, 2);
                end
                
                [acc, pur, prec, rec, f1, jaccard, fm, rand_idx] = CalculateMetrics(ground_truth, predicted_clusters);
                
                results(i, :) = [acc, pur, prec, rec, f1, jaccard, fm, rand_idx];
                batchCount = batchCount + 1;
                
                fprintf('%d-%d\t\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.2f\t%.2f\t%.2f\n', ...
                    startIdx, endIdx, acc, pur, prec, rec, f1, jaccard*100, fm*100, rand_idx*100);
                
            catch ME
                fprintf('Error %s: %s\n', filename, ME.message);
            end
        end
    end
    
    % Store results
    valid_mask = results(:, 1) > 0;
    if any(valid_mask)
        allResults.(matlab.lang.makeValidName(versionName)).results = results;
        allResults.(matlab.lang.makeValidName(versionName)).avg = mean(results(valid_mask, :), 1);
        allResults.(matlab.lang.makeValidName(versionName)).batchCount = batchCount;
    end
end

%% --- COMPARISON SUMMARY ---
fprintf('\n\n');
fprintf('================================================================================================================================\n');
fprintf('                                           FINAL COMPARISON SUMMARY\n');
fprintf('================================================================================================================================\n\n');

versionFields = fieldnames(allResults);
numVersions = length(versionFields);

if numVersions == 0
    fprintf('No valid results to compare.\n');
    return;
end

% Header
fprintf('%-12s | %8s | %8s | %8s | %8s | %8s | %8s | %8s | %8s\n', ...
    'Version', 'Accuracy', 'Purity', 'Precision', 'Recall', 'F-Measure', 'Jaccard', 'F-M Idx', 'Rand Idx');
fprintf('%-12s-|-%8s-|-%8s-|-%8s-|-%8s-|-%8s-|-%8s-|-%8s-|-%8s\n', ...
    '------------', '--------', '--------', '--------', '--------', '--------', '--------', '--------', '--------');

% Data rows
comparisonTable = zeros(numVersions, 8);
for v = 1:numVersions
    name = versionFields{v};
    avg = allResults.(name).avg;
    comparisonTable(v, :) = avg;
    
    fprintf('%-12s | %7.2f%% | %7.2f%% | %7.2f%% | %7.2f%% | %7.2f%% | %7.2f%% | %7.2f%% | %7.2f%%\n', ...
        name, avg(1), avg(2), avg(3), avg(4), avg(5), avg(6)*100, avg(7)*100, avg(8)*100);
end

%% --- FIND BEST VERSION ---
fprintf('\n');
fprintf('--------------------------------------------------------------------------------------------------------------------------------\n');
fprintf('                                                BEST PERFORMANCE\n');
fprintf('--------------------------------------------------------------------------------------------------------------------------------\n');

metricNames = {'Accuracy', 'Purity', 'Precision', 'Recall', 'F-Measure', 'Jaccard', 'Fowlkes-Mallows', 'Rand Index'};

for m = 1:8
    [bestVal, bestIdx] = max(comparisonTable(:, m));
    bestVersion = versionFields{bestIdx};
    if m <= 5
        fprintf('  Best %-15s: %-12s (%.2f%%)\n', metricNames{m}, bestVersion, bestVal);
    else
        fprintf('  Best %-15s: %-12s (%.2f%%)\n', metricNames{m}, bestVersion, bestVal*100);
    end
end

%% --- PLOTTING ---
if numVersions > 0
    figure('Color', 'white', 'Position', [100, 100, 1200, 800], 'Name', 'BOCEDS Comparison');
    
    % Plot 1: Bar chart comparison
    subplot(2, 2, [1 2]);
    barData = comparisonTable(:, 1:5);  % Accuracy, Purity, Precision, Recall, F1
    b = bar(barData);
    set(gca, 'XTickLabel', versionFields);
    ylabel('Percentage (%)');
    title('BOCEDS Versions: Classification Metrics Comparison');
    legend({'Accuracy', 'Purity', 'Precision', 'Recall', 'F-Measure'}, 'Location', 'best');
    grid on;
    
    % Plot 2: Pairwise metrics
    subplot(2, 2, 3);
    barData2 = comparisonTable(:, 6:8) * 100;  % Jaccard, FM, Rand
    bar(barData2);
    set(gca, 'XTickLabel', versionFields);
    ylabel('Index Value (%)');
    title('Pairwise Validity Indices');
    legend({'Jaccard', 'Fowlkes-Mallows', 'Rand Index'}, 'Location', 'best');
    grid on;
    
    % Plot 3: Radar/Spider chart (if 2+ versions)
    if numVersions >= 2
        subplot(2, 2, 4);
        % Normalize all metrics to 0-100 scale
        normData = comparisonTable;
        normData(:, 6:8) = normData(:, 6:8) * 100;
        
        angles = linspace(0, 2*pi, 9);
        angles = angles(1:8);
        
        colors = lines(numVersions);
        hold on;
        for v = 1:numVersions
            values = [normData(v, :), normData(v, 1)];  % Close the polygon
            polarplot([angles, angles(1)], values, '-o', 'LineWidth', 2, 'Color', colors(v, :));
        end
        title('Performance Radar Chart');
        legend(versionFields, 'Location', 'best');
    end
    
    sgtitle('BOCEDS Version Comparison Results', 'FontSize', 14, 'FontWeight', 'bold');
end

fprintf('\n================================================================================================================================\n');
fprintf('Evaluation complete!\n');
fprintf('================================================================================================================================\n');

%% --- METRICS CALCULATION FUNCTION ---
function [accuracy, purity, precision, recall, f_measure, jaccard, fm, rand_idx] = CalculateMetrics(ground_truth, predicted_clusters)
    
    valid_mask = (predicted_clusters ~= 0);
    gt_valid = ground_truth(valid_mask);
    pred_valid = predicted_clusters(valid_mask);
    
    total_valid_points = length(pred_valid);
    
    if total_valid_points < 2
         accuracy=0; purity=0; precision=0; recall=0; f_measure=0;
         jaccard=0; fm=0; rand_idx=0;
         return;
    end
    
    [unique_gt, ~, gt_mapped] = unique(gt_valid);
    [unique_pred, ~, pred_mapped] = unique(pred_valid);
    
    n_classes = length(unique_gt);
    n_clusters = length(unique_pred);
    
    Contingency = zeros(n_classes, n_clusters);
    for i = 1:length(gt_mapped)
        r = gt_mapped(i);
        c = pred_mapped(i);
        Contingency(r, c) = Contingency(r, c) + 1;
    end
    
    % Purity & Precision
    max_in_cols = max(Contingency, [], 1);
    sum_dominant = sum(max_in_cols);
    purity = (sum_dominant / total_valid_points) * 100;
    precision = purity;
    
    % Accuracy (Hungarian)
    Cost = -Contingency';
    try
        assignments = matchpairs(Cost, 0);
        correct_mapped = 0;
        for k = 1:size(assignments, 1)
            r = assignments(k, 1);
            c = assignments(k, 2);
            correct_mapped = correct_mapped + Contingency(c, r);
        end
        accuracy = (correct_mapped / total_valid_points) * 100;
    catch
        accuracy = purity;  % Fallback
    end
    
    % Recall & F-Measure
    class_counts_total = zeros(n_classes, 1);
    for c = 1:n_classes
        original_label = unique_gt(c);
        class_counts_total(c) = sum(ground_truth == original_label);
    end
    
    weighted_recall_sum = 0;
    weighted_f1_sum = 0;
    col_sums = sum(Contingency, 1);
    
    for k = 1:n_clusters
        n_i = col_sums(k);
        [n_i_d, dominant_class_idx] = max(Contingency(:, k));
        
        prec_i = n_i_d / n_i;
        total_class_count = class_counts_total(dominant_class_idx);
        
        if total_class_count > 0
            rec_i = n_i_d / total_class_count;
        else
            rec_i = 0;
        end
        
        if (prec_i + rec_i) > 0
            f1_i = 2 * (prec_i * rec_i) / (prec_i + rec_i);
        else
            f1_i = 0;
        end
        
        weighted_recall_sum = weighted_recall_sum + (n_i * rec_i);
        weighted_f1_sum = weighted_f1_sum + (n_i * f1_i);
    end
    
    recall = (weighted_recall_sum / total_valid_points) * 100;
    f_measure = (weighted_f1_sum / total_valid_points) * 100;
    
    % Pairwise Metrics
    sum_nij_sq = sum(sum(Contingency .^ 2));
    sum_ai_sq = sum(sum(Contingency, 2) .^ 2);
    sum_bj_sq = sum(sum(Contingency, 1) .^ 2);
    N = total_valid_points;
    
    TP = 0.5 * (sum_nij_sq - N);
    FN = 0.5 * (sum_ai_sq - N) - TP;
    FP = 0.5 * (sum_bj_sq - N) - TP;
    TotalPairs = 0.5 * N * (N - 1);
    TN = TotalPairs - (TP + FN + FP);
    
    if (TP + FP + FN) > 0
        jaccard = TP / (TP + FP + FN);
    else
        jaccard = 0;
    end
    
    if (TP + FP) > 0 && (TP + FN) > 0
        fm = sqrt((TP / (TP + FP)) * (TP / (TP + FN)));
    else
        fm = 0;
    end
    
    if TotalPairs > 0
        rand_idx = (TP + TN) / TotalPairs;
    else
        rand_idx = 0;
    end
end
