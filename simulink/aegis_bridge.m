function aegis_bridge(baseUrl, maxSeconds)
% AEGIS bridge, stage 2: inputs, telemetry, commands + acknowledgements
if nargin < 1, baseUrl = 'http://127.0.0.1:5000'; end
if nargin < 2, maxSeconds = inf; end
mdl = 'aegis_microgrid';
if ~evalin('base','exist(''BATT_WH'',''var'')')
    evalin('base','aegis_params');
end
getOpts  = weboptions('Timeout',3);
postOpts = weboptions('MediaType','application/json','RequestMethod','post','Timeout',3);

load_system(mdl);
cleanupObj = onCleanup(@() resetDefaults(mdl)); %#ok<NASGU>

if ~strcmp(get_param(mdl,'SimulationStatus'),'running')
    set_param(mdl,'SimulationCommand','start');
    t0 = tic;
    while ~strcmp(get_param(mdl,'SimulationStatus'),'running') && toc(t0) < 60
        pause(0.2);
    end
end
pause(2);

seq = 0;
lastId = 0;
appliedMode = '';

% Startup sync: adopt whatever Flask currently has set
try
    sp = webread([baseUrl '/api/simulink/setpoints'], getOpts);
    [ok, ~] = applyMode(mdl, sp.parameters);
    if ok && sp.applied
        appliedMode = sp.mode;
    end
    fprintf('Synced with server mode: %s\n', sp.mode);
catch err
    warning('startup sync failed: %s', err.message);
end

tStart = tic;
fprintf('Bridge running. Stop the model or press Ctrl+C to stop.\n');
while strcmp(get_param(mdl,'SimulationStatus'),'running') && toc(tStart) < maxSeconds

    % 1) Flask -> plant: irradiance
    try
        inp = webread([baseUrl '/api/simulink/inputs'], getOpts);
        set_param([mdl '/Irr_Flask'], 'Value', sprintf('%g', inp.irradiance_w_m2));
    catch err
        warning('inputs failed: %s', err.message);
    end

    % 2) Flask -> plant: commands, then acknowledge each one
    try
        resp = webread(sprintf('%s/api/simulink/commands?after=%d', baseUrl, lastId), getOpts);
        cmds = resp.commands;
        if isstruct(cmds), cmds = num2cell(cmds); end
        for k = 1:numel(cmds)
            c = cmds{k};
            lastId = max(lastId, c.id);
            status = 'failed';
            try
                switch c.kind
                    case 'mode'
                        [ok, msg] = applyMode(mdl, c.payload.parameters);
                        if ok
                            appliedMode = c.payload.mode;
                            status = 'applied';
                            fprintf('Command %d: mode %s applied (%s)\n', c.id, appliedMode, msg);
                        else
                            status = 'rejected';
                            fprintf('Command %d: mode REJECTED (%s)\n', c.id, msg);
                        end
                    case 'electrolyzer'
                        applyElectrolyzer(mdl, c.payload);
                        status = 'applied';
                        fprintf('Command %d: electrolyzer command applied\n', c.id);
                    otherwise
                        status = 'rejected';
                        fprintf('Command %d: unknown kind %s rejected\n', c.id, c.kind);
                end
            catch err
                status = 'failed';
                warning('command %d failed: %s', c.id, err.message);
            end
            try
                webwrite(sprintf('%s/api/simulink/commands/%d/ack', baseUrl, c.id), ...
                    jsonencode(struct('status', status)), postOpts);
            catch err
                warning('ack for command %d failed: %s', c.id, err.message);
            end
        end
    catch err
        warning('commands failed: %s', err.message);
    end

    % 3) plant -> Flask: telemetry
    try
        rto = get_param([mdl '/Telemetry_Out'], 'RuntimeObject');
        v = rto.OutputPort(1).Data;
        seq = seq + 1;
        t = struct('battery_soc', v(1), 'h2_level', v(2), ...
                   'solar_power_w', v(3), 'load_power_w', v(4), ...
                   'electrolyzer_enabled', logical(v(5) >= 0.5), ...
                   'device_id', 'simulink', 'sequence', seq);
        if ~isempty(appliedMode)
            t.operating_mode = appliedMode;
        end
        webwrite([baseUrl '/api/simulink/telemetry'], jsonencode(struct('telemetry', t)), postOpts);
    catch err
        warning('telemetry failed: %s', err.message);
    end
    pause(1);
end
fprintf('Bridge stopped.\n');
end

function [ok, msg] = applyMode(mdl, p)
% Validate first, then write all setpoints together.
ok = false;
need = {'load_limit_w','electrolyzer_start_soc','electrolyzer_stop_soc','fuel_cell_night_use'};
for i = 1:numel(need)
    if ~isfield(p, need{i})
        msg = ['missing ' need{i}];
        return
    end
end
lim = double(p.load_limit_w);
st  = double(p.electrolyzer_start_soc);
sp  = double(p.electrolyzer_stop_soc);
if lim < 20 || lim > 100
    msg = sprintf('load limit %g W out of range 20-100', lim);
    return
end
if st > 100 || sp < 0 || sp >= st
    msg = sprintf('bad electrolyzer thresholds start=%g stop=%g', st, sp);
    return
end
night = double(strcmp(p.fuel_cell_night_use, 'allowed_at_night'));
set_param([mdl '/LoadLimit_W'],     'Value', sprintf('%g', lim));
set_param([mdl '/Elec_Start_SOC'],  'Value', sprintf('%g', st));
set_param([mdl '/Elec_Stop_SOC'],   'Value', sprintf('%g', sp));
set_param([mdl '/Night_Use'],       'Value', sprintf('%g', night));
ok = true;
msg = sprintf('limit %g W, electrolyzer %g/%g, night use %g', lim, st, sp, night);
end

function applyElectrolyzer(mdl, p)
if strcmp(p.control_mode, 'auto')
    val = 0;
elseif isfield(p, 'enabled') && p.enabled
    val = 1;
else
    val = 2;
end
set_param([mdl '/Elec_Override'], 'Value', sprintf('%g', val));
end

function resetDefaults(mdl)
% Put the model back to Balanced defaults so the saved model stays clean
try
    set_param([mdl '/LoadLimit_W'],    'Value', '100');
    set_param([mdl '/Elec_Start_SOC'], 'Value', '90');
    set_param([mdl '/Elec_Stop_SOC'],  'Value', '88');
    set_param([mdl '/Night_Use'],      'Value', '0');
    set_param([mdl '/Elec_Override'],  'Value', '0');
    set_param([mdl '/Irr_Flask'],      'Value', '0');
catch
end
end