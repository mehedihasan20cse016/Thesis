%% Evaluation of EWR-BOCEDS Algorithm
% This script evaluates the clustering quality of the EWR-BOCEDS algorithm.
% It reads batch CSV files and calculates external validity indices.
%
% Logic based on: 
% 1. Alkawsi et al. (2023) - EWR-BOCEDS
% 2. Islam et al. (2019) - BOCEDS (Equations 23, 26, 27)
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

% --- CONFIGURATION ---
BatchSize = 10000;          % Standard KDDCUP batch size (from paper)
DataFile  = 'KDDCUP.csv';   % Ground Truth Source
FilePrefix = 'ADV_KDD_M_';      % Prefix of output files from EWR_BOCEDS_Main

% Load Data Info
if exist(DataFile, 'file')
    DataIn = csvread(DataFile);
    TotalSamples = size(DataIn, 1);
else
    warning('KDDCUP.csv not found. Assuming 500,000 samples for demo.');
    TotalSamples = 494021; % Standard KDDCUP'99 size
end

NumBatches = floor(TotalSamples / BatchSize);

% Results Storage: [Acc, Pur, Prec, Rec, F1, Jac, FM, Rand]
results = zeros(NumBatches, 8); 

fprintf('--------------------------------------------------------------------------------------------------------------------------------------------\n');
fprintf('EWR-BOCEDS Evaluation Report\n');
fprintf('--------------------------------------------------------------------------------------------------------------------------------------------\n');
fprintf('Batch Range\t\tAcc\t\tPurity\t\tPrec\t\tRecall\t\tF1\t\tJaccard\t\tF-M\t\tRand\n');

%% --- BATCH EVALUATION LOOP ---
for i = 1:NumBatches
    startIdx = (i-1)*BatchSize + 1;
    endIdx = i*BatchSize;
    
    % Construct filename (e.g., KDD_M_1_10000.csv)
    filename = sprintf('%s%d_%d.csv', FilePrefix, startIdx, endIdx);
    
    if exist(filename, 'file')
        try
            data = csvread(filename);
            
            if isempty(data)
                fprintf('%d-%d\t\t[NO DATA]\n', startIdx, endIdx);
                continue;
            end
            
            % Expected Format: [Index, GroundTruth, PredictedLabel]
            % Adjust column indices if your Main script outputs differently
            if size(data, 2) >= 3
                ground_truth = data(:, 2);
                predicted_clusters = data(:, 3);
            else
                % Fallback if only 2 columns provided
                ground_truth = data(:, 1);
                predicted_clusters = data(:, 2);
            end
            
            % --- CALCULATE METRICS ---
            [acc, pur, prec, rec, f1, jaccard, fm, rand_idx] = CalculateMetrics(ground_truth, predicted_clusters);
            
            results(i, :) = [acc, pur, prec, rec, f1, jaccard, fm, rand_idx];
            
            fprintf('%d-%d\t\t%.2f\t\t%.2f\t\t%.2f\t\t%.2f\t\t%.2f\t\t%.2f\t\t%.2f\t\t%.2f\n', ...
                startIdx, endIdx, acc, pur, prec, rec, f1, jaccard*100, fm*100, rand_idx*100);
            
        catch ME
            fprintf('Error %s: %s\n', filename, ME.message);
        end
    else
        fprintf('%d-%d\t\t[FILE NOT FOUND] (%s)\n', startIdx, endIdx, filename);
    end
end

%% --- FINAL STATISTICS ---
valid_mask = results(:, 1) > 0;
if any(valid_mask)
    avg_results = mean(results(valid_mask, :), 1);
    
    fprintf('--------------------------------------------------------------------------------------------------------------------------------------------\n');
    fprintf('                                  FINAL EWR-BOCEDS PERFORMANCE SUMMARY                                \n');
    fprintf('--------------------------------------------------------------------------------------------------------------------------------------------\n');
    fprintf('  1. Average Accuracy:               %.2f%%\n', avg_results(1));
    fprintf('  2. Average Purity:                 %.2f%%\n', avg_results(2));
    fprintf('  3. Average Precision:              %.2f%%\n', avg_results(3));
    fprintf('  4. Average Recall:                 %.2f%%\n', avg_results(4));
    fprintf('  5. Average F-Measure:              %.2f%%\n', avg_results(5));
    fprintf('----------------------------------------------------------------\n');
    fprintf('  6. Average Jaccard Index:          %.2f%%\n', avg_results(6)*100);
    fprintf('  7. Average Fowlkes-Mallows Index:  %.2f%%\n', avg_results(7)*100);
    fprintf('  8. Average Rand Index:             %.2f%%\n', avg_results(8)*100);
    fprintf('--------------------------------------------------------------------------------------------------------------------------------------------\n');
    
    % --- PLOTTING ---
    figure('Color', 'white', 'Position', [100, 100, 1000, 800]);
    
    % Plot 1: Standard Metrics
    subplot(2, 1, 1);
    plot(1:NumBatches, results(:, 1), '-bo', 'LineWidth', 1.5, 'DisplayName', 'Accuracy'); hold on;
    plot(1:NumBatches, results(:, 2), '--c*', 'LineWidth', 1, 'DisplayName', 'Purity');
    plot(1:NumBatches, results(:, 4), '-rs', 'LineWidth', 1.5, 'DisplayName', 'Recall');
    plot(1:NumBatches, results(:, 5), '-g^', 'LineWidth', 1.5, 'DisplayName', 'F-Measure');
    title('EWR-BOCEDS: Class-Based Metrics (Accuracy, Purity, F1)');
    xlabel('Batch Number'); ylabel('Percentage (%)');
    legend('Location', 'best'); grid on; axis tight;
    
    % Plot 2: Pairwise Metrics
    subplot(2, 1, 2);
    plot(1:NumBatches, results(:, 6)*100, '-m.', 'LineWidth', 1.5, 'DisplayName', 'Jaccard'); hold on;
    plot(1:NumBatches, results(:, 7)*100, '-k', 'LineWidth', 2, 'DisplayName', 'Fowlkes-Mallows');
    plot(1:NumBatches, results(:, 8)*100, '--bd', 'LineWidth', 1, 'DisplayName', 'Rand Index');
    title('EWR-BOCEDS: Pairwise Validity Indices');
    xlabel('Batch Number'); ylabel('Index Value (x100)');
    legend('Location', 'best'); grid on; axis tight;
    
else
    fprintf('No valid data processed. Check file paths or EWR_BOCEDS_Main output.\n');
end

%% --- CORE METRICS LOGIC (Based on Eq 26 & 27) ---
function [accuracy, purity, precision, recall, f_measure, jaccard, fm, rand_idx] = CalculateMetrics(ground_truth, predicted_clusters)
    
    % 1. Pre-processing: Filter Noise (Cluster 0)
    valid_mask = (predicted_clusters ~= 0);
    gt_valid = ground_truth(valid_mask);
    pred_valid = predicted_clusters(valid_mask);
    
    total_valid_points = length(pred_valid);
    
    % Safety Check
    if total_valid_points < 2
         accuracy=0; purity=0; precision=0; recall=0; f_measure=0;
         jaccard=0; fm=0; rand_idx=0;
         return;
    end
    
    % Map to consecutive integers for contingency table construction
    [unique_gt, ~, gt_mapped] = unique(gt_valid);
    [unique_pred, ~, pred_mapped] = unique(pred_valid);
    
    n_classes = length(unique_gt);
    n_clusters = length(unique_pred);
    
    % 2. Contingency Table Construction
    Contingency = zeros(n_classes, n_clusters);
    for i = 1:length(gt_mapped)
        r = gt_mapped(i);
        c = pred_mapped(i);
        Contingency(r, c) = Contingency(r, c) + 1;
    end
    
    % --- CLASS-BASED METRICS ---
    
    % A. Purity & Precision (Global Weighted)
    % Purity = Sum(Max Class in Cluster) / Total Points
    max_in_cols = max(Contingency, [], 1);
    sum_dominant = sum(max_in_cols);
    purity = (sum_dominant / total_valid_points) * 100;
    precision = purity; % Mathematically identical in weighted clustering scheme
    
    % B. Accuracy (Hungarian / Linear Assignment Problem)
    % Find best 1-to-1 mapping between Clusters and Ground Truth Classes
    Cost = -Contingency'; % Negate for maximization
    assignments = matchpairs(Cost, 0);
    correct_mapped = 0;
    for k = 1:size(assignments, 1)
        r = assignments(k, 1); % Cluster Index
        c = assignments(k, 2); % Class Index
        correct_mapped = correct_mapped + Contingency(c, r);
    end
    accuracy = (correct_mapped / total_valid_points) * 100;
    
    % C. Recall & F-Measure (Cluster-Weighted Aggregation - Eq 26/27)
    
    % Pre-calculate TRUE totals for each class (from original ground truth)
    % This ensures Recall is penalized if points are dropped as noise
    class_counts_total = zeros(n_classes, 1);
    for c = 1:n_classes
        original_label = unique_gt(c);
        class_counts_total(c) = sum(ground_truth == original_label);
    end
    
    weighted_recall_sum = 0;
    weighted_f1_sum = 0;
    
    % Loop through CLUSTERS (j)
    col_sums = sum(Contingency, 1); % Cluster Sizes (|Cj|)
    
    for k = 1:n_clusters
        n_i = col_sums(k); % Size of Cluster k
        [n_i_d, dominant_class_idx] = max(Contingency(:, k));
        
        % Precision of Cluster k (Locally)
        prec_i = n_i_d / n_i;
        
        % Recall of Cluster k (Locally)
        % Defined as: Dominant Count / Total True Instances of that Class
        total_class_count = class_counts_total(dominant_class_idx);
        
        if total_class_count > 0
            rec_i = n_i_d / total_class_count;
        else
            rec_i = 0;
        end
        
        % F-Measure of Cluster k (Locally)
        if (prec_i + rec_i) > 0
            f1_i = 2 * (prec_i * rec_i) / (prec_i + rec_i);
        else
            f1_i = 0;
        end
        
        % Aggregate Weighted by Cluster Size (Eq 26, 27)
        weighted_recall_sum = weighted_recall_sum + (n_i * rec_i);
        weighted_f1_sum = weighted_f1_sum + (n_i * f1_i);
    end
    
    recall = (weighted_recall_sum / total_valid_points) * 100;
    f_measure = (weighted_f1_sum / total_valid_points) * 100;
    
    % --- PAIRWISE METRICS (Optimized O(N) Calculation) ---
    % Calculation using sums of squares from Contingency Table
    
    sum_nij_sq = sum(sum(Contingency .^ 2));
    sum_ai_sq = sum(sum(Contingency, 2) .^ 2); % Row sums squared
    sum_bj_sq = sum(sum(Contingency, 1) .^ 2); % Col sums squared
    N = total_valid_points;
    
    TP = 0.5 * (sum_nij_sq - N);
    FN = 0.5 * (sum_ai_sq - N) - TP;
    FP = 0.5 * (sum_bj_sq - N) - TP;
    TotalPairs = 0.5 * N * (N - 1);
    TN = TotalPairs - (TP + FN + FP);
    
    % 1. Jaccard
    if (TP + FP + FN) > 0
        jaccard = TP / (TP + FP + FN);
    else
        jaccard = 0;
    end
    
    % 2. Fowlkes-Mallows
    if (TP + FP) > 0 && (TP + FN) > 0
        fm = sqrt((TP / (TP + FP)) * (TP / (TP + FN)));
    else
        fm = 0;
    end
    
    % 3. Rand Index
    if TotalPairs > 0
        rand_idx = (TP + TN) / TotalPairs;
    else
        rand_idx = 0;
    end
end