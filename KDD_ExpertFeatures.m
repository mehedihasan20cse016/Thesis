%% KDD Cup'99 Expert Feature Selection for BOCEDS
% Uses domain knowledge: known important features from literature
%
% Based on research papers analyzing KDD Cup'99:
% - Features ranked by importance for intrusion detection
% - Removes known noisy/redundant features
%
% This is the FASTEST approach - no computation needed!

function [selectedFeatures, featureNames] = KDD_ExpertFeatures(level)
%KDD_EXPERTFEATURES Returns pre-selected features for KDD Cup'99
%
% Input:
%   level - 'minimal' (10 features), 'compact' (20), 'full' (38)
%
% KDD Cup'99 Feature List (0-indexed in CSV, 1-indexed here):
%  1. duration            14. root_shell           27. srv_rerror_rate
%  2. protocol_type       15. su_attempted         28. same_srv_rate
%  3. service             16. num_root             29. diff_srv_rate
%  4. flag                17. num_file_creations   30. srv_diff_host_rate
%  5. src_bytes           18. num_shells           31. dst_host_count
%  6. dst_bytes           19. num_access_files     32. dst_host_srv_count
%  7. land                20. num_outbound_cmds    33. dst_host_same_srv_rate
%  8. wrong_fragment      21. is_host_login        34. dst_host_diff_srv_rate
%  9. urgent              22. is_guest_login       35. dst_host_same_src_port_rate
% 10. hot                 23. count                36. dst_host_srv_diff_host_rate
% 11. num_failed_logins   24. srv_count            37. dst_host_serror_rate
% 12. logged_in           25. serror_rate          38. dst_host_srv_serror_rate
% 13. num_compromised     26. srv_serror_rate

if nargin < 1
    level = 'compact';
end

switch lower(level)
    case 'minimal'
        % Top 10 most important features (from literature)
        selectedFeatures = [5, 6, 23, 24, 31, 32, 33, 3, 4, 12];
        % src_bytes, dst_bytes, count, srv_count, dst_host_count, 
        % dst_host_srv_count, dst_host_same_srv_rate, service, flag, logged_in
        
    case 'compact'
        % Top 20 features - good balance of speed/accuracy
        selectedFeatures = [1, 3, 4, 5, 6, 10, 12, 13, 23, 24, ...
                           25, 26, 28, 29, 31, 32, 33, 34, 37, 38];
        
    case 'balanced'
        % 25 features
        selectedFeatures = [1, 2, 3, 4, 5, 6, 10, 12, 13, 16, ...
                           23, 24, 25, 26, 27, 28, 29, 30, 31, 32, ...
                           33, 34, 35, 37, 38];
                           
    case 'full'
        % All 38 features
        selectedFeatures = 1:38;
        
    otherwise
        error('Unknown level: %s. Use minimal, compact, balanced, or full', level);
end

% Feature names for reference
allNames = {'duration', 'protocol_type', 'service', 'flag', 'src_bytes', ...
    'dst_bytes', 'land', 'wrong_fragment', 'urgent', 'hot', ...
    'num_failed_logins', 'logged_in', 'num_compromised', 'root_shell', ...
    'su_attempted', 'num_root', 'num_file_creations', 'num_shells', ...
    'num_access_files', 'num_outbound_cmds', 'is_host_login', 'is_guest_login', ...
    'count', 'srv_count', 'serror_rate', 'srv_serror_rate', 'rerror_rate', ...
    'same_srv_rate', 'diff_srv_rate', 'srv_diff_host_rate', 'dst_host_count', ...
    'dst_host_srv_count', 'dst_host_same_srv_rate', 'dst_host_diff_srv_rate', ...
    'dst_host_same_src_port_rate', 'dst_host_srv_diff_host_rate', ...
    'dst_host_serror_rate', 'dst_host_srv_serror_rate'};

featureNames = allNames(selectedFeatures);

fprintf('KDD Expert Features (%s): %d features selected\n', level, length(selectedFeatures));
end
