function open_model()
% OPEN_MODEL Opens the 5-layer Simulink model in the Simulink Editor.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'matlab'));
if ~evalin('base', 'exist(''SCADA_24Scenario_ts'', ''var'')')
    prepare_scada_data(root);
end
slxFile = fullfile(root, 'AdaptiveProtection_SCADA_5Layer.slx');
if ~exist(slxFile, 'file')
    build_scada_model(root);
end
open_system(slxFile);
end
