function y = layer1_field_devices(u)
% LAYER 1: FIELD DEVICES & ETAP IED TELEMETRY ACQUISITION
% Samples substation transformer T1 active power (PT1_MW), trunk Line 6
% current (ILine6_A), and breaker statuses (CB1, CB2) without pre-filtering
% so downstream security gates inspect authentic raw measurements.
%
% Input u (1x15): [1:PT1_MW, 2:ILine6_A, 3:CB1, 4:CB2, 5:Timestamp_s,
%                6:Seq_ID, 7:Base_Latency_ms, 8:Packet_Avail, 9:Auth_Valid,
%                10:Trip_Cmd, 11:Prev_Seq_ID, 12:True_State,
%                13:ETAP_Trip_Time_ms, 14:Attack_Mode, 15:Defense_Enable]
% Output y (1x15): Raw 15-element field IED frame.

y = zeros(1, 15);
y(:) = u(:);
end
