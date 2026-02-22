%% Modified CEDAS algorithm on KDD Cup'99 data streams.
clear
clear functions

%% Read M-G Data
DataIn=csvread('KDDCUP.csv');
Total_Data=size(DataIn,1);
Features=38;
%% CEDAS parameters
MinRadius=0.07;
MaxRadius=0.12;
Fade=1000;
MinThreshold=8;
Outliers=[];
Clusters=[];
CL=zeros(Total_Data,3);

DataMG=DataIn(1:490000,1:Features);
%DataMG=DataIn(1:Total_Data,1:Features);
Mins=min(DataMG,[],1);
Maxs=max(DataMG,[],1);
F=size(DataMG,2);
for idx=1:size(DataMG,2)
    if(Maxs(idx)~=Mins(idx))
        DataMG(:,idx) = ( (DataMG(:,idx)-Mins(idx) ) ) / (Maxs(idx) - Mins(idx));
    else
        DataMG(:,idx) =0;
    end
end

%% Run data stream
tic
for idx1=1:size(DataMG,1)
    display(idx1);
    Data=DataMG(idx1,:);
    [ Clusters, Outliers, clus]=BOCEDS_Pre([MinRadius,MaxRadius, MinThreshold, Fade],Data);

    CL(idx1,1)=idx1;
    CL(idx1,2)=DataIn(idx1,39); 
    CL(idx1,3)=clus;
    if(mod(idx1,10000)==0)
        CLtmp=CL(idx1-9999:idx1,:);
        N=size(Clusters.Centre,1);  
        I=find(Clusters.Count>MinThreshold);
        M=size(I,1);
        tmp=zeros(M,1);
        for j=1:M
            tmp(j)=Clusters.Macro(I(j));
        end

        for idx2=1:10000  %for Accuracy
            if(CLtmp(idx2,3)<=N)
                CLtmp(idx2,3)= Clusters.Macro(CLtmp(idx2,3),:);
            else
                CLtmp(idx2,3)= 0;
            end
        end
        dlmwrite(strcat('KDD_M_',num2str(idx1-9999),'_',num2str(idx1),'.csv'), CLtmp);
        
    end
end
t2=toc;

% dlmwrite('Cluster_Change_KDD_M1.csv', CL_C);
% dlmwrite('DC_Change_KDD_M1.csv', DC);
