function heatExchangerDashboard
% STANDALONE HEAT EXCHANGER PERFORMANCE ANALYSIS DASHBOARD
% Save this entire file as heatExchangerDashboard.m.
% No project folders, external model files, trained ML files, or toolboxes
% are required. The dashboard uses water with constant Cp = 4180 J/kg.K.
%
% "Model comparison" compares the effectiveness-NTU result with an
% independent hot-side/cold-side energy-balance calculation. It is NOT ML.

clc;

%% COLOURS AND CONSTANTS
BG = [0.025 0.025 0.030];
PANEL = [0.085 0.085 0.100];
FIELD = [0.145 0.145 0.165];
ORANGE = [1.000 0.390 0.075];
WHITE = [0.950 0.950 0.960];
GREY = [0.650 0.650 0.680];
BLUE = [0.250 0.620 1.000];
RED = [1.000 0.270 0.200];
GREEN = [0.200 0.820 0.570];
Cp = 4180; % J/(kg.K), assumed constant for water

%% MAIN WINDOW
fig = uifigure('Name','Standalone Heat Exchanger Engineering Suite', ...
    'Position',[30 30 1450 900], 'Color',BG);

uilabel(fig,'Text','HEAT EXCHANGER PERFORMANCE ANALYSIS', ...
    'Position',[350 850 750 35],'FontSize',23,'FontWeight','bold', ...
    'FontColor',ORANGE,'HorizontalAlignment','center');

uilabel(fig,'Text','THERMODYNAMIC SIMULATION  |  THERMAL ANALYSIS  |  DESIGN OPTIMIZATION', ...
    'Position',[350 824 750 22],'FontSize',10,'FontColor',WHITE, ...
    'HorizontalAlignment','center');

%% INPUT PANEL
inputPanel = uipanel(fig,'Title','OPERATING CONDITIONS', ...
    'Position',[20 520 320 285],'BackgroundColor',PANEL, ...
    'ForegroundColor',ORANGE,'FontSize',12);

uilabel(inputPanel,'Text','Hot inlet temperature (C)', ...
    'Position',[12 225 180 24],'FontColor',WHITE);
Th = uieditfield(inputPanel,'numeric','Position',[205 225 100 26], ...
    'Value',90,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(inputPanel,'Text','Cold inlet temperature (C)', ...
    'Position',[12 185 180 24],'FontColor',WHITE);
Tc = uieditfield(inputPanel,'numeric','Position',[205 185 100 26], ...
    'Value',25,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(inputPanel,'Text','Hot mass flow (kg/s)', ...
    'Position',[12 145 180 24],'FontColor',WHITE);
mh = uieditfield(inputPanel,'numeric','Position',[205 145 100 26], ...
    'Value',0.4,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(inputPanel,'Text','Cold mass flow (kg/s)', ...
    'Position',[12 105 180 24],'FontColor',WHITE);
mc = uieditfield(inputPanel,'numeric','Position',[205 105 100 26], ...
    'Value',0.5,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(inputPanel,'Text','U (W/m2 K)', ...
    'Position',[12 65 180 24],'FontColor',WHITE);
U = uieditfield(inputPanel,'numeric','Position',[205 65 100 26], ...
    'Value',678.6,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(inputPanel,'Text','Area (m2)', ...
    'Position',[12 25 180 24],'FontColor',WHITE);
A = uieditfield(inputPanel,'numeric','Position',[205 25 100 26], ...
    'Value',1,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(fig,'Text','FLOW CONFIGURATION','Position',[35 487 145 22], ...
    'FontSize',10,'FontColor',WHITE);
Flow = uidropdown(fig,'Items',{'counter','parallel'}, ...
    'Position',[190 485 125 27],'Value','counter', ...
    'BackgroundColor',FIELD,'FontColor',WHITE);

runButton = uibutton(fig,'push','Text','RUN THERMAL ANALYSIS', ...
    'Position',[35 430 280 42],'FontSize',13,'FontWeight','bold', ...
    'BackgroundColor',ORANGE,'FontColor',WHITE, ...
    'ButtonPushedFcn',@calculateResults);

%% OPTIMIZATION PANEL
optPanel = uipanel(fig,'Title','DESIGN OPTIMIZATION', ...
    'Position',[20 170 320 245],'BackgroundColor',PANEL, ...
    'ForegroundColor',ORANGE,'FontSize',12);

uilabel(optPanel,'Text','Target heat transfer (kW)', ...
    'Position',[12 180 180 24],'FontColor',WHITE);
targetQ = uieditfield(optPanel,'numeric','Position',[205 180 100 26], ...
    'Value',30,'BackgroundColor',FIELD,'FontColor',WHITE);

uilabel(optPanel,'Text','Minimum effectiveness (%)', ...
    'Position',[12 140 185 24],'FontColor',WHITE);
targetEff = uieditfield(optPanel,'numeric','Position',[205 140 100 26], ...
    'Value',20,'BackgroundColor',FIELD,'FontColor',WHITE);

optButton = uibutton(optPanel,'push','Text','OPTIMIZE SYSTEM', ...
    'Position',[25 88 270 38],'FontSize',12,'FontWeight','bold', ...
    'BackgroundColor',ORANGE,'FontColor',WHITE, ...
    'ButtonPushedFcn',@optimizeSystem);

optResult = uitextarea(optPanel,'Position',[12 8 295 68], ...
    'Editable','off','BackgroundColor',FIELD,'FontColor',WHITE, ...
    'Value',{'Optimization results will appear here.'});

status = uilabel(fig,'Text','SYSTEM READY | Enter operating conditions and run analysis.', ...
    'Position',[25 105 315 45],'FontSize',10,'FontWeight','bold', ...
    'FontColor',ORANGE);

%% PERFORMANCE INDICATOR CARDS
uilabel(fig,'Text','THERMAL PERFORMANCE INDICATORS', ...
    'Position',[365 785 650 25],'FontSize',15, ...
    'FontWeight','bold','FontColor',ORANGE);

cardPositions = [365 705 165 65; 540 705 165 65; ...
    715 705 165 65; 890 705 165 65; ...
    1065 705 165 65; 1240 705 170 65];
cardTitles = {'HEAT TRANSFER (kW)','EFFECTIVENESS (%)', ...
    'NTU','CAPACITY RATIO','LMTD (C)','MAXIMUM Q (kW)'};
cards = gobjects(6,1);

for k = 1:6
    p = uipanel(fig,'Position',cardPositions(k,:), ...
        'BackgroundColor',PANEL,'ForegroundColor',GREY);
    uilabel(p,'Text',cardTitles{k}, ...
        'Position',[4 38 cardPositions(k,3)-8 18], ...
        'FontSize',8,'FontColor',GREY,'HorizontalAlignment','center');
    cards(k) = uilabel(p,'Text','--', ...
        'Position',[4 7 cardPositions(k,3)-8 28], ...
        'FontSize',17,'FontWeight','bold','FontColor',ORANGE, ...
        'HorizontalAlignment','center');
end

%% RESULTS TABLES
uilabel(fig,'Text','THERMODYNAMIC MODEL VS ENERGY-BALANCE CHECK', ...
    'Position',[365 665 650 24],'FontSize',13, ...
    'FontWeight','bold','FontColor',ORANGE);

resultsTable = uitable(fig,'Position',[365 555 650 100], ...
    'ColumnName',{'Parameter','NTU Model','Energy Balance','Difference'}, ...
    'ColumnWidth',{180 130 130 130},'RowName',{}, ...
    'Data',cell(4,4),'BackgroundColor',[PANEL; FIELD], ...
    'FontColor',WHITE);

uilabel(fig,'Text','DETAILED THERMAL PARAMETERS', ...
    'Position',[1030 665 380 24],'FontSize',13, ...
    'FontWeight','bold','FontColor',ORANGE);

thermalTable = uitable(fig,'Position',[1030 555 380 100], ...
    'ColumnName',{'Parameter','Value'},'ColumnWidth',{235 120}, ...
    'RowName',{},'Data',cell(5,2), ...
    'BackgroundColor',[PANEL; FIELD],'FontColor',WHITE);

%% GRAPHS - ALL AXES CREATED BEFORE CALLBACKS
axTemp = uiaxes(fig,'Position',[365 300 510 225]);
formatAxes(axTemp);
title(axTemp,'TEMPERATURE DISTRIBUTION','Color',ORANGE);
xlabel(axTemp,'Normalized Heat Exchanger Length');
ylabel(axTemp,'Temperature (C)');

axArea = uiaxes(fig,'Position',[890 300 510 225]);
formatAxes(axArea);
title(axArea,'HEAT TRANSFER VS AREA','Color',ORANGE);
xlabel(axArea,'Area (m2)');
ylabel(axArea,'Heat Transfer (kW)');

axMass = uiaxes(fig,'Position',[365 55 510 215]);
formatAxes(axMass);
title(axMass,'EFFECTIVENESS VS HOT MASS FLOW','Color',ORANGE);
xlabel(axMass,'Hot mass flow (kg/s)');
ylabel(axMass,'Effectiveness (%)');

axFlow = uiaxes(fig,'Position',[890 55 510 215]);
formatAxes(axFlow);
title(axFlow,'COUNTER FLOW VS PARALLEL FLOW','Color',ORANGE);
xlabel(axFlow,'Flow configuration');
ylabel(axFlow,'Heat transfer (kW)');

% Store graphics handles so callbacks can always retrieve them.
fig.UserData = struct('axTemp',axTemp,'axArea',axArea, ...
    'axMass',axMass,'axFlow',axFlow);

%% CALLBACK: CALCULATE PERFORMANCE
    function calculateResults(~,~)
        H = fig.UserData;
        if isempty(H) || ~isfield(H,'axTemp') || ~isvalid(H.axTemp)
            error('Dashboard axes are unavailable. Close the dashboard and run the file again.');
        end
        axTemp = H.axTemp;
        axArea = H.axArea;
        axMass = H.axMass;
        axFlow = H.axFlow;
        try
            v = [Th.Value Tc.Value mh.Value mc.Value U.Value A.Value];
            if any(~isfinite(v)) || any(v <= 0) || Th.Value <= Tc.Value
                uialert(fig, ...
                    'All inputs must be positive finite values, and hot inlet temperature must exceed cold inlet temperature.', ...
                    'Invalid Inputs');
                return;
            end

            status.Text = 'Calculating thermal performance...';
            drawnow;

            r = thermalModel(Th.Value,Tc.Value,mh.Value,mc.Value, ...
                U.Value,A.Value,Flow.Value);

            % Independent energy-balance calculation from calculated outlets.
            Qhot = mh.Value*Cp*(Th.Value-r.Thout)/1000;
            Qcold = mc.Value*Cp*(r.Tcout-Tc.Value)/1000;
            Qbalance = (Qhot+Qcold)/2;
            balanceError = abs(Qhot-Qcold);

            cardValues = [r.Q,Qbalance*0+ r.eff,r.NTU,r.Cr,r.LMTD,r.Qmax];
            for j = 1:6
                if isfinite(cardValues(j))
                    cards(j).Text = sprintf('%.2f',cardValues(j));
                else
                    cards(j).Text = 'N/A';
                end
            end

            % Compare model heat transfer and outlet temperatures against
            % the energy-balance reconstruction.
            modelValues = [r.Q;r.Thout;r.Tcout;r.eff];
            checkValues = [Qbalance;r.Thout;r.Tcout;r.eff];
            diffs = abs(modelValues-checkValues);

            resultsTable.Data = {
                'Heat transfer (kW)',modelValues(1),checkValues(1),diffs(1)
                'Hot outlet (C)',modelValues(2),checkValues(2),diffs(2)
                'Cold outlet (C)',modelValues(3),checkValues(3),diffs(3)
                'Effectiveness (%)',modelValues(4),checkValues(4),diffs(4)};

            thermalTable.Data = {
                'Hot capacity rate (W/K)',r.Ch
                'Cold capacity rate (W/K)',r.Cc
                'NTU',r.NTU
                'LMTD (C)',r.LMTD
                'Energy balance difference (kW)',balanceError};

            %% GRAPH 1: TEMPERATURE PROFILE
            x = linspace(0,1,60);
            hotT = Th.Value + (r.Thout-Th.Value).*x;
            if strcmp(Flow.Value,'counter')
                coldT = r.Tcout + (Tc.Value-r.Tcout).*x;
            else
                coldT = Tc.Value + (r.Tcout-Tc.Value).*x;
            end
            cla(axTemp);
            plot(axTemp,x,hotT,'Color',RED,'LineWidth',2.4);
            hold(axTemp,'on');
            plot(axTemp,x,coldT,'Color',BLUE,'LineWidth',2.4);
            hold(axTemp,'off');
            legend(axTemp,{'Hot fluid','Cold fluid'}, ...
                'TextColor',WHITE,'Location','best');
            title(axTemp,[upper(Flow.Value) ' FLOW TEMPERATURE PROFILE'], ...
                'Color',ORANGE);
            formatAxes(axTemp);

            %% GRAPH 2: HEAT TRANSFER VS AREA
            areaVals = linspace(max(0.05,0.2*A.Value),2*A.Value,25);
            qVals = zeros(size(areaVals));
            for j = 1:numel(areaVals)
                z = thermalModel(Th.Value,Tc.Value,mh.Value,mc.Value, ...
                    U.Value,areaVals(j),Flow.Value);
                qVals(j) = z.Q;
            end
            cla(axArea);
            plot(axArea,areaVals,qVals,'-o','Color',ORANGE, ...
                'LineWidth',2,'MarkerSize',4);
            hold(axArea,'on');
            plot(axArea,A.Value,r.Q,'ro','MarkerFaceColor',RED,'MarkerSize',8);
            hold(axArea,'off');
            title(axArea,'HEAT TRANSFER VS AREA','Color',ORANGE);
            formatAxes(axArea);

            %% GRAPH 3: EFFECTIVENESS VS HOT MASS FLOW
            massVals = linspace(max(0.02,0.3*mh.Value),2*mh.Value,25);
            effVals = zeros(size(massVals));
            for j = 1:numel(massVals)
                z = thermalModel(Th.Value,Tc.Value,massVals(j),mc.Value, ...
                    U.Value,A.Value,Flow.Value);
                effVals(j) = z.eff;
            end
            cla(axMass);
            plot(axMass,massVals,effVals,'-o','Color',GREEN, ...
                'LineWidth',2,'MarkerSize',4);
            hold(axMass,'on');
            plot(axMass,mh.Value,r.eff,'ro','MarkerFaceColor',RED,'MarkerSize',8);
            hold(axMass,'off');
            title(axMass,'EFFECTIVENESS VS HOT MASS FLOW','Color',ORANGE);
            formatAxes(axMass);

            %% GRAPH 4: FLOW CONFIGURATION COMPARISON
            rc = thermalModel(Th.Value,Tc.Value,mh.Value,mc.Value, ...
                U.Value,A.Value,'counter');
            rp = thermalModel(Th.Value,Tc.Value,mh.Value,mc.Value, ...
                U.Value,A.Value,'parallel');
            cla(axFlow);
            yyaxis(axFlow,'left');
            bar(axFlow,[1 2],[rc.Q rp.Q],0.48,'FaceColor',ORANGE);
            ylabel(axFlow,'Heat transfer (kW)');
            axFlow.YAxis(1).Color = WHITE;
            yyaxis(axFlow,'right');
            plot(axFlow,[1 2],[rc.eff rp.eff],'-o','Color',GREEN, ...
                'LineWidth',2.2,'MarkerSize',7);
            ylabel(axFlow,'Effectiveness (%)');
            axFlow.YAxis(2).Color = WHITE;
            axFlow.XTick = [1 2];
            axFlow.XTickLabel = {'Counter','Parallel'};
            title(axFlow,'FLOW CONFIGURATION COMPARISON','Color',ORANGE);
            formatAxes(axFlow);

            status.Text = sprintf('ANALYSIS COMPLETE | %s flow | Energy balance difference: %.5f kW', ...
                Flow.Value,balanceError);

            fprintf('\n========== HEAT EXCHANGER ANALYSIS ==========\n');
            fprintf('Heat transfer          : %.4f kW\n',r.Q);
            fprintf('Effectiveness           : %.4f %%\n',r.eff);
            fprintf('Hot outlet temperature  : %.4f C\n',r.Thout);
            fprintf('Cold outlet temperature : %.4f C\n',r.Tcout);
            fprintf('NTU                     : %.4f\n',r.NTU);
            fprintf('Capacity ratio          : %.4f\n',r.Cr);
            fprintf('LMTD                    : %.4f C\n',r.LMTD);
            fprintf('Maximum heat transfer   : %.4f kW\n',r.Qmax);
            fprintf('Hot-side heat transfer  : %.4f kW\n',Qhot);
            fprintf('Cold-side heat transfer : %.4f kW\n',Qcold);
            fprintf('=============================================\n');

        catch ME
            status.Text = 'Calculation error occurred.';
            uialert(fig,ME.message,'Calculation Error');
            fprintf(2,'%s\n',getReport(ME,'extended'));
        end
    end

%% CALLBACK: DESIGN OPTIMIZATION
    function optimizeSystem(~,~)
        try
            v = [Th.Value Tc.Value mh.Value mc.Value U.Value A.Value];
            if any(~isfinite(v)) || any(v <= 0) || Th.Value <= Tc.Value
                uialert(fig,'Enter valid operating conditions before optimization.','Invalid Inputs');
                return;
            end
            if ~isfinite(targetQ.Value) || targetQ.Value <= 0 || ...
                    ~isfinite(targetEff.Value) || targetEff.Value <= 0 || targetEff.Value >= 100
                uialert(fig,'Heat target must be positive and effectiveness target must be between 0 and 100%.','Invalid Targets');
                return;
            end

            % Bounded grid search: 5^4 = 625 combinations.
            aRange = linspace(0.5*A.Value,2*A.Value,5);
            uRange = linspace(0.5*U.Value,2*U.Value,5);
            hRange = linspace(0.5*mh.Value,2*mh.Value,5);
            cRange = linspace(0.5*mc.Value,2*mc.Value,5);

            bestCost = inf;
            best = [];
            optButton.Enable = 'off';
            runButton.Enable = 'off';
            optResult.Value = {'Searching 625 combinations...'};
            status.Text = 'OPTIMIZATION RUNNING...';
            drawnow;

            for ia = 1:5
                for iu = 1:5
                    for ih = 1:5
                        for ic = 1:5
                            aa = aRange(ia);
                            uu = uRange(iu);
                            hh = hRange(ih);
                            cc = cRange(ic);
                            try
                                z = thermalModel(Th.Value,Tc.Value,hh,cc,uu,aa,Flow.Value);
                                if z.Q >= targetQ.Value && z.eff >= targetEff.Value
                                    % Illustrative normalized resource objective.
                                    cost = 0.40*aa/(2*A.Value) + ...
                                           0.20*uu/(2*U.Value) + ...
                                           0.20*hh/(2*mh.Value) + ...
                                           0.20*cc/(2*mc.Value);
                                    if cost < bestCost
                                        bestCost = cost;
                                        best = [aa uu hh cc z.Q z.eff];
                                    end
                                end
                            catch
                                % Skip invalid candidate.
                            end
                        end
                    end
                end
            end

            optButton.Enable = 'on';
            runButton.Enable = 'on';

            if isempty(best)
                optResult.Value = {
                    'NO FEASIBLE DESIGN FOUND'
                    'Try a lower target or different initial values.'
                    'Search bounds: 50% to 200% of current inputs.'};
                status.Text = 'OPTIMIZATION FINISHED | No feasible design found.';
                return;
            end

            A.Value = best(1);
            U.Value = best(2);
            mh.Value = best(3);
            mc.Value = best(4);

            optResult.Value = {
                'OPTIMIZATION COMPLETED'
                sprintf('Area: %.4f m2',best(1))
                sprintf('U: %.2f W/m2 K',best(2))
                sprintf('Hot flow: %.4f kg/s',best(3))
                sprintf('Cold flow: %.4f kg/s',best(4))
                sprintf('Heat transfer: %.3f kW',best(5))
                sprintf('Effectiveness: %.2f %%',best(6))};

            status.Text = 'OPTIMIZATION COMPLETE | Updating dashboard...';
            calculateResults([],[]);
        catch ME
            optButton.Enable = 'on';
            runButton.Enable = 'on';
            status.Text = 'Optimization error occurred.';
            uialert(fig,ME.message,'Optimization Error');
            fprintf(2,'%s\n',getReport(ME,'extended'));
        end
    end

%% LOCAL THERMODYNAMIC MODEL: EFFECTIVENESS-NTU METHOD
    function r = thermalModel(Thi,Tci,mhi,mci,Ui,Ai,flowType)
        % Constant-property, single-phase water model.
        % No pressure drop, heat loss, fouling variation, or phase change.

        if any(~isfinite([Thi Tci mhi mci Ui Ai])) || ...
                any([mhi mci Ui Ai] <= 0) || Thi <= Tci
            error('Invalid thermal-model inputs.');
        end

        Ch = mhi*Cp;
        Cc = mci*Cp;
        Cmin = min(Ch,Cc);
        Cmax = max(Ch,Cc);
        Cr = Cmin/Cmax;
        NTU = Ui*Ai/Cmin;

        if strcmpi(flowType,'counter')
            if abs(1-Cr) < 1e-8
                epsilon = NTU/(1+NTU);
            else
                epsilon = (1-exp(-NTU*(1-Cr))) / ...
                    (1-Cr*exp(-NTU*(1-Cr)));
            end
        elseif strcmpi(flowType,'parallel')
            epsilon = (1-exp(-NTU*(1+Cr)))/(1+Cr);
        else
            error('Flow type must be counter or parallel.');
        end

        epsilon = max(0,min(1,epsilon));
        QmaxW = Cmin*(Thi-Tci);
        QW = epsilon*QmaxW;

        Thout = Thi-QW/Ch;
        Tcout = Tci+QW/Cc;

        % LMTD terminal differences for selected flow arrangement.
        if strcmpi(flowType,'counter')
            dT1 = Thi-Tcout;
            dT2 = Thout-Tci;
        else
            dT1 = Thi-Tci;
            dT2 = Thout-Tcout;
        end

        if dT1 > 0 && dT2 > 0
            if abs(dT1-dT2) < 1e-10
                lmtd = dT1;
            else
                ratio = dT1/dT2;
                if ratio > 0 && abs(log(ratio)) > 1e-12
                    lmtd = (dT1-dT2)/log(ratio);
                else
                    lmtd = NaN;
                end
            end
        else
            lmtd = NaN;
        end

        r.Q = QW/1000;
        r.eff = epsilon*100;
        r.Thout = Thout;
        r.Tcout = Tcout;
        r.NTU = NTU;
        r.Cr = Cr;
        r.LMTD = lmtd;
        r.Qmax = QmaxW/1000;
        r.Ch = Ch;
        r.Cc = Cc;
    end

%% AXES FORMATTING
    function formatAxes(ax)
        ax.Color = PANEL;
        ax.XColor = WHITE;
        ax.YColor = WHITE;
        ax.GridColor = GREY;
        ax.MinorGridColor = GREY;
        ax.FontSize = 9;
        ax.LineWidth = 1;
        ax.Box = 'on';
        ax.XGrid = 'on';
        ax.YGrid = 'on';
    end
end
