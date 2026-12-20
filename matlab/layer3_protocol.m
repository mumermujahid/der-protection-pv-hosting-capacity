function y = layer3_protocol(u)
% LAYER 3: PROTOCOL FRAMING (ABSTRACT IEC 61850 GOOSE/MMS & MODBUS)
% Encapsulates telemetry with generation timestamp t_s and monotonic
% sequence counter, verifying frame sequence progression and link delivery.
%
% Input u (1x17) -> Output y (1x18): appends [18:protocol_ok]

y = zeros(1, 18);
y(1:17) = u(1:17);

ts       = u(5);
seq      = u(6);
prev_seq = u(11);
comm_ok  = u(16);

timestamp_ok = (ts >= 0.0) && (ts <= 1.0e9);
sequence_ok  = (seq >= 1.0) && (prev_seq >= 0.0) && (seq > prev_seq);
protocol_ok  = double(timestamp_ok && sequence_ok && (comm_ok >= 0.5));

y(18) = protocol_ok;
end
