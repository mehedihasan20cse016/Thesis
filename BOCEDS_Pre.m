function [ ClustersOut, OutliersOut, clus] = BOCEDS_Pre( varargin )
persistent clusters % keep all cluster information
if ~isstruct(clusters) % create empty structure if none exists
    clusters=struct();
end
persistent outliers
if ~isstruct(outliers) % create empty structure if none exists
    outliers=struct();
end
%% Read algorithm parameters
MinRad=varargin{1}(1,1);
MaxRad=varargin{1}(1,2);
MinClusSize=varargin{1}(1,3);
Decay=varargin{1}(1,4);
%% Read new data sample
NewSample=varargin{2};
ClusterChanged=0; % set flag that no micro-clusters have changed
lc=0;
%% Main Function
if ~isempty(fieldnames(clusters)) % if micro-clusters exist...
    if ~isempty(fieldnames(outliers))
        CEDAS_Update_Outlier(); % assign data to micro-cluster and adjust micro-cluster info if reqd    CEDAS_Kill_Outliers(); % decay and remove old micro-clusters
        CEDAS_Kill_Clusters(); % decay and remove old micro-clusters
        CEDAS_Kill_Outliers(); % decay and remove old micro-clusters
    else
        CEDAS_Update_Cluster();
        CEDAS_Kill_Clusters(); % decay and remove old micro-clusters
    end
    if ClusterChanged>size(clusters.Centre,1) % if a cluster was changed, but then removed due to decay, then no clusters have changed
      ClusterChanged=0;
    end
else % create first micro-cluster if none exists
    clusters.Centre(1,:)=NewSample;
    clusters.Count(1,:)=1;
    clusters.Macro(1,:)=1;
    clusters.Life(1,:)=1; % Give cluster life to first cluster
    clusters.Edge(1,:)={1}; % create first global cluster (global clusters are -ve numbers)
    clusters.Radi(1,:)=MinRad;    
    lc=1;
end

% if a micro-cluster has changed and has enough data to not be noise then update graph
if (ClusterChanged~=0 && clusters.Count(ClusterChanged)>=MinClusSize)
    CEDAS_Update_Graph();
end

ClustersOut=clusters; % return the clusters
OutliersOut=outliers;
clus=lc;

function CEDAS_Update_Outlier()
    NumOutls=size(outliers.Centre,1);      
    sqDistToAll=sum((repmat(NewSample,NumOutls,1)-outliers.Centre).^2,2); % find square distance to all centres
    [MinDist,MinDistIdx]=min(sqDistToAll); % find minimum sq distance and index of nearest centre
    MinDist=sqrt(MinDist); % find distance

    if MinDist<outliers.Radi(MinDistIdx) % if in cluster add to cluster
        NumClusts=size(clusters.Centre,1)+1; 
        ClusterChanged=NumClusts;
        %Add the cluster from cache
        clusters.Count(NumClusts,:)=outliers.Count(MinDistIdx)+1; % update Count of samples assigned to cluster
        clusters.Centre(NumClusts,:)=outliers.Centre(MinDistIdx,:);
        clusters.Macro(NumClusts,:)=NumClusts;
        clusters.Life(NumClusts,:)=1+(1/Decay); % give new cluster some life
        clusters.Edge{NumClusts,:}=max([clusters.Edge{:}])+1;
        clusters.Radi(NumClusts,:)=outliers.Radi(MinDistIdx); 
        lc=NumClusts;
%             %Delete from Cache
        f=fields(outliers);
        for k=1:numel(f)
            outliers.(f{k})(MinDistIdx,:)=[];          
        end
        %Update the new cluster centre
        if MinDist>(clusters.Radi(NumClusts)*0.5) % if outside cluster core adjust cluster info
            clusters.Centre(NumClusts,:)=((clusters.Count(NumClusts,:)-1)*clusters.Centre(NumClusts,:)+NewSample)./clusters.Count(NumClusts,:); % update cluster centre to mean of samples
        end
        clusters.Life=clusters.Life-(1/Decay); % Decay each cluster   
    else % create new cluster
        CEDAS_Update_Cluster(); 
    end
    outliers.Life=outliers.Life-(1/Decay); % Decay each cluster
end

function CEDAS_Update_Cluster()
    NumClusts=size(clusters.Centre,1);      
    sqDistToAll=sum((repmat(NewSample,NumClusts,1)-clusters.Centre).^2,2); % find square distance to all centres
    [MinDist,MinDistIdx]=min(sqDistToAll); % find minimum sq distance and index of nearest centre
    MinDist=sqrt(MinDist); % find distance

    if MinDist<clusters.Radi(MinDistIdx) % if in cluster add to cluster
        ClusterChanged=MinDistIdx;
        lc=MinDistIdx;
        clusters.Count(MinDistIdx)=clusters.Count(MinDistIdx)+1; % update Count of samples assigned to cluster
        %If the sample is in shell region then increase its radius
        a=clusters.Radi(MinDistIdx);
        cr=((MinDist-(a*0.5))/(a*0.5));
        %eq:r=r+((d-0.5r)/0.5r)

        if MinDist>(a*0.5) % if outside cluster core adjust cluster info
            clusters.Centre(MinDistIdx,:)=((clusters.Count(MinDistIdx,:)-1)*clusters.Centre(MinDistIdx,:)+NewSample)./clusters.Count(MinDistIdx,:); % update cluster centre to mean of samples           
%            radius update
            TEMP=a+(cr/Decay);
            if(TEMP<=MaxRad)
                 clusters.Radi(MinDistIdx)=TEMP;
            else
                clusters.Radi(MinDistIdx)=MaxRad;
            end
        end
      %   Life update
         clusters.Life(MinDistIdx,:)= clusters.Life(MinDistIdx,:)+(((1-(MinDist/a))*100)/Decay)+(1/Decay); % Renew cluster life to full value
    else % create new cluster
        NumClusts=NumClusts+1; % add new cluster
        clusters.Centre(NumClusts,:)=NewSample;
        clusters.Count(NumClusts,:)=1;
        clusters.Macro(NumClusts,:)=NumClusts;
        clusters.Life(NumClusts,:)=1+(1/Decay); % give new cluster some life
        clusters.Edge{NumClusts,:}=max([clusters.Edge{:}])+1;
        clusters.Radi(NumClusts,:)=MinRad; 
        
        lc=NumClusts;
    end
    clusters.Life=clusters.Life-(1/Decay); % Decay each cluster 
end % End CEDAS Update Cluster

function CEDAS_Kill_Clusters()
if isfield(clusters,'Life')
    Dead_tmp=find(clusters.Life<0);
    Dead = sort(Dead_tmp,'descend');
    P=size(Dead,1);
    if P>0
%         display('successsssssssssssssssssssssssssssssssssssssssssssssssssssss');
%         pause(5);
        %Save the microcluster to outlier
        for idx1=1:P  
            if ~isempty(fieldnames(outliers))
                NumOutlers=size(outliers.Centre,1)+1; 
            else
                NumOutlers=1;
            end
            if(clusters.Count(Dead_tmp(idx1,1))>=MinClusSize)
                outliers.Centre(NumOutlers,:)=clusters.Centre(Dead_tmp(idx1,1),:);
                outliers.Count(NumOutlers,:)=clusters.Count(Dead_tmp(idx1,1),:);
                outliers.Macro(NumOutlers,:)=clusters.Macro(Dead_tmp(idx1,1),:);
                outliers.Life(NumOutlers,:)=1;%(outliers.Count(NumOutlers,:)/Decay); % give new outlier some life
                outliers.Edge{NumOutlers,:}=[];
                outliers.Radi(NumOutlers,:)=clusters.Radi(Dead_tmp(idx1,1),:);
            end
        end
        for idx1=1:P  
            if (Dead(idx1)<ClusterChanged)
                ClusterChanged=ClusterChanged-1;
            end
            % delete Dead cluster
            f=fields(clusters);
            for k=1:numel(f)
                clusters.(f{k})(Dead(idx1),:)=[];          
            end
            for idx2=1:size(clusters.Edge,1)
                if any(clusters.Edge{idx2}==Dead(idx1,1))
                    tmp=clusters.Edge{idx2};
                    tmp(tmp==Dead(idx1,1))=[];
                    clusters.Edge(idx2)={tmp};
                end
            end
            
            %% decrement all cluster references higher than Dead
            for idx2=1:size(clusters.Edge,1)
                if any(clusters.Edge{idx2}>Dead(idx1))
                    tmp=clusters.Edge{idx2};
                    tmp(tmp>Dead(idx1))=tmp(tmp>Dead(idx1))-1;
                    clusters.Edge(idx2)={tmp};
                end
            end
        end
        %% Reassign macro-cluster Number   
        clusters.Macro(:)=0;
        GN=0;    
        while any(clusters.Macro==0)
            tmp2=find(clusters.Macro==0,1,'first');
            GN=GN+1;
            QUE=zeros(1000,1);
            st=0; en=0;
            if(size(tmp2,1)>0)            
                en=en+1;
                st=st+1;
                QUE(en)=tmp2; %Push the current node as root
                while st<=en
                    cn=QUE(st);  %pop the front element
                    clusters.Macro(cn)=GN;
                    tmp3=unique([clusters.Edge{cn,:}]);  %Find the connected micro-cluster
                    if(size(tmp3,2)>1)
                        for ss=1:size(tmp3,2)
                            if size(find(QUE==tmp3(ss)),1)<=0
                                en=en+1;
                                QUE(en)=tmp3(ss);   %Push the edges rear element
                            end
                        end
                    end
                    st=st+1;   
                end
            end
        end
    end
end
end % End CEDAS Kill Cluster

function CEDAS_Kill_Outliers()
    if isfield(outliers,'Life')
        Dead_tmp=find(outliers.Life<=0);
        Dead = sort(Dead_tmp,'descend');
        P=size(Dead,1);
        if P>0
            for idx1=1:P  
                % delete Dead outliers
                f=fields(outliers);
                for k=1:numel(f)
                    outliers.(f{k})(Dead(idx1),:)=[];          
                end
            end
        end
    end
end % End CEDAS Kill Outliers

function CEDAS_Update_Graph()
    NumClusts=size(clusters.Count,1);
    DistToAll=sqrt(sum((repmat(clusters.Centre(ClusterChanged,:),NumClusts,1)-clusters.Centre).^2,2)); % find distance to all Centres
    DistToAll(clusters.Count<MinClusSize)=999; % set all small clusters to far away so not joined
    %Calculate the new distance using the radius of two cluster
    r1=clusters.Radi(ClusterChanged);
    DRads=zeros(NumClusts,1);
    Intersect1=zeros(NumClusts,1);
    for i=1:NumClusts
        r2=clusters.Radi(i);
        if(r1==r2)
            DRads(i,1)=(1.5*r1);
        elseif(r1>r2)
            DRads(i,1)=(r1+(0.5*r2));
        else
            DRads(i,1)=((0.5*r1)+r2);
        end
        if(DistToAll(i,1)<DRads(i,1))
            Intersect1(i,1)=i;
            clusters.Edge(i)={unique([clusters.Edge{i},ClusterChanged])};
        else
            Intersect1(i,1)=0;
        end
    end
    Intersect=find(Intersect1);
    
    clusters.Edge(ClusterChanged)={unique([clusters.Edge{ClusterChanged},Intersect'])};
    GN=min(clusters.Macro(clusters.Edge{ClusterChanged}));
       
     clusters.Macro(ClusterChanged)=GN;
     clusters.Macro(clusters.Edge{ClusterChanged})=GN; 
end % End CEDAS Update Graph

end % End Main Function

