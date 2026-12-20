function y = layer2_communication(u)
% LAYER 2: WIDE-AREA SCADA COMMUNICATION CHANNEL
% Models wide-area packet transport with nominal base latency (35 ms),
% bounded deterministic jitter (+/- 2.5 ms), and link delivery status.
% Budget constraint: tau_max = 100 ms inside the 300 ms CTI window.
%
% Input u (1x15) -> Output y (1x17): appends [16:comm_ok, 17:comm_latency_ms]

y = zeros(1, 17);
y(1:15) = u(1:15);

seq = u(6);
base_lat_ms = u(7);
pkt_avail = u(8);

% Bounded deterministic network jitter in [-2.5, +2.5] ms
jitter_ms = 2.5 * sin(1.7 * seq);
comm_latency_ms = base_lat_ms + jitter_ms;
comm_ok = double(pkt_avail >= 0.5);

y(16) = comm_ok;
y(17) = comm_latency_ms;
end
