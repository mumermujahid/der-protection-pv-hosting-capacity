function y = layer5_control_centre(u)
% LAYER 5: CONTROL CENTRE — WIDE-AREA STATE DETECTOR & ADAPTIVE PROTECTION
% Implements Paper Eq. (6) two-signal classifier (PT1_MW, ILine6_A) with
% deterministic conservative fallback to SG1 (Paper Eq. 7) when Layer 4
% rejects a compromised/stale/dropped frame. Outputs live relay settings from
% Paper Table XXIX and verifies CTI (< 300 ms) timing compliance.
%
% Output y (1x10):
%   [1:True_State, 2:Detected_State, 3:Selected_SG, 4:Operator_Alarm,
%    5:Fallback_Active, 6:R2_Pickup_A, 7:R3_Pickup_A, 8:R3_Dir,
%    9:Total_Clear_Time_ms, 10:CTI_Limit_ms]

y = zeros(1, 10);

pt             = u(1);
il             = u(2);
true_state     = u(12);
trip_time_ms   = u(13);
comm_lat_ms    = u(17);
firewall_valid = (u(24) >= 0.5);
effective_ok   = (u(25) >= 0.5);

% Two-Signal Wide-Area State Classification (Paper Eq. 6)
if effective_ok
    if (pt > 0.05) && (il > 5.0)
        detected_state = 1;  % SG1: Grid-connected
    elseif (pt <= 0.05)
        detected_state = 2;  % SG2: Full-feeder island
    else
        detected_state = 3;  % SG3: PV-local island (pt > 0.05 && il <= 5.0)
    end
    fallback_active = 0.0;
    selected_sg = detected_state;
else
    % Deterministic conservative fallback to SG1 upon firewall rejection
    detected_state = 0.0;
    fallback_active = 1.0;
    selected_sg = 1.0;
end

operator_alarm = double(~firewall_valid);

% Adaptive Relay Settings Selection (Paper Table XXIX)
% R1 Grid pickup = 661.6 A (TDS = 0.283)
switch round(selected_sg)
    case 1  % SG1: Grid-Connected
        R2_pickup_A = 596.2;
        R3_pickup_A = 212.6;
        R3_dir      = 1.0;   % Forward OC1
    case 2  % SG2: Full-Feeder Island
        R2_pickup_A = 260.0;
        R3_pickup_A = 120.1;
        R3_dir      = -1.0;  % Reverse OC2
    otherwise  % SG3: PV-Local Island (CB2 open -> R2 branch isolated)
        R2_pickup_A = 0.0;
        R3_pickup_A = 120.1;
        R3_dir      = -1.0;  % Reverse OC2
end

% End-to-End Timing Budget Verification (Paper Eq. 7: T_comm + T_detect + T_trip < 300 ms)
detect_time_ms = 2.0;  % Wide-area detector execution latency (< 2 ms)
total_clear_ms = comm_lat_ms + detect_time_ms + trip_time_ms;
cti_limit_ms   = 300.0;

y = [true_state, detected_state, selected_sg, operator_alarm, fallback_active, ...
     R2_pickup_A, R3_pickup_A, R3_dir, total_clear_ms, cti_limit_ms];
end
