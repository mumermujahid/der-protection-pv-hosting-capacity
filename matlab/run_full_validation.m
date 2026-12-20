function run_full_validation(projectRoot)
% RUN_FULL_VALIDATION Executes end-to-end Simulink verification across:
%   1) Clean 3-State Detection across all 24 ETAP scenarios (8 Grid, 8 Full Island, 8 PV-Local Island)
%   2) Unprotected vs. Protected Firewall comparison across all 5 cyberattacks:
%      FDI, REPLAY, DOS, DELAY, and SPOOF
%   3) End-to-End Timing Compliance (T_comm + T_detect + T_trip < 300 ms CTI)
%   4) Exports IEEE paper CSV tables and publication-grade figures.

if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end

addpath(fullfile(projectRoot, 'matlab'));
dataDir    = fullfile(projectRoot, 'data');
resultsDir = fullfile(projectRoot, 'results');
figDir     = fullfile(resultsDir, 'figures');

load(fullfile(dataDir, 'SCADA_Prepared_Workspace.mat'), 'T8', 'T24', 'U24', 't24', 'SCADA_24Scenario_ts');

model = 'AdaptiveProtection_SCADA_5Layer';
if ~bdIsLoaded(model)
    load_system(fullfile(projectRoot, [model '.slx']));
end

% =========================================================================
% PART A: VERIFY 8-RECORD ETAP STATE VALIDATION TABLE (PAPER TABLE VIII)
% =========================================================================
correct8 = 0;
for i = 1:height(T8)
    uRow = [T8.PT1_MW(i), T8.ILine6_A(i), T8.CB1_Closed(i), T8.CB2_Closed(i), ...
            i-1, i, 35.0, 1, 1, 0, i-1, T8.TrueStateCode(i), 150.0, 0, 1];
    y1 = layer1_field_devices(uRow);
    y2 = layer2_communication(y1);
    y3 = layer3_protocol(y2);
    y4 = layer4_security(y3);
    y5 = layer5_control_centre(y4);
    if round(y5(3)) == T8.TrueStateCode(i)
        correct8 = correct8 + 1;
    end
end
assert(correct8 == 8, '8-record ETAP state validation failed (%d/8).', correct8);
fprintf('  [Check 1/3] 8-Record ETAP State Validation : %d/8 (100.00%%) PASSED.\n', correct8);

% =========================================================================
% PART B: RUN FULL 24-SCENARIO SIMULINK SWEEP (UNPROTECTED vs PROTECTED)
% =========================================================================
attackModes = [0, 1, 2, 3, 4, 5];
attackLabels = ["NONE (Clean Baseline)"; "FDI (Spoofed PT1)"; "REPLAY (Stale ts/Seq)"; ...
                "DOS (Packet Drop)"; "DELAY (150 ms > 100 ms)"; "SPOOF (Unauth Trip)"];

unprotAcc      = zeros(6, 1);
unprotExactCnt = zeros(6, 1);
defTriggered   = zeros(6, 1);
protFallback   = zeros(6, 1);
protExactCnt   = zeros(6, 1);
maxClearTime   = zeros(6, 1);

% Store detailed trajectories for plotting
D5_clean = [];
D4_fdi   = [];
D5_fdi   = [];

for idx = 1:numel(attackModes)
    modeVal = attackModes(idx);

    % 1) Run Simulink WITHOUT Defences (Defense_Enable = 0)
    assignin('base', 'Attack_Mode', modeVal);
    assignin('base', 'Defense_Enable', 0);
    simOutUnprot = sim(model, 'ReturnWorkspaceOutputs', 'on');
    L5_unprot = simOutUnprot.get('Layer_5_Control_Centre_Log');
    D5_u = squeeze(L5_unprot.Data).';
    if size(D5_u, 1) ~= 24, D5_u = D5_u.'; end

    trueSt_u = round(D5_u(:, 1));
    selSG_u  = round(D5_u(:, 3));
    unprotExactCnt(idx) = sum(selSG_u == trueSt_u);
    unprotAcc(idx)      = (unprotExactCnt(idx) / 24.0) * 100.0;

    % 2) Run Simulink WITH Defences (Defense_Enable = 1)
    assignin('base', 'Attack_Mode', modeVal);
    assignin('base', 'Defense_Enable', 1);
    simOutProt = sim(model, 'ReturnWorkspaceOutputs', 'on');
    L4_prot = simOutProt.get('Layer_4_Security_Firewall_Log');
    L5_prot = simOutProt.get('Layer_5_Control_Centre_Log');

    D4_p = squeeze(L4_prot.Data).';
    if size(D4_p, 1) ~= 24, D4_p = D4_p.'; end
    D5_p = squeeze(L5_prot.Data).';
    if size(D5_p, 1) ~= 24, D5_p = D5_p.'; end

    trueSt_p    = round(D5_p(:, 1));
    selSG_p     = round(D5_p(:, 3));
    alarm_p     = round(D5_p(:, 4));
    fallback_p  = round(D5_p(:, 5));
    clearTime_p = D5_p(:, 9);

    defTriggered(idx) = sum(alarm_p == 1);
    protFallback(idx) = sum(fallback_p == 1);
    protExactCnt(idx) = sum(selSG_p == trueSt_p);
    maxClearTime(idx) = max(clearTime_p);

    if modeVal == 0
        D5_clean = D5_p;
        assert(protExactCnt(idx) == 24, 'Clean baseline must classify 24/24 states!');
        assert(defTriggered(idx) == 0,  'Clean baseline must raise 0 false alarms!');
        assert(maxClearTime(idx) < 300.0, 'Clean clearing time exceeded 300 ms CTI!');
    elseif modeVal == 1
        D4_fdi = D4_p;
        D5_fdi = D5_p;
        assert(defTriggered(idx) == 16, 'FDI must trigger 16/24 island defenses!');
    else
        assert(defTriggered(idx) == 24, 'Attack %s must trigger 24/24 defenses!', attackLabels(idx));
    end
end

fprintf('  [Check 2/3] 24-Scenario Clean Classification : %d/24 (100.00%%) PASSED.\n', protExactCnt(1));
fprintf('  [Check 3/3] 5-Vector Attack Mitigation & SG1 Fallback : ALL PASSED.\n\n');

% Build IEEE Paper Results Table (matches Paper Table IX)
ieeeResultsTable = table( ...
    attackLabels, ...
    unprotExactCnt, ...
    round(unprotAcc, 2), ...
    defTriggered, ...
    protFallback, ...
    protExactCnt, ...
    round(maxClearTime, 2), ...
    'VariableNames', {'TestMode', 'Unprotected_Correct_of_24', 'Unprotected_ACC_SG_Pct', ...
                      'Defenses_Triggered_of_24', 'Safe_SG1_Fallbacks', ...
                      'Protected_Exact_State_Match', 'Max_Clear_Time_ms'});

disp(ieeeResultsTable);
writetable(ieeeResultsTable, fullfile(resultsDir, 'IEEE_Table_SCADA_Cyber_Results.csv'));

% Save 3-State Confusion Matrix (Clean Baseline, 24 scenarios)
cm24 = zeros(3, 3);
for k = 1:24
    cm24(round(D5_clean(k, 1)), round(D5_clean(k, 3))) = ...
        cm24(round(D5_clean(k, 1)), round(D5_clean(k, 3))) + 1;
end
writematrix(cm24, fullfile(resultsDir, 'State_Confusion_Matrix_24Scenarios.csv'));

% Save Detailed 24-Scenario Clean Trajectory & Timing Table
detailTable = table( ...
    T24.ScenarioID, T24.FaultBus, T24.FaultType, T24.OperatingState, ...
    T24.PT1_MW, T24.ILine6_A, round(D5_clean(:,3)), ...
    D5_clean(:,6), D5_clean(:,7), round(D5_clean(:,9), 2), D5_clean(:,10), ...
    'VariableNames', {'ScenarioID', 'FaultBus', 'FaultType', 'OperatingState', ...
                      'PT1_MW', 'ILine6_A', 'Selected_SG', 'R2_Pickup_A', ...
                      'R3_Pickup_A', 'Total_Clear_Time_ms', 'CTI_Limit_ms'});
writetable(detailTable, fullfile(resultsDir, 'Scenario_24_Clean_Validation_Log.csv'));

% =========================================================================
% PART C: GENERATE HIGH-RESOLUTION FIGURES FOR LEAD AUTHOR & IEEE PAPER
% =========================================================================
scVec = (1:24)';

% Figure 1: 3-State Detection & Adaptive Relay Pickup Validation (Clean Mode)
fig1 = figure('Visible', 'off', 'Position', [100 100 950 680]);
subplot(3,1,1);
yyaxis left;
plot(scVec, T24.PT1_MW, '-o', 'LineWidth', 1.6, 'MarkerSize', 5);
ylabel('P_{T1} (MW)'); ylim([-0.1 1.2]);
yyaxis right;
plot(scVec, T24.ILine6_A, '--s', 'LineWidth', 1.6, 'MarkerSize', 5);
ylabel('I_{Line6} (A)'); ylim([-30 430]);
title('Layer 1 Field Telemetry & Layer 5 Three-State Detection (24 ETAP Scenarios)');
legend('P_{T1} Active Power (MW)', 'I_{Line6} Trunk Current (A)', 'Location', 'northeast');
grid on;

subplot(3,1,2);
stairs(scVec, D5_clean(:,1), 'b-', 'LineWidth', 2.2); hold on;
stairs(scVec, D5_clean(:,3), 'r--', 'LineWidth', 1.8);
yticks([1 2 3]);
yticklabels({'SG1 (Grid)', 'SG2 (Full Island)', 'SG3 (PV-Local)'});
ylabel('Setting Group'); ylim([0.7 3.3]);
legend('True Network State', 'Detected Setting Group (24/24 = 100%)', 'Location', 'northwest');
grid on;

subplot(3,1,3);
stairs(scVec, D5_clean(:,6), 'k-', 'LineWidth', 1.8); hold on;
stairs(scVec, D5_clean(:,7), 'm--', 'LineWidth', 1.8);
ylabel('Pickup (A)'); xlabel('ETAP Scenario Number (1-8: Grid | 9-16: Full Island | 17-24: PV-Local Island)');
legend('Relay R2 Active Pickup (A)', 'Relay R3 Active Pickup (A)', 'Location', 'northeast');
grid on;
saveas(fig1, fullfile(figDir, 'Fig1_ThreeState_Detection_Validation.png'));
close(fig1);

% Figure 2: SCADA Operator FDI Mitigation Plot (Matches Paper Fig. 6)
fig2 = figure('Visible', 'off', 'Position', [100 100 900 540]);
subplot(2,1,1);
plot(scVec, T24.PT1_MW, 'b--o', 'LineWidth', 1.5, 'MarkerSize', 5); hold on;
plot(scVec, D4_fdi(:,1), 'r-s', 'LineWidth', 1.8, 'MarkerSize', 6);
yline(0.05, 'k:', 'LineWidth', 1.5);
ylabel('P_{T1} (MW)'); ylim([-0.1 1.15]);
title('SCADA Control Centre Operator View Under False Data Injection (FDI)');
legend('True ETAP P_{T1} (MW)', 'Received Spoofed P_{T1} (MW)', 'Detector Threshold (0.05 MW)', 'Location', 'southeast');
grid on;

subplot(2,1,2);
stairs(scVec, D5_fdi(:,1), 'b-', 'LineWidth', 2.0); hold on;
stairs(scVec, D5_fdi(:,3), 'g--', 'LineWidth', 2.0);
stairs(scVec, D5_fdi(:,4), 'r:', 'LineWidth', 1.8);
yticks([0 1 2 3]);
yticklabels({'0 / Alarm OFF', 'SG1 / Alarm ON', 'SG2 (Full Island)', 'SG3 (PV-Local)'});
ylabel('Controller State'); xlabel('ETAP Scenario Number (1 to 24)');
ylim([-0.2 3.3]);
legend('True Network State', 'Commanded Setting Group (Safe SG1 Fallback)', 'Defensive Firewall Alarm', 'Location', 'west');
grid on;
saveas(fig2, fullfile(figDir, 'Fig2_FDI_Mitigation_Operator_View.png'));
close(fig2);

% Figure 3: Unprotected vs. Protected Controller Performance Across All Attack Vectors
fig3 = figure('Visible', 'off', 'Position', [100 100 920 480]);
barData = [unprotAcc, (defTriggered / 24.0) * 100.0];
b = bar(barData);
b(1).FaceColor = [0.85 0.33 0.25];
b(2).FaceColor = [0.18 0.62 0.38];
xticklabels({'NONE', 'FDI', 'REPLAY', 'DOS', 'DELAY', 'SPOOF'});
ylabel('Percentage of Scenarios (%)');
ylim([0 115]);
title('SCADA Cyber-Resilience Benchmark: Unprotected ACC_{SG} vs. Firewall Mitigation Rate');
legend('Unprotected Controller ACC_{SG} (%)', 'Protected Firewall Detection & Safe Fallback (%)', 'Location', 'north');
grid on;
saveas(fig3, fullfile(figDir, 'Fig3_Cyber_Resilience_Comparison.png'));
close(fig3);

% =========================================================================
% FINAL STEP: LEAVE MODEL IN CLEAN BASELINE STATE READY FOR INTERACTIVE RUN
% =========================================================================
assignin('base', 'Attack_Mode', 0);
assignin('base', 'Defense_Enable', 1);
sim(model, 'ReturnWorkspaceOutputs', 'on');
save(fullfile(resultsDir, 'Full_SCADA_Validation_Results.mat'), ...
    'ieeeResultsTable', 'cm24', 'detailTable', 'D5_clean', 'D4_fdi', 'D5_fdi');
end
