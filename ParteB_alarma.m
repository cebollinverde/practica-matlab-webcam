% ParteB_alarma.m
% Parte 2B - Desarrollo posterior: Alarma de luz por eventos con videoinput y FramesAcquiredFcn.
% Reimplementa el Problema 5 usando adquisicion continua y callback en lugar de bucle while.
clc; clear; close all;

baseDir  = fileparts(mfilename('fullpath'));
datosDir = fullfile(baseDir, 'datos');
if ~exist(datosDir, 'dir'), mkdir(datosDir); end

%% Parametros configurables
DURACION_S    = 60;   % Duracion de monitoreo (s) segun pauta
UMBRAL        = 90;   % Umbral intermedio entre luz apagada y encendida
HISTERESIS    = 5;    % Banda muerta para evitar rebotes por ruido
BRILLO_MANUAL = 0;    % Brillo manual en HP (-64..64)
EXP_MANUAL    = 150;  % Exposicion manual en HP (10..3000, unidades de 0.1 ms = 15 ms)

envSec = str2double(getenv('ALARMA_TEST_SEC'));
if ~isnan(envSec) && envSec > 0
    DURACION_S = envSec;
end

% Asegurar resolucion estandar 1280x720
if ~strcmp(hp_cam('get_resolution'), '1280x720')
    hp_cam('resolution', '1280x720');
end

%% Conectar videoinput y validar parametros antes de asignarlos
imaqreset;
dev   = imaqhwinfo('linuxvideo');
devID = dev.DeviceInfo(1).DeviceID;
fmt   = dev.DeviceInfo(1).DefaultFormat;

vid = videoinput('linuxvideo', devID, fmt);
src = getselectedsource(vid);

% Garantizar detencion limpia y restauracion de controles aunque ocurra un error
cleanupObj = onCleanup(@() limpiarTodo(vid));

% Validacion en src (propinfo) y en hardware real del HP (hp_cam)
fprintf('=== Validacion de parametros antes de iniciar ===\n');
if isprop(src, 'Brightness')
    rB = propinfo(src, 'Brightness');
    assert(BRILLO_MANUAL >= rB.ConstraintValue(1) && BRILLO_MANUAL <= rB.ConstraintValue(2), ...
        'Brillo fuera de rango en propinfo.');
    src.Brightness = BRILLO_MANUAL;
else
    fprintf('src.Brightness no expuesto por v4l2loopback; validando via hp_cam...\n');
    infoB = hp_cam('info', 'Brightness');
    assert(~isempty(infoB) && BRILLO_MANUAL >= infoB.min && BRILLO_MANUAL <= infoB.max, ...
        'Brillo manual (%d) fuera de rango [%g %g].', BRILLO_MANUAL, infoB.min, infoB.max);
    hp_cam('set', 'Brightness', BRILLO_MANUAL);
    fprintf('HP brightness validado [%g, %g] -> fijado en %d\n', infoB.min, infoB.max, BRILLO_MANUAL);
end

if isprop(src, 'Exposure')
    rE = propinfo(src, 'Exposure');
    assert(EXP_MANUAL >= rE.ConstraintValue(1) && EXP_MANUAL <= rE.ConstraintValue(2), ...
        'Exposicion fuera de rango en propinfo.');
    src.ExposureMode = 'manual';
    src.Exposure = EXP_MANUAL;
else
    fprintf('src.Exposure no expuesto por v4l2loopback; validando via hp_cam...\n');
    infoE = hp_cam('info', 'Exposure');
    assert(~isempty(infoE) && EXP_MANUAL >= infoE.min && EXP_MANUAL <= infoE.max, ...
        'Exposicion manual (%d) fuera de rango [%g %g].', EXP_MANUAL, infoE.min, infoE.max);
    hp_cam('set', 'auto_exposure', 1); % 1 = Manual Mode
    hp_cam('set', 'Exposure', EXP_MANUAL);
    fprintf('HP exposure_time_absolute validado [%g, %g] -> fijado en %d (modo manual)\n', ...
        infoE.min, infoE.max, EXP_MANUAL);
end
pause(0.8);

%% Configurar adquisicion continua y callback por fotograma
vid.ReturnedColorSpace     = 'grayscale';
vid.FramesPerTrigger       = Inf;
vid.FramesAcquiredFcnCount = 1;
vid.FramesAcquiredFcn      = @detectarLuz;
vid.UserData = struct( ...
    'umbral',       UMBRAL, ...
    'histeresis',   HISTERESIS, ...
    'estado',       false, ...
    'registro',     [], ...
    'intensidades', [], ...
    'ultimo_print', -1, ...
    'max_backlog',  0, ...
    'total_frames', 0);

fprintf('\nIniciando alarma de luz por eventos durante %.0f s (umbral = %d)...\n', ...
    DURACION_S, UMBRAL);
start(vid);
pause(DURACION_S);
stop(vid);

%% Recuperar resultados, construir tabla y guardar CSV
d = vid.UserData;
nEv = numel(d.registro);
if nEv > 0
    Evento          = (1:nEv)';
    Tiempo_s        = round(d.registro(:), 3);
    IntensidadMedia = round(d.intensidades(:), 2);
    Estado          = repmat({'ENCENDIDA'}, nEv, 1);
else
    Evento          = zeros(0, 1);
    Tiempo_s        = zeros(0, 1);
    IntensidadMedia = zeros(0, 1);
    Estado          = cell(0, 1);
end

T = table(Evento, Tiempo_s, IntensidadMedia, Estado);

csvRaiz  = fullfile(baseDir, 'registro_luz.csv');
csvDatos = fullfile(datosDir, 'registro_luz.csv');
writetable(T, csvRaiz);
writetable(T, csvDatos);

fprintf('\n=== Resumen alarma de luz (Parte 2B) ===\n');
fprintf('Fotogramas procesados     : %d\n', d.total_frames);
fprintf('Max fotogramas en cola    : %d\n', d.max_backlog);
fprintf('Encendidos detectados     : %d\n', nEv);
disp(T);
fprintf('Guardado en: %s\n', csvRaiz);

clear cleanupObj vid src

function detectarLuz(obj, ~)
    if obj.FramesAvailable < 1
        return;
    end
    [f, t] = getdata(obj, 1);
    m = mean2(f);

    d = obj.UserData;
    d.total_frames = d.total_frames + 1;
    if obj.FramesAvailable > d.max_backlog
        d.max_backlog = obj.FramesAvailable;
    end

    if m > d.umbral && ~d.estado
        beep;
        d.estado = true;
        d.registro(end+1)     = t;
        d.intensidades(end+1) = m;
        fprintf('[t=%6.2fs] Media=%6.2f | Estado: ENCENDIDA (Evento #%d)\n', ...
            t, m, numel(d.registro));
        d.ultimo_print = t;
    elseif m <= (d.umbral - d.histeresis) && d.estado
        d.estado = false;
        fprintf('[t=%6.2fs] Media=%6.2f | Estado: APAGADA\n', t, m);
        d.ultimo_print = t;
    elseif d.ultimo_print < 0 || (t - d.ultimo_print) >= 0.5
        estadoTxt = 'APAGADA';
        if d.estado
            estadoTxt = 'ENCENDIDA';
        end
        fprintf('[t=%6.2fs] Media=%6.2f | Estado: %-9s | Cola: %d\n', ...
            t, m, estadoTxt, obj.FramesAvailable);
        d.ultimo_print = t;
    end

    obj.UserData = d;
end

function limpiarTodo(vid)
    try
        if isvalid(vid)
            if strcmp(vid.Running, 'on')
                stop(vid);
            end
            delete(vid);
        end
    catch
    end
    try
        hp_cam('reset');
    catch
    end
end
