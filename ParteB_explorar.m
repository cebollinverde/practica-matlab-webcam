% ParteB_explorar.m
% Parte 2B - Actividades A y B: Conectar con videoinput, comparar propiedades vs webcam
% y contrastar rangos (propinfo) frente a los controles fisicos reales del HP (v4l2-ctl).
clc; clear; close all;

baseDir = fileparts(mfilename('fullpath'));
datosDir = fullfile(baseDir, 'datos');
if ~exist(datosDir, 'dir'), mkdir(datosDir); end

% Asegurar stream en resolucion estandar 1280x720
if ~strcmp(hp_cam('get_resolution'), '1280x720')
    hp_cam('resolution', '1280x720');
end

%% Paso previo: propiedades expuestas por webcam (liberar antes de videoinput)
cam = webcam(1);
webProps = properties(cam);
fprintf('=== Propiedades en objeto webcam (%s) ===\n', cam.Name);
disp(webProps);
clear cam

%% Actividad A - Conectar y explorar con videoinput
imaqreset;
info = imaqhwinfo;
disp('Adaptadores instalados:');
disp(info.InstalledAdaptors);

dev = imaqhwinfo('linuxvideo');
disp('Dispositivos detectados (linuxvideo):');
for k = 1:numel(dev.DeviceInfo)
    fprintf('  ID %d: %s | DefaultFormat: %s\n', ...
        dev.DeviceInfo(k).DeviceID, dev.DeviceInfo(k).DeviceName, dev.DeviceInfo(k).DefaultFormat);
end

idx = 1;
devID = dev.DeviceInfo(idx).DeviceID;
fmt   = dev.DeviceInfo(idx).DefaultFormat;

fprintf('\nFormatos soportados por ID %d (%s):\n', devID, dev.DeviceInfo(idx).DeviceName);
disp(dev.DeviceInfo(idx).SupportedFormats);

vid = videoinput('linuxvideo', devID, fmt);
vid.ReturnedColorSpace = 'rgb';
src = getselectedsource(vid);

fprintf('\n=== get(src) - Valores actuales ===\n');
srcVals = get(src);
disp(srcVals);

fprintf('=== set(src) - Opciones disponibles ===\n');
disp(set(src));

srcProps = fieldnames(srcVals);
vidProps = properties(vid);
nuevasSrc = setdiff(srcProps, webProps);
fprintf('Propiedades en src no presentes en webcam: ');
if isempty(nuevasSrc)
    fprintf('(ninguna adicional en src; v4l2loopback no expone controles UVC)\n');
else
    fprintf('%s\n', strjoin(nuevasSrc, ', '));
end
fprintf('Propiedades clave de adquisicion en vid (ausentes en webcam): %s\n', ...
    strjoin({'ReturnedColorSpace', 'FramesPerTrigger', 'TriggerType', ...
    'FramesAcquiredFcn', 'FramesAvailable', 'LoggingMode', 'ROIPosition'}, ', '));

%% Actividad B - Rangos nominales con propinfo vs controles reales del HP (Ej. 2.1)
fprintf('\n=== Actividad B: Rangos propinfo(src, p) vs controles fisicos HP ===\n');
props = {'Brightness','Contrast','Saturation','Sharpness','Exposure','WhiteBalance','Focus','Gain'};

nProps = numel(props);
Propiedad_MATLAB      = cell(nProps, 1);
Disponible_webcam     = false(nProps, 1);
Disponible_videoinput = false(nProps, 1);
Control_HP_v4l2       = cell(nProps, 1);
Tipo                  = cell(nProps, 1);
Min                   = nan(nProps, 1);
Max                   = nan(nProps, 1);
Paso                  = nan(nProps, 1);
Defecto               = nan(nProps, 1);
Valor_Actual          = nan(nProps, 1);
Observacion           = cell(nProps, 1);

for i = 1:nProps
    p = props{i};
    Propiedad_MATLAB{i} = p;
    Disponible_webcam(i) = any(strcmp(webProps, p));

    if isprop(src, p)
        Disponible_videoinput(i) = true;
        r = propinfo(src, p);
        fprintf('%-13s [src] rango = [%g %g] defecto = %g\n', p, r.ConstraintValue(1), r.ConstraintValue(2), r.DefaultValue);
    else
        Disponible_videoinput(i) = false;
        fprintf('%-13s [src] NO disponible en v4l2loopback\n', p);
    end

    c = hp_cam('info', p);
    if ~isempty(c)
        Control_HP_v4l2{i} = c.name;
        Tipo{i}            = c.type;
        Min(i)             = c.min;
        Max(i)             = c.max;
        Paso(i)            = c.step;
        Defecto(i)         = c.default;
        Valor_Actual(i)    = c.value;
        if isempty(c.flags)
            Observacion{i} = 'Control fisico en HP via v4l2-ctl';
        else
            Observacion{i} = sprintf('Control HP (%s)', c.flags);
        end
        fprintf('              [HP ] %-25s rango=[%g %g] step=%g def=%g val=%g (%s)\n', ...
            c.name, c.min, c.max, c.step, c.default, c.value, c.flags);
    else
        Control_HP_v4l2{i} = 'NO_EXISTE';
        Tipo{i}            = '-';
        Observacion{i}     = 'La camara fisica del HP no posee enfoque ajustable';
        fprintf('              [HP ] NO disponible en hardware HP\n');
    end
end

% Agregar controles adicionales presentes en el hardware del HP
extraNames = {'hue', 'gamma', 'auto_exposure', 'exposure_dynamic_framerate', ...
              'white_balance_automatic', 'power_line_frequency', 'backlight_compensation'};
for j = 1:numel(extraNames)
    c = hp_cam('info', extraNames{j});
    if ~isempty(c)
        Propiedad_MATLAB{end+1, 1}      = ['(HP) ' c.name];
        Disponible_webcam(end+1, 1)     = false;
        Disponible_videoinput(end+1, 1) = false;
        Control_HP_v4l2{end+1, 1}       = c.name;
        Tipo{end+1, 1}                  = c.type;
        Min(end+1, 1)                   = c.min;
        Max(end+1, 1)                   = c.max;
        Paso(end+1, 1)                  = c.step;
        Defecto(end+1, 1)               = c.default;
        Valor_Actual(end+1, 1)          = c.value;
        Observacion{end+1, 1}           = ['Control extra HP' ternaryFlags(c.flags)];
    end
end

T = table(Propiedad_MATLAB, Disponible_webcam, Disponible_videoinput, ...
    Control_HP_v4l2, Tipo, Min, Max, Paso, Defecto, Valor_Actual, Observacion);

csvPath = fullfile(datosDir, 'rangos_parametros.csv');
writetable(T, csvPath);
fprintf('\nTabla de rangos guardada en: %s\n', csvPath);
disp(T);

delete(vid);
clear vid src

function s = ternaryFlags(f)
    if isempty(f)
        s = '';
    else
        s = sprintf(' (%s)', f);
    end
end
