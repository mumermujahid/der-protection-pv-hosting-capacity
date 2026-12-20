function prepare_scada_data(projectRoot)
% PREPARE_SCADA_DATA Loads verified ETAP 8-record state data and the 24-scenario
% fault/operating matrix, constructing timeseries objects for Simulink.

if nargin < 1 || isempty(projectRoot)
    projectRoot = fileparts(fileparts(mfilename('fullpath')));
end

dataDir = fullfile(projectRoot, 'data');

% 1. Load 8-record ETAP state validation table (Paper Table VIII)
T8 = readtable(fullfile(dataDir, 'ETAP_State_Validation_8Records.csv'), 'TextType', 'string');

% 2. Load 24-scenario master ETAP dataset (8 Grid, 8 Full Island, 8 PV-Local Island)
T24 = readtable(fullfile(dataDir, 'SCADA_24Scenario_Master_Dataset.csv'), 'TextType', 'string');
n24 = height(T24);
assert(n24 == 24, 'Expected exactly 24 scenarios in SCADA_24Scenario_Master_Dataset.csv.');

t24 = (0:n24-1)';
seq24 = (1:n24)';
baseLatency_ms = 35.0 * ones(n24, 1);  % Nominal 35 ms wide-area delay
packetAvail    = ones(n24, 1);         % 1 = Delivered
authValid      = ones(n24, 1);         % 1 = IEC 62351 Auth Valid
tripCmd        = zeros(n24, 1);        % 0 = Normal (No malicious trip)
prevSeq24      = seq24 - 1;            % Monotonic prior sequence counter

% 13-column input matrix U24 for Simulink From Workspace block:
% [1:PT1_MW, 2:ILine6_A, 3:CB1, 4:CB2, 5:Timestamp_s, 6:Seq_ID,
%  7:Base_Latency_ms, 8:Packet_Avail, 9:Auth_Valid, 10:Trip_Cmd,
%  11:Prev_Seq_ID, 12:True_State, 13:ETAP_Trip_Time_ms]
U24 = [T24.PT1_MW, T24.ILine6_A, T24.CB1_Closed, T24.CB2_Closed, ...
       t24, seq24, baseLatency_ms, packetAvail, authValid, tripCmd, ...
       prevSeq24, T24.TrueStateCode, T24.PrimaryClearTime_ms];

SCADA_24Scenario_ts = timeseries(U24, t24);
SCADA_24Scenario_ts.Name = 'SCADA_24Scenario_ts';

% Default interactive switches in base workspace:
% Attack_Mode: 0=NONE, 1=FDI, 2=REPLAY, 3=DOS, 4=DELAY, 5=SPOOF
% Defense_Enable: 1=Firewall ON (Protected), 0=Firewall OFF (Unprotected)
Attack_Mode = 0;
Defense_Enable = 1;

save(fullfile(dataDir, 'SCADA_Prepared_Workspace.mat'), ...
    'T8', 'T24', 'U24', 't24', 'SCADA_24Scenario_ts', 'Attack_Mode', 'Defense_Enable');

assignin('base', 'T8', T8);
assignin('base', 'T24', T24);
assignin('base', 'U24', U24);
assignin('base', 'SCADA_24Scenario_ts', SCADA_24Scenario_ts);
assignin('base', 'Attack_Mode', Attack_Mode);
assignin('base', 'Defense_Enable', Defense_Enable);

fprintf('  Loaded %d ETAP state records and %d fault/operating scenarios.\n', height(T8), n24);
end
