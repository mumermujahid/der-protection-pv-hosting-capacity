function export_layer_figures(projectRoot)
% EXPORT_LAYER_FIGURES Regenerate Figs. 8-12 as TRUE VECTOR PDFs.
%
% Replaces the Simulink Scope screenshots (currently 840x594 raster at 150 dpi
% from "Microsoft Print to PDF", which fails every journal's line-art minimum)
% with publication-grade vector plots of the SAME logged signals.
%
% Drop into the project's matlab/ folder and run AFTER RUN_PROJECT:
%     export_layer_figures
%
% Writes results/figures/layer_1.pdf ... layer_5.pdf and fdi_mitigation_plot.pdf

if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end
addpath(fullfile(projectRoot, 'matlab'));
figDir = fullfile(projectRoot, 'results', 'figures');
if ~exist(figDir, 'dir'), mkdir(figDir); end

model = 'AdaptiveProtection_SCADA_5Layer';
if ~bdIsLoaded(model)
    load_system(fullfile(projectRoot, [model '.slx']));
end

    function D = runMode(modeVal, layerName)
        assignin('base', 'Attack_Mode', modeVal);
        assignin('base', 'Defense_Enable', 1);
        so = sim(model, 'ReturnWorkspaceOutputs', 'on');
        L  = so.get(layerName);
        D  = squeeze(L.Data).';
        if size(D, 1) ~= 24, D = D.'; end
    end

    function save_vector(fig, name)
        % ContentType 'vector' is the whole point: no rasterisation anywhere.
        exportgraphics(fig, fullfile(figDir, [name '.pdf']), ...
                       'ContentType', 'vector', 'BackgroundColor', 'white');
        close(fig);
        fprintf('  wrote vector %s.pdf\n', name);
    end

s = (1:24)';
sty = {'LineWidth', 1.6, 'MarkerSize', 4};

%% ---- Fig. 8  Layer 1: field telemetry -----------------------------------
D1 = runMode(0, 'Layer_1_Field_Devices_Log');
f = figure('Visible', 'off', 'Position', [100 100 900 640]);
subplot(4,1,1); plot(s, D1(:,1), '-o', sty{:}); ylabel('P_{T1} (MW)'); grid on;
title('Layer 1 Field Devices - Nominal Operation (24 ETAP Scenarios)');
subplot(4,1,2); plot(s, D1(:,2), '-s', sty{:}); ylabel('I_{Line6} (A)'); grid on;
subplot(4,1,3); stairs(s, D1(:,3), 'LineWidth', 1.6); hold on;
stairs(s, D1(:,4), '--', 'LineWidth', 1.6);
ylabel('Breaker'); ylim([-0.2 1.2]); yticks([0 1]); yticklabels({'Open','Closed'});
legend('CB1', 'CB2', 'Location', 'best'); grid on;
subplot(4,1,4); stairs(s, D1(:,12), 'LineWidth', 1.8);
ylabel('True state'); ylim([0.7 3.3]); yticks(1:3);
yticklabels({'1 Grid','2 Full island','3 PV-local'});
xlabel('ETAP scenario'); grid on;
save_vector(f, 'layer_1');

%% ---- Fig. 9  Layer 2: communication channel ------------------------------
D2 = runMode(0, 'Layer_2_Communication_Log');
f = figure('Visible', 'off', 'Position', [100 100 900 420]);
subplot(2,1,1); plot(s, D2(:,17), '-o', sty{:}); hold on;
yline(100, 'r--', 'LineWidth', 1.4);
ylabel('Latency (ms)'); legend('Channel latency', '\tau_{max} = 100 ms', 'Location', 'best');
title('Layer 2 Communication Channel - Nominal Operation'); grid on;
subplot(2,1,2); stairs(s, D2(:,16), 'LineWidth', 1.8);
ylabel('Delivered'); ylim([-0.2 1.2]); yticks([0 1]); yticklabels({'Lost','OK'});
xlabel('ETAP scenario'); grid on;
save_vector(f, 'layer_2');

%% ---- Fig. 10  Layer 3: protocol framing ----------------------------------
D3 = runMode(0, 'Layer_3_Protocol_Framing_Log');
f = figure('Visible', 'off', 'Position', [100 100 900 540]);
subplot(3,1,1); plot(s, D3(:,5), '-o', sty{:}); ylabel('t_s (s)'); grid on;
title('Layer 3 Protocol Framing - Nominal Operation');
subplot(3,1,2); plot(s, D3(:,6), '-s', sty{:}); ylabel('Sequence ID'); grid on;
subplot(3,1,3); stairs(s, D3(:,18), 'LineWidth', 1.8);
ylabel('Frame OK'); ylim([-0.2 1.2]); yticks([0 1]);
xlabel('ETAP scenario'); grid on;
save_vector(f, 'layer_3');

%% ---- Fig. 11  Layer 4: security firewall ---------------------------------
D4 = runMode(0, 'Layer_4_Security_Firewall_Log');
f = figure('Visible', 'off', 'Position', [100 100 900 540]);
subplot(3,1,1); plot(s, D4(:,1), '-o', sty{:}); ylabel('Received P_{T1} (MW)'); grid on;
title('Layer 4 Security Firewall - Nominal Operation (no attack)');
subplot(3,1,2); plot(s, D4(:,19:23), 'LineWidth', 1.4);
ylabel('Attack flags'); ylim([-0.2 1.2]);
legend('FDI','Replay','DoS','Delay','Spoof','Location','best','Orientation','horizontal');
grid on;
subplot(3,1,3); stairs(s, D4(:,24), 'LineWidth', 1.8);
ylabel('Firewall valid'); ylim([-0.2 1.2]); yticks([0 1]);
xlabel('ETAP scenario'); grid on;
save_vector(f, 'layer_4');

%% ---- Fig. 12  Layer 5: control centre, nominal ---------------------------
D5 = runMode(0, 'Layer_5_Control_Centre_Log');
f = figure('Visible', 'off', 'Position', [100 100 900 680]);
subplot(4,1,1); stairs(s, D5(:,1), 'LineWidth', 2.0); hold on;
stairs(s, D5(:,3), '--', 'LineWidth', 1.6);
ylabel('Setting group'); ylim([0.7 3.3]); yticks(1:3);
legend('True state', 'Active SG', 'Location', 'northwest'); grid on;
title('Layer 5 Control Centre - Nominal Operation');
subplot(4,1,2); stairs(s, D5(:,4), 'LineWidth', 1.6); hold on;
stairs(s, D5(:,5), '--', 'LineWidth', 1.6);
ylabel('Flags'); ylim([-0.2 1.2]);
legend('Alarm', 'Fallback', 'Location', 'best'); grid on;
subplot(4,1,3); stairs(s, D5(:,6), 'LineWidth', 1.8); hold on;
stairs(s, D5(:,7), '--', 'LineWidth', 1.8);
ylabel('Pickup (A)'); legend('R2', 'R3', 'Location', 'best'); grid on;
subplot(4,1,4); plot(s, D5(:,9), '-o', sty{:}); hold on;
yline(300, 'r--', 'LineWidth', 1.4);
ylabel('Clear time (ms)'); xlabel('ETAP scenario');
legend('Total clearing', 'CTI = 300 ms', 'Location', 'best'); grid on;
save_vector(f, 'layer_5');

fprintf('  Layer 5 total clearing range: %.2f - %.2f ms\n', min(D5(:,9)), max(D5(:,9)));

%% ---- Fig. 13  FDI mitigation --------------------------------------------
D4f = runMode(1, 'Layer_4_Security_Firewall_Log');
D5f = runMode(1, 'Layer_5_Control_Centre_Log');
D1c = runMode(0, 'Layer_1_Field_Devices_Log');
f = figure('Visible', 'off', 'Position', [100 100 900 540]);
subplot(2,1,1); plot(s, D1c(:,1), '--o', sty{:}); hold on;
plot(s, D4f(:,1), '-s', sty{:}); yline(0.05, 'k:', 'LineWidth', 1.4);
ylabel('P_{T1} (MW)');
legend('True ETAP P_{T1}', 'Received spoofed P_{T1}', 'Detector threshold (0.05 MW)', ...
       'Location', 'best');
title('Control Center Response Under False Data Injection'); grid on;
subplot(2,1,2); stairs(s, D5f(:,1), 'LineWidth', 2.0); hold on;
stairs(s, D5f(:,3), '--', 'LineWidth', 2.0);
stairs(s, D5f(:,4), ':', 'LineWidth', 1.8);
ylabel('Controller state'); ylim([-0.2 3.3]); yticks(0:3);
xlabel('ETAP scenario');
legend('True state', 'Commanded SG (safe SG_1 fallback)', 'Firewall alarm', 'Location', 'best');
grid on;
save_vector(f, 'fdi_mitigation_plot');

% leave the model in the clean baseline state
assignin('base', 'Attack_Mode', 0);
assignin('base', 'Defense_Enable', 1);
fprintf('\n  Done. Six vector PDFs in %s\n', figDir);
end
