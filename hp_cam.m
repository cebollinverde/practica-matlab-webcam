function out = hp_cam(action, varargin)
%HP_CAM Control remoto y cambio de resolucion para la webcam del HP (/dev/video0 -> /dev/video10).
%   out = hp_cam('list')
%   out = hp_cam('info', propName)
%   hp_cam('set', propName, val)
%   hp_cam('reset')
%   res = hp_cam('get_resolution')
%   hp_cam('resolution', '640x480')

    narginchk(1, 3);
    action = lower(char(action));

    switch action
        case 'list'
            [st, txt] = system('env -u LD_LIBRARY_PATH -u LD_PRELOAD ssh -o BatchMode=yes -o ConnectTimeout=5 hp "v4l2-ctl -d /dev/video0 --list-ctrls"');
            if st ~= 0
                error('hp_cam:sshError', 'Error ejecutando v4l2-ctl en HP: %s', txt);
            end
            out = parseCtrls(txt);

        case 'info'
            narginchk(2, 2);
            propName = char(varargin{1});
            v4l2Name = mapPropName(propName);
            if isempty(v4l2Name)
                out = [];
                return;
            end
            ctrls = hp_cam('list');
            idx = find(strcmp({ctrls.name}, v4l2Name), 1);
            if isempty(idx)
                out = [];
            else
                out = ctrls(idx);
            end

        case 'set'
            narginchk(3, 3);
            propName = char(varargin{1});
            val = varargin{2};
            if ~isnumeric(val) || ~isscalar(val) || ~isfinite(val)
                error('hp_cam:invalidValue', 'El valor para %s debe ser un escalar numerico finito.', propName);
            end
            info = hp_cam('info', propName);
            if isempty(info)
                error('hp_cam:unsupportedProp', 'La propiedad "%s" no existe en la camara del HP.', propName);
            end
            val = round(double(val));
            if ~isnan(info.min) && ~isnan(info.max)
                if val < info.min || val > info.max
                    error('hp_cam:outOfRange', ...
                        'Valor %d fuera de rango para %s (%s): rango valido [%g, %g].', ...
                        val, propName, info.name, info.min, info.max);
                end
            end

            % Activar modo manual si se modifica exposicion o balance de blancos inactivos
            if strcmp(info.name, 'exposure_time_absolute') && contains(info.flags, 'inactive')
                runSetCtrl('auto_exposure', 1);
            elseif strcmp(info.name, 'white_balance_temperature') && contains(info.flags, 'inactive')
                runSetCtrl('white_balance_automatic', 0);
            end

            runSetCtrl(info.name, val);
            if nargout > 0
                out = hp_cam('info', info.name);
            end

        case 'reset'
            cmds = { ...
                'auto_exposure=3', ...
                'white_balance_automatic=1', ...
                'brightness=0', ...
                'contrast=50', ...
                'saturation=64', ...
                'sharpness=50', ...
                'gain=64', ...
                'backlight_compensation=0'};
            cmdStr = strjoin(cmds, ' -c ');
            [st, txt] = system(sprintf('env -u LD_LIBRARY_PATH -u LD_PRELOAD ssh -o BatchMode=yes -o ConnectTimeout=5 hp "v4l2-ctl -d /dev/video0 -c %s"', cmdStr));
            if st ~= 0
                error('hp_cam:resetError', 'Error restaurando controles en HP: %s', txt);
            end
            if nargout > 0
                out = true;
            end

        case 'get_resolution'
            [st, txt] = system('env -u LD_LIBRARY_PATH -u LD_PRELOAD v4l2-ctl -d /dev/video10 --get-fmt-video');
            if st ~= 0
                error('hp_cam:fmtError', 'No se pudo consultar /dev/video10: %s', txt);
            end
            tok = regexp(txt, 'Width/Height\s*:\s*(\d+)/(\d+)', 'tokens', 'once');
            if isempty(tok)
                error('hp_cam:parseError', 'No se pudo leer Width/Height de v4l2-ctl: %s', txt);
            end
            out = sprintf('%sx%s', tok{1}, tok{2});

        case 'resolution'
            narginchk(2, 2);
            resStr = strtrim(char(varargin{1}));
            validRes = {'160x120', '176x144', '320x240', '352x288', '640x360', '640x480', '1280x720'};
            if ~any(strcmp(resStr, validRes))
                error('hp_cam:invalidResolution', ...
                    'Resolucion "%s" no soportada por HP (MJPG 30 fps). Opciones: %s', ...
                    resStr, strjoin(validRes, ', '));
            end
            parts = strsplit(resStr, 'x');
            w = parts{1};
            h = parts{2};
            imaqreset;
            baseDir = fileparts(mfilename('fullpath'));
            scriptPath = fullfile(baseDir, 'hp_stream.sh');
            [st, txt] = system(sprintf('env -u LD_LIBRARY_PATH -u LD_PRELOAD "%s" %s %s 30', scriptPath, w, h));
            if st ~= 0
                error('hp_cam:streamError', 'Fallo hp_stream.sh para %s: %s', resStr, txt);
            end
            imaqreset;
            if nargout > 0
                out = hp_cam('get_resolution');
            end

        otherwise
            error('hp_cam:unknownAction', 'Accion desconocida: %s', action);
    end
end

function v4l2Name = mapPropName(propName)
    key = lower(strtrim(propName));
    switch key
        case 'brightness'
            v4l2Name = 'brightness';
        case 'contrast'
            v4l2Name = 'contrast';
        case 'saturation'
            v4l2Name = 'saturation';
        case 'sharpness'
            v4l2Name = 'sharpness';
        case 'gain'
            v4l2Name = 'gain';
        case {'exposure', 'exposure_time_absolute'}
            v4l2Name = 'exposure_time_absolute';
        case {'whitebalance', 'white_balance_temperature'}
            v4l2Name = 'white_balance_temperature';
        case 'focus'
            v4l2Name = '';
        case {'hue', 'gamma', 'auto_exposure', 'exposure_dynamic_framerate', ...
              'white_balance_automatic', 'power_line_frequency', 'backlight_compensation'}
            v4l2Name = key;
        otherwise
            v4l2Name = key;
    end
end

function runSetCtrl(ctrlName, val)
    [st, txt] = system(sprintf('env -u LD_LIBRARY_PATH -u LD_PRELOAD ssh -o BatchMode=yes -o ConnectTimeout=5 hp "v4l2-ctl -d /dev/video0 -c %s=%d"', ctrlName, val));
    if st ~= 0
        error('hp_cam:setError', 'Error fijando %s=%d en HP: %s', ctrlName, val, txt);
    end
end

function ctrls = parseCtrls(txt)
    lines = regexp(txt, '\r?\n', 'split');
    ctrls = struct('name', {}, 'type', {}, 'min', {}, 'max', {}, ...
        'step', {}, 'default', {}, 'value', {}, 'flags', {});
    for i = 1:numel(lines)
        ln = strtrim(lines{i});
        if isempty(ln)
            continue;
        end
        hdr = regexp(ln, '^([a-zA-Z0-9_]+)\s+0x[0-9a-fA-F]+\s+\(([^)]+)\)\s*:\s*(.*)$', 'tokens', 'once');
        if isempty(hdr)
            continue;
        end
        c = struct();
        c.name = hdr{1};
        c.type = hdr{2};
        rest = hdr{3};
        c.min = parseField(rest, 'min');
        c.max = parseField(rest, 'max');
        c.step = parseField(rest, 'step');
        c.default = parseField(rest, 'default');
        c.value = parseField(rest, 'value');
        flg = regexp(rest, 'flags=(.+)$', 'tokens', 'once');
        if isempty(flg)
            c.flags = '';
        else
            c.flags = strtrim(flg{1});
        end
        ctrls(end+1) = c; %#ok<AGROW>
    end
end

function v = parseField(str, key)
    tok = regexp(str, [key '=(-?\d+)'], 'tokens', 'once');
    if isempty(tok)
        if strcmp(key, 'min') || strcmp(key, 'max')
            % Para bool, rango nominal 0..1
            if contains(str, 'default=') && ~contains(str, 'min=')
                if strcmp(key, 'min')
                    v = 0;
                else
                    v = 1;
                end
                return;
            end
        end
        v = NaN;
    else
        v = str2double(tok{1});
    end
end
