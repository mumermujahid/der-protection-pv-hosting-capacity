function y = layer4_security(u)
% LAYER 4: CYBER THREAT INJECTION ENGINE & FOUR-GATE DEFENSIVE FIREWALL
%
% Stage 4A (Threat Injection based on Attack_Mode = u(14)):
%   0 = NONE   : Clean baseline communication
%   1 = FDI    : Spoofs grid-connected telemetry (PT1 = 0.95 MW in Full Island;
%                ILine6 = 360.0 A in PV-Local Island) across Scenarios 9-24
%   2 = REPLAY : Retransmits stale grid frame (Seq = Prev_Seq, Latency = 250 ms)
%   3 = DOS    : Drops telemetry packets (comm_ok = 0, zeroed payload)
%   4 = DELAY  : Inflates transit latency to 150 ms (> 100 ms budget)
%   5 = SPOOF  : Injects unauthenticated remote trip/block command
%
% Stage 4B (Defensive Validation Firewall — active when Defense_Enable = 1):
%   Gate 1: Availability check (DoS packet drop)
%   Gate 2: Temporal freshness & sequence check (IEC 62351-aligned, <= 100 ms)
%   Gate 3: Physical operating bounds check (-0.20 <= PT1 <= 10 MW, 0 <= I <= 5000 A)
%   Gate 4: Cross-signal topological consistency check (PT1 vs ILine6 & CB1/CB2)
%   Gate 5: Message authentication check (unauthenticated trip/block spoof)
%
% Output y (1x26):
%   [1..18: updated packet fields,
%    19:FDI_Flag, 20:Replay_Flag, 21:DoS_Flag, 22:Delay_Flag, 23:Spoof_Flag,
%    24:Firewall_Valid, 25:Effective_Security_OK, 26:Defense_Enabled]

y = zeros(1, 26);

pt       = u(1);
il       = u(2);
cb1      = u(3);
cb2      = u(4);
ts       = u(5);
seq      = u(6);
auth     = u(9);
trip     = u(10);
prev_seq = u(11);
atk_mode = round(u(14));
def_en   = (u(15) >= 0.5);
comm_ok  = u(16);
lat_ms   = u(17);
proto_ok = u(18);

% -------------------------------------------------------------------------
% STAGE 4A: ADVERSARIAL THREAT INJECTION ENGINE
% -------------------------------------------------------------------------
switch atk_mode
    case 1  % FDI: Spoof telemetry to force wrong SG1 selection during islands
        if cb1 < 0.5
            pt = 0.95;   % Full-feeder island: spoof T1 power > 0.05 MW
        elseif cb2 < 0.5
            il = 360.0;  % PV-local island: spoof Line 6 current > 5.0 A
        end
    case 2  % REPLAY: Retransmit stale grid-connected packet
        seq = prev_seq;
        lat_ms = 250.0;
        pt = 0.932;
        il = 351.9;
    case 3  % DOS: Denial of service / packet drop (payload collapses to 0)
        comm_ok = 0.0;
        proto_ok = 0.0;
        pt = 0.0;
        il = 0.0;
    case 4  % DELAY: Excessive latency inflation (> 100 ms budget)
        lat_ms = 150.0;
        pt = 0.932;
        il = 351.9;
    case 5  % SPOOF: Unauthenticated remote trip/block command
        auth = 0.0;
        trip = 1.0;
    otherwise
        % Case 0: Clean baseline
end

% -------------------------------------------------------------------------
% STAGE 4B: FOUR-GATE DEFENSIVE VALIDATION FIREWALL
% -------------------------------------------------------------------------
% Gate 1: Availability Gate
flag_dos = (comm_ok < 0.5);

% Gate 2: Temporal Freshness & Sequence Gate (IEC 62351-aligned)
flag_replay = (seq <= prev_seq) || (ts < 0.0);
flag_delay  = (lat_ms > 100.0);

% Gate 3 & 4: Physical Plausibility & Cross-Signal Consistency Gate
out_of_bounds = (pt < -0.20) || (pt > 10.0) || (il < 0.0) || (il > 5000.0);
inconsistent_island_power = (cb1 < 0.5) && (pt > 0.05) && ~flag_dos;
inconsistent_open_cb2     = (cb2 < 0.5) && (il > 5.0) && ~flag_dos;
inconsistent_pt_il        = (pt > 0.05) && (il > 5.0) && (il < 250.0) && ~flag_dos;
flag_fdi = out_of_bounds || inconsistent_island_power || ...
           inconsistent_open_cb2 || inconsistent_pt_il;

% Gate 5: Message Authentication Gate
flag_spoof = (auth < 0.5) || (abs(trip) > 0.5);

firewall_valid = ~(flag_dos || flag_replay || flag_delay || flag_fdi || flag_spoof) ...
                 && (proto_ok >= 0.5);

% When Defense_Enable = 1, firewall blocks bad packets; when 0, passes raw
effective_security_ok = double(~def_en || firewall_valid);

% Pack updated fields and security flags
y(1:18) = u(1:18);
y(1)  = pt;
y(2)  = il;
y(6)  = seq;
y(9)  = auth;
y(10) = trip;
y(16) = comm_ok;
y(17) = lat_ms;
y(18) = proto_ok;

y(19) = double(flag_fdi);
y(20) = double(flag_replay);
y(21) = double(flag_dos);
y(22) = double(flag_delay);
y(23) = double(flag_spoof);
y(24) = double(firewall_valid);
y(25) = double(effective_security_ok);
y(26) = double(def_en);
end
