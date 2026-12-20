%% RUN_PROJECT.m — Single-Entry Execution & Validation Script
% Project: Adaptive Protection Coordination and Cyber-Resilient Monitoring
%          for a PV-Integrated Distribution Network (IEEE 13-Bus, 4.16 kV)
% Compatibility: MATLAB R2020b - R2026a (Verified for R2024b)
%
% Usage:
%   1. Open MATLAB and set Current Folder to this project root directory.
%   2. Type RUN_PROJECT in the Command Window (or click Run).
%   3. Inspect the generated results tables in /results, high-DPI figures in
%      /results/figures, and open the Simulink model Scopes directly.

clc;
projectRoot = fileparts(mfilename('fullpath'));
cd(projectRoot);
addpath(fullfile(projectRoot, 'matlab'));

if ~exist(fullfile(projectRoot, 'results'), 'dir')
    mkdir(fullfile(projectRoot, 'results'));
end
if ~exist(fullfile(projectRoot, 'results', 'figures'), 'dir')
    mkdir(fullfile(projectRoot, 'results', 'figures'));
end

fprintf('========================================================================\n');
fprintf('  FIVE-LAYER CYBER-RESILIENT SCADA & ADAPTIVE PROTECTION SIMULATION\n');
fprintf('  IEEE 13-Bus Feeder (4.16 kV) | 520.35 kW PV + 1000 kVA DER\n');
fprintf('========================================================================\n\n');

% Step 1: Extract and verify real ETAP Excel reports
fprintf('[Step 1/4] Ingesting and verifying raw ETAP Excel exports...\n');
import_etap_excel_data(projectRoot);

% Step 2: Build 24-scenario & 8-record Simulink timeseries datasets
fprintf('\n[Step 2/4] Preparing ETAP telemetry & 24-scenario matrices...\n');
prepare_scada_data(projectRoot);

% Step 3: Build clean 5-layer Simulink model from scratch
fprintf('\n[Step 3/4] Constructing 5-layer Simulink model from scratch...\n');
build_scada_model(projectRoot);

% Step 4: Run end-to-end Simulink validation (Clean + 5 Cyberattacks)
fprintf('\n[Step 4/4] Executing Simulink validation across all states & attacks...\n');
run_full_validation(projectRoot);

fprintf('\n========================================================================\n');
fprintf('  ALL STEPS COMPLETED SUCCESSFULLY!\n');
fprintf('  - Simulink Model : AdaptiveProtection_SCADA_5Layer.slx (Open & Ready)\n');
fprintf('  - Results Tables : results/IEEE_Table_SCADA_Cyber_Results.csv\n');
fprintf('  - Figures        : results/figures/*.png\n');
fprintf('========================================================================\n');
