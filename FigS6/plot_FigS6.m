% =====================================================================
% plot_FigS6.m  -  Supplementary Fig. 6: distance distribution of cut edges for METIS and Potts partitions (L = 37, six clusters).
% Reads only the data files in this folder and its subfolders.
% Run:  cd to this folder, then  >> plot_FigS6
% =====================================================================
clc; clearvars; close all;

%% ===== FONTS & STYLES =====
fontName='Arial'; fontWeight='bold';
fontSizeTitle=22; fontSizeLegend=24; fontSizeNodeLbl=24; fontSizeAxis=24; fontSizeAnnot=20;
frameLW = 0.8;  % slim, consistent outer box

%% ===== CONFIG =====
instanceSize=37;
partitionTools={'metis','potts'};
cut=5139;
instanceFolder='./lattice/';   % relative path
outDir='./'; if ~exist(outDir,'dir'), mkdir(outDir); end

% Arcs
numParts=6; arcSamples=60; yBaseScale=0.35;
minLineWidth=0.8; maxLineWidth=10.0;

% Fixed hop palette (1..5 for 6 parts)
hopColor=[...
    0.000 0.447 0.741;  % 1-hop
    0.850 0.325 0.098;  % 2-hop
    0.466 0.674 0.188;  % 3-hop
    0.494 0.184 0.556;  % 4-hop
    0.900 0.000 0.300]; % 5-hop
nodeColor=[0.20 0.20 0.20];

%% ===== LOAD & CUT MATRICES =====
if ~exist(instanceFolder,'dir'), error('Instance folder missing: %s',instanceFolder); end
matFile=fullfile(instanceFolder,sprintf('lattice_L%02d.mat',instanceSize));
if ~exist(matFile,'file'), error('Instance file missing: %s',matFile); end
S=load(matFile,'W'); W=sign(abs(S.W));

D=1:(numParts-1); NT=numel(partitionTools);
cutMatrices=cell(1,NT); totalByDistAll=cell(1,NT); toolNamesNice=cell(1,NT);

for ti=1:NT
    tool=lower(partitionTools{ti});
    if strcmp(tool,'potts')
        partFile=sprintf('./partitions/potts_partitions_L%02d_6parts_cut%d.mat',instanceSize,cut);
        toolNamesNice{ti}='Potts';
    else
        partFile=sprintf('./partitions/%s_partitions_L%02d_6parts.mat',tool,instanceSize);
        toolNamesNice{ti}=upper(tool);
    end
    if ~exist(partFile,'file'), error('Partition file missing: %s',partFile); end
    L=load(partFile,'partitions'); partitions=double(L.partitions);

    % C(i,j) = # cut edges between parts i and j
    C=zeros(numParts);
    [ii,jj]=find(triu(W,1));
    for k=1:numel(ii)
        p1=partitions(ii(k)); p2=partitions(jj(k));
        if p1~=p2, C(p1,p2)=C(p1,p2)+1; C(p2,p1)=C(p2,p1)+1; end
    end
    cutMatrices{ti}=C;

    % hop totals
    counts=zeros(size(D));
    for d=D
        mask=abs((1:numParts)'- (1:numParts))==d;
        counts(d)=sum(C(mask));
    end
    totalByDistAll{ti}=counts;
end

% Arc width scaling
allPairWeights=[];
for ti=1:NT
    C=cutMatrices{ti};
    for i=1:numParts-1
        for j=i+1:numParts
            allPairWeights(end+1)=C(i,j); %#ok<SAGROW>
        end
    end
end
wMax=max(1,max(allPairWeights));
wScale=@(w)(minLineWidth+(maxLineWidth-minLineWidth)*(w/wMax));
xNodes=1:numParts;

% Helper for text contrast
isWhiteText=@(rgb)(0.2126*rgb(1)+0.7152*rgb(2)+0.0722*rgb(3) < 0.55);

%% ===== QUAD FIGURE (2×2) =====
fig=figure('Color','w','Renderer','painters','Position',[80 80 1360 900]);
tiledlayout(2,2,'TileSpacing','Compact','Padding','Compact');

%% ---------- TOP ROW: ARCS (legend reversed) ----------
for col=1:2
    ti=col; C=cutMatrices{ti};
    ax=nexttile(col); hold(ax,'on');

    % Nodes
    for p=1:numParts
        plot(ax,xNodes(p),0,'o','MarkerSize',8,'MarkerFaceColor',nodeColor,'MarkerEdgeColor','none');
        text(xNodes(p),-0.08,sprintf('%d',p),'HorizontalAlignment','center',...
             'FontName',fontName,'FontWeight',fontWeight,'FontSize',fontSizeNodeLbl,'Parent',ax);
    end

    % Arcs & hops
    hopTotals=zeros(size(D));
    for i=1:numParts-1
        for j=i+1:numParts
            w=C(i,j); if w==0, continue; end
            d=j-i; hopTotals(d)=hopTotals(d)+w; colr=hopColor(d,:);
            x0=xNodes(i); x1=xNodes(j); xm=0.5*(x0+x1); h=yBaseScale*d;
            t=linspace(0,1,arcSamples);
            bx=(1-t).^2*x0+2*(1-t).*t*xm+t.^2*x1;
            by=(1-t).^2*0 +2*(1-t).*t*h +t.^2*0;
            plot(ax,bx,by,'-','LineWidth',wScale(w),'Color',colr);
        end
    end
    present=find(hopTotals>0);

    % Legend (reversed order: largest hop on top)
    Lh=gobjects(0); Lab=strings(0);
    for d=flip(present(:).')
        colr=hopColor(min(d,size(hopColor,1)),:);
        Lh(end+1)=plot(ax,[0 0],[0 0],'-','LineWidth',6,'Color',colr,'Marker','none'); %#ok<AGROW>
        Lab(end+1)=sprintf('{\\bf\\it d} = {\\bf %d}', d); %#ok<AGROW>
    end
    if ~isempty(Lh)
        lgd=legend(ax,Lh,Lab,'Location','northwest');
        lgd.AutoUpdate='off'; lgd.Box='off'; lgd.ItemTokenSize=[30 12];
        set(lgd,'FontName',fontName,'FontWeight',fontWeight,'FontSize',fontSizeLegend);
        lgd.Interpreter='tex';
    end

    title(ax,toolNamesNice{ti},'FontName',fontName,'FontWeight',fontWeight,'FontSize',fontSizeTitle);
    xlim(ax,[0.5 numParts+0.5]); ylim(ax,[-0.15 1.05]);
    set(ax,'XTick',[],'YTick',[],'Box','on','LineWidth',frameLW,'XColor','k','YColor','k','FontName',fontName);
end

%% ---------- BOTTOM ROW: PYRAMID ----------
for col=1:2
    ti=col; counts=totalByDistAll{ti}(:);
    ax=nexttile(2+col); hold(ax,'on'); axis(ax,[0 1 0 1]);
    set(ax,'Box','on','LineWidth',frameLW,'XTick',[],'YTick',[],'XColor','k','YColor','k');

    yBase=0.18; yStep=0.14; H=0.10;
    baseW=0.72; innerPad=0.08; edgePad=0.014;
    xc=0.5;
    leftBase = xc - baseW/2 + innerPad;
    rightBase= xc + baseW/2 - innerPad;
    apexY = yBase + (numel(D)-1)*yStep + H;

    triColor=[0.78 0.78 0.78];
    plot(ax,[leftBase xc rightBase],[yBase-H/2 apexY yBase-H/2],'-','Color',triColor,'LineWidth',1);

    for d=1:numel(D)
        y1 = yBase + (d-1)*yStep - H/2; y2 = y1 + H;
        x_left  = @(y) leftBase  + (xc-leftBase)  * ((y - (yBase-H/2)) / (apexY - (yBase-H/2)));
        x_right = @(y) rightBase + (xc-rightBase) * ((y - (yBase-H/2)) / (apexY - (yBase-H/2)));
        X=[x_left(y1) x_right(y1) x_right(y2) x_left(y2)];
        Y=[y1 y1 y2 y2];
        fc = hopColor(d,:)*0.8 + 0.2*[1 1 1];
        patch('XData',X,'YData',Y,'FaceColor',fc,'FaceAlpha',0.10,'EdgeColor','none','Parent',ax);
    end

    totalCuts=max(1,sum(counts));
    maxBarW=(rightBase-leftBase) - 2*edgePad;
    minFracW=0.015; minPctDisp=0.02;
    present=find(counts>0);
    for k=1:numel(present)
        d=present(k); Wd=counts(d);
        share=Wd/totalCuts;
        L=min(max(share,minFracW)*maxBarW, maxBarW);
        yc=yBase+(d-1)*yStep;
        xL=max(xc-L/2, leftBase+edgePad);
        xR=min(xc+L/2, rightBase-edgePad);
        L=xR-xL;

        rectangle('Position',[xL, yc-H/2, L, H],'FaceColor',hopColor(d,:), ...
                  'EdgeColor','w','LineWidth',2,'Parent',ax);

        pctDisp=max(100*share, minPctDisp);
        labelStr=sprintf('%.1f%%',pctDisp);

        insideThresh=0.12;
        txtColor=[1 1 1]; if ~isWhiteText(hopColor(d,:)), txtColor=[0 0 0]; end
        if L>=insideThresh
            text(xc,yc,labelStr,'HorizontalAlignment','center','VerticalAlignment','middle', ...
                 'Color',txtColor,'FontName',fontName,'FontWeight',fontWeight,'FontSize',fontSizeAnnot,'Parent',ax);
        else
            plot(ax,[xR xR+0.015],[yc yc],'-','Color',hopColor(d,:),'LineWidth',1.4);
            text(xR+0.04,yc,labelStr,'HorizontalAlignment','left','VerticalAlignment','middle', ...
                 'Color',[0 0 0],'FontName',fontName,'FontWeight',fontWeight,'FontSize',fontSizeAnnot,'Parent',ax);
        end

        text(0.03,yc, sprintf('{\\bf\\it d} = {\\bf %d}', d), ...
            'Interpreter','tex', ...
            'HorizontalAlignment','left','VerticalAlignment','middle', ...
            'FontSize',fontSizeAxis, 'FontName',fontName, 'FontWeight','normal', 'Parent',ax);
    end
end

set(fig, 'PaperUnits','inches', 'PaperSize',[1360 900]/96, 'PaperPosition',[0 0 1360 900]/96);   % page = figure
print(fig, fullfile(outDir, 'FigS6.pdf'), '-dpdf', '-painters');
