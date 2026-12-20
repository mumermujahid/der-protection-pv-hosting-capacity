function build_scada_model(projectRoot)
% BUILD_SCADA_MODEL Programmatically constructs a clean, well-formatted,
% 5-layer Simulink model (AdaptiveProtection_SCADA_5Layer.slx) with
% interactive Attack-Mode controls, dedicated multi-axis Scopes per layer,
% and live Control Centre numeric Displays.

if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end

addpath(fullfile(projectRoot, 'matlab'));
if ~evalin('base', 'exist(''SCADA_24Scenario_ts'', ''var'')')
    prepare_scada_data(projectRoot);
end

model = 'AdaptiveProtection_SCADA_5Layer';
slxPath = fullfile(projectRoot, [model '.slx']);

if bdIsLoaded(model)
    close_system(model, 0);
end
if exist(slxPath, 'file')
    delete(slxPath);
end

new_system(model);
open_system(model);

% Configure clean discrete solver matching 24 ETAP scenarios (t = 0..23 s)
set_param(model, ...
    'StopTime', '23', ...
    'Solver', 'FixedStepDiscrete', ...
    'FixedStep', '1', ...
    'SaveTime', 'on', ...
    'SignalLogging', 'on', ...
    'SignalLoggingName', 'logsout');

% =========================================================================
% INPUT & INTERACTIVE SCENARIO / THREAT CONTROLS (LEFT COLUMN)
% =========================================================================
add_block('simulink/Sources/From Workspace', [model '/ETAP_24Scenario_Telemetry'], ...
    'VariableName', 'SCADA_24Scenario_ts', ...
    'SampleTime', '1', ...
    'Interpolate', 'off', ...
    'OutputAfterFinalValue', 'Holding final value', ...
    'BackgroundColor', '[0.90 0.95 1.00]', ...
    'Position', [30 150 200 195]);

add_block('simulink/Sources/Constant', [model '/Attack_Mode_Selector'], ...
    'Value', 'Attack_Mode', ...
    'SampleTime', '1', ...
    'BackgroundColor', '[1.00 0.92 0.85]', ...
    'Position', [60 225 170 255]);

add_block('simulink/Sources/Constant', [model '/Defense_Enable_Switch'], ...
    'Value', 'Defense_Enable', ...
    'SampleTime', '1', ...
    'BackgroundColor', '[0.88 0.98 0.90]', ...
    'Position', [60 285 170 315]);

add_block('simulink/Signal Routing/Mux', [model '/Mux_Control_Inputs'], ...
    'Inputs', '3', ...
    'DisplayOption', 'bar', ...
    'Position', [240 160 248 310]);

add_line(model, 'ETAP_24Scenario_Telemetry/1', 'Mux_Control_Inputs/1', 'autorouting', 'on');
add_line(model, 'Attack_Mode_Selector/1',      'Mux_Control_Inputs/2', 'autorouting', 'on');
add_line(model, 'Defense_Enable_Switch/1',     'Mux_Control_Inputs/3', 'autorouting', 'on');

% =========================================================================
% FIVE-LAYER CYBER-PHYSICAL SCADA PIPELINE (HORIZONTAL SIGNAL FLOW)
% =========================================================================
layers = { ...
    'Layer_1_Field_Devices',     'layer1_field_devices',  [310 200 480 270], '[0.88 0.94 1.00]'; ...
    'Layer_2_Communication',     'layer2_communication',  [580 200 750 270], '[0.86 0.97 0.98]'; ...
    'Layer_3_Protocol_Framing',  'layer3_protocol',       [850 200 1020 270], '[0.93 0.91 0.99]'; ...
    'Layer_4_Security_Firewall', 'layer4_security',       [1120 200 1300 270], '[1.00 0.95 0.86]'; ...
    'Layer_5_Control_Centre',    'layer5_control_centre', [1400 200 1590 270], '[0.87 0.97 0.90]'};

prevPort = 'Mux_Control_Inputs/1';
rt = sfroot;

for k = 1:size(layers, 1)
    blkName = layers{k, 1};
    fcnName = layers{k, 2};
    pos     = layers{k, 3};
    bgColor = layers{k, 4};
    blkPath = [model '/' blkName];

    add_block('simulink/User-Defined Functions/MATLAB Function', blkPath, ...
        'BackgroundColor', bgColor, ...
        'Position', pos);

    ch = rt.find('-isa', 'Stateflow.EMChart', 'Path', blkPath);
    ch.Script = sprintf('function y = fcn(u)\ny = %s(u);\nend\n', fcnName);

    add_line(model, prevPort, [blkName '/1'], 'autorouting', 'on');
    prevPort = [blkName '/1'];

    % Workspace logger below each layer
    logName = [blkName '_Log'];
    logPos  = [pos(1)+30, pos(2)-75, pos(1)+140, pos(2)-45];
    add_block('simulink/Sinks/To Workspace', [model '/' logName], ...
        'VariableName', logName, ...
        'SaveFormat', 'Timeseries', ...
        'Position', logPos);
    add_line(model, [blkName '/1'], [logName '/1'], 'autorouting', 'on');
end

% =========================================================================
% DEDICATED MULTI-AXIS SCOPES PER LAYER (CLEAN, READABLE WAVEFORMS)
% =========================================================================

% --- Scope L1: Field Telemetry (4 Stacked Plots: PT1, ILine6, CB1/2, TrueState) ---
add_block('simulink/Signal Routing/Demux', [model '/Demux_L1'], ...
    'Outputs', '[1 1 1 1 7 1 3]', 'Position', [350 340 356 450]);
add_line(model, 'Layer_1_Field_Devices/1', 'Demux_L1/1', 'autorouting', 'on');

add_block('simulink/Signal Routing/Mux', [model '/Mux_L1_CB'], ...
    'Inputs', '2', 'Position', [390 370 395 400]);
add_line(model, 'Demux_L1/3', 'Mux_L1_CB/1', 'autorouting', 'on');
add_line(model, 'Demux_L1/4', 'Mux_L1_CB/2', 'autorouting', 'on');

add_block('simulink/Sinks/Terminator', [model '/Term_L1_A'], 'Position', [390 405 405 420]);
add_block('simulink/Sinks/Terminator', [model '/Term_L1_B'], 'Position', [390 438 405 453]);
add_line(model, 'Demux_L1/5', 'Term_L1_A/1', 'autorouting', 'on');
add_line(model, 'Demux_L1/7', 'Term_L1_B/1', 'autorouting', 'on');

add_block('simulink/Sinks/Scope', [model '/Scope_L1_Field_Telemetry'], ...
    'NumInputPorts', '4', 'Position', [445 340 500 445]);
h1 = add_line(model, 'Demux_L1/1',  'Scope_L1_Field_Telemetry/1', 'autorouting', 'on');
h2 = add_line(model, 'Demux_L1/2',  'Scope_L1_Field_Telemetry/2', 'autorouting', 'on');
h3 = add_line(model, 'Mux_L1_CB/1', 'Scope_L1_Field_Telemetry/3', 'autorouting', 'on');
h4 = add_line(model, 'Demux_L1/6',  'Scope_L1_Field_Telemetry/4', 'autorouting', 'on');
set_param(h1, 'Name', 'PT1_Power_MW');
set_param(h2, 'Name', 'ILine6_Current_A');
set_param(h3, 'Name', 'CB1_CB2_Status');
set_param(h4, 'Name', 'True_Network_State');

% --- Scope L2: Communication Channel (2 Stacked Plots: Latency_ms, Comm_OK) ---
add_block('simulink/Signal Routing/Demux', [model '/Demux_L2'], ...
    'Outputs', '[15 1 1]', 'Position', [620 340 626 420]);
add_line(model, 'Layer_2_Communication/1', 'Demux_L2/1', 'autorouting', 'on');

add_block('simulink/Sinks/Terminator', [model '/Term_L2'], 'Position', [655 345 670 360]);
add_line(model, 'Demux_L2/1', 'Term_L2/1', 'autorouting', 'on');

add_block('simulink/Sinks/Scope', [model '/Scope_L2_Communication'], ...
    'NumInputPorts', '2', 'Position', [705 355 760 425]);
h2a = add_line(model, 'Demux_L2/3', 'Scope_L2_Communication/1', 'autorouting', 'on');
h2b = add_line(model, 'Demux_L2/2', 'Scope_L2_Communication/2', 'autorouting', 'on');
set_param(h2a, 'Name', 'Channel_Latency_ms');
set_param(h2b, 'Name', 'Packet_Delivered_OK');

% --- Scope L3: Protocol Framing (3 Stacked Plots: Timestamp, Seq_ID, Frame_OK) ---
add_block('simulink/Signal Routing/Demux', [model '/Demux_L3'], ...
    'Outputs', '[4 1 1 11 1]', 'Position', [890 340 896 435]);
add_line(model, 'Layer_3_Protocol_Framing/1', 'Demux_L3/1', 'autorouting', 'on');

add_block('simulink/Sinks/Terminator', [model '/Term_L3_A'], 'Position', [925 342 940 357]);
add_block('simulink/Sinks/Terminator', [model '/Term_L3_B'], 'Position', [925 398 940 413]);
add_line(model, 'Demux_L3/1', 'Term_L3_A/1', 'autorouting', 'on');
add_line(model, 'Demux_L3/4', 'Term_L3_B/1', 'autorouting', 'on');

add_block('simulink/Sinks/Scope', [model '/Scope_L3_Protocol_Framing'], ...
    'NumInputPorts', '3', 'Position', [975 350 1030 435]);
h3a = add_line(model, 'Demux_L3/2', 'Scope_L3_Protocol_Framing/1', 'autorouting', 'on');
h3b = add_line(model, 'Demux_L3/3', 'Scope_L3_Protocol_Framing/2', 'autorouting', 'on');
h3c = add_line(model, 'Demux_L3/5', 'Scope_L3_Protocol_Framing/3', 'autorouting', 'on');
set_param(h3a, 'Name', 'Frame_Timestamp_s');
set_param(h3b, 'Name', 'Packet_Sequence_ID');
set_param(h3c, 'Name', 'Protocol_Frame_OK');

% --- Scope L4: Security Firewall (3 Stacked Plots: Rx_PT1, 5 Attack Flags, Firewall_Valid) ---
add_block('simulink/Signal Routing/Demux', [model '/Demux_L4'], ...
    'Outputs', '[1 17 1 1 1 1 1 1 2]', 'Position', [1155 340 1161 470]);
add_line(model, 'Layer_4_Security_Firewall/1', 'Demux_L4/1', 'autorouting', 'on');

add_block('simulink/Sinks/Terminator', [model '/Term_L4_A'], 'Position', [1190 355 1205 370]);
add_block('simulink/Sinks/Terminator', [model '/Term_L4_B'], 'Position', [1190 455 1205 470]);
add_line(model, 'Demux_L4/2', 'Term_L4_A/1', 'autorouting', 'on');
add_line(model, 'Demux_L4/9', 'Term_L4_B/1', 'autorouting', 'on');

add_block('simulink/Signal Routing/Mux', [model '/Mux_L4_Flags'], ...
    'Inputs', '5', 'Position', [1195 375 1201 435]);
for p = 1:5
    add_line(model, sprintf('Demux_L4/%d', p+2), sprintf('Mux_L4_Flags/%d', p), 'autorouting', 'on');
end

add_block('simulink/Sinks/Scope', [model '/Scope_L4_Security_Firewall'], ...
    'NumInputPorts', '3', 'Position', [1245 350 1300 450]);
h4a = add_line(model, 'Demux_L4/1',     'Scope_L4_Security_Firewall/1', 'autorouting', 'on');
h4b = add_line(model, 'Mux_L4_Flags/1', 'Scope_L4_Security_Firewall/2', 'autorouting', 'on');
h4c = add_line(model, 'Demux_L4/8',     'Scope_L4_Security_Firewall/3', 'autorouting', 'on');
set_param(h4a, 'Name', 'Received_PT1_MW');
set_param(h4b, 'Name', 'Attack_Flags_FDI_Rep_DoS_Del_Spf');
set_param(h4c, 'Name', 'Firewall_Valid_Flag');

% --- Scope L5 & Live Operator Displays (4 Stacked Plots + 4 Live Displays) ---
add_block('simulink/Signal Routing/Demux', [model '/Demux_L5'], ...
    'Outputs', '[1 1 1 1 1 1 1 1 1 1]', 'Position', [1440 330 1446 500]);
add_line(model, 'Layer_5_Control_Centre/1', 'Demux_L5/1', 'autorouting', 'on');

add_block('simulink/Sinks/Terminator', [model '/Term_L5_Det'], 'Position', [1475 345 1490 360]);
add_block('simulink/Sinks/Terminator', [model '/Term_L5_Dir'], 'Position', [1475 450 1490 465]);
add_line(model, 'Demux_L5/2', 'Term_L5_Det/1', 'autorouting', 'on');
add_line(model, 'Demux_L5/8', 'Term_L5_Dir/1', 'autorouting', 'on');

add_block('simulink/Signal Routing/Mux', [model '/Mux_L5_State'],  'Inputs', '2', 'Position', [1500 335 1506 365]);
add_block('simulink/Signal Routing/Mux', [model '/Mux_L5_Alarm'],  'Inputs', '2', 'Position', [1500 380 1506 410]);
add_block('simulink/Signal Routing/Mux', [model '/Mux_L5_Pickup'], 'Inputs', '2', 'Position', [1500 420 1506 450]);
add_block('simulink/Signal Routing/Mux', [model '/Mux_L5_Time'],   'Inputs', '2', 'Position', [1500 468 1506 498]);

add_line(model, 'Demux_L5/1',  'Mux_L5_State/1',  'autorouting', 'on');
add_line(model, 'Demux_L5/3',  'Mux_L5_State/2',  'autorouting', 'on');
add_line(model, 'Demux_L5/4',  'Mux_L5_Alarm/1',  'autorouting', 'on');
add_line(model, 'Demux_L5/5',  'Mux_L5_Alarm/2',  'autorouting', 'on');
add_line(model, 'Demux_L5/6',  'Mux_L5_Pickup/1', 'autorouting', 'on');
add_line(model, 'Demux_L5/7',  'Mux_L5_Pickup/2', 'autorouting', 'on');
add_line(model, 'Demux_L5/9',  'Mux_L5_Time/1',   'autorouting', 'on');
add_line(model, 'Demux_L5/10', 'Mux_L5_Time/2',   'autorouting', 'on');

add_block('simulink/Sinks/Scope', [model '/Scope_L5_Control_Centre_Results'], ...
    'NumInputPorts', '4', 'Position', [1555 340 1620 490]);
h5a = add_line(model, 'Mux_L5_State/1',  'Scope_L5_Control_Centre_Results/1', 'autorouting', 'on');
h5b = add_line(model, 'Mux_L5_Alarm/1',  'Scope_L5_Control_Centre_Results/2', 'autorouting', 'on');
h5c = add_line(model, 'Mux_L5_Pickup/1', 'Scope_L5_Control_Centre_Results/3', 'autorouting', 'on');
h5d = add_line(model, 'Mux_L5_Time/1',   'Scope_L5_Control_Centre_Results/4', 'autorouting', 'on');
set_param(h5a, 'Name', 'True_State_vs_Active_SG');
set_param(h5b, 'Name', 'Alarm_and_SG1_Fallback');
set_param(h5c, 'Name', 'R2_and_R3_Pickups_Amps');
set_param(h5d, 'Name', 'Total_Clear_ms_vs_300ms_CTI');

% Live Control Centre Numeric Dashboard Displays (Right Column)
dispSpecs = { ...
    'Disp_Active_SG',        'Demux_L5/3', [1670 150 1770 180]; ...
    'Disp_Operator_Alarm',   'Demux_L5/4', [1670 200 1770 230]; ...
    'Disp_R2_Pickup_Amps',   'Demux_L5/6', [1670 250 1770 280]; ...
    'Disp_R3_Pickup_Amps',   'Demux_L5/7', [1670 300 1770 330]};

for d = 1:size(dispSpecs, 1)
    add_block('simulink/Sinks/Display', [model '/' dispSpecs{d, 1}], ...
        'BackgroundColor', '[0.95 0.98 1.00]', ...
        'Position', dispSpecs{d, 3});
    add_line(model, dispSpecs{d, 2}, [dispSpecs{d, 1} '/1'], 'autorouting', 'on');
end

% Add clean canvas title & control instructions annotation
add_block('built-in/Note', [model '/TitleNote'], ...
    'Position', [30 35 760 95], ...
    'Text', sprintf(['FIVE-LAYER CYBER-RESILIENT SCADA & ADAPTIVE PROTECTION (IEEE 13-BUS, 4.16 kV)\n' ...
                     'Controls: Attack_Mode = 0:NONE | 1:FDI | 2:REPLAY | 3:DOS | 4:DELAY | 5:SPOOF   ||   Defense_Enable = 1:ON | 0:OFF\n' ...
                     'Double-click Scope_L1 through Scope_L5 below each layer to inspect all 24 ETAP scenarios (t = 0..23 s).']));

set_param(model, 'SimulationCommand', 'update');
save_system(model, slxPath);
fprintf('  Built & saved clean 5-layer Simulink model: %s\n', slxPath);
end
