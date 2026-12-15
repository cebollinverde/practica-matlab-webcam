% ParteB_rendimiento.m
% Parte 2B - Actividad C: Medicion de FPS reales y estabilidad (fluctuacion)
% comparando webcam (snapshot) vs videoinput (getsnapshot simple, disparo manual
% y flujo continuo con getdata) en baja y alta resolucion, mas prueba de memoria
% con FramesPerTrigger = Inf (Pregunta 7).
clc; clear; close all;

baseDir  = fileparts(mfilename('fullpath'));
datosDir = fullfile(baseDir, 'datos');
if ~exist(datosDir, 'dir'), mkdir(datosDir); end

% Restaurar siempre 1280x720 al terminar o ante cualquier error
cleanupRes = onCleanup(@() restoreDefaultResolution());

N = 100;
resBajaCandidatas = {'160x120', '320x240'};
resAlta = '1280x720';

% Seleccionar la resolucion mas baja soportada por webcam y linuxvideo
resBaja = '';
for rIdx = 1:numel(resBajaCandidatas)
    cand = resBajaCandidatas{rIdx};
    try
        hp_cam('resolution', cand);
        cTest = webcam(1);
        imgTest = snapshot(cTest); %#ok<NASGU>
        clear cTest
        imaqreset;
        dTest = imaqhwinfo('linuxvideo');
        vTest = videoinput('linuxvideo', dTest.DeviceInfo(1).DeviceID, dTest.DeviceInfo(1).DefaultFormat);
        vTest.ReturnedColorSpace = 'rgb';
        fTest = getsnapshot(vTest); %#ok<NASGU>
        delete(vTest);
        clear vTest
        resBaja = cand;
        break;
    catch err
        fprintf('Resolucion %s no disponible/estable (%s), probando siguiente...\n', cand, err.message);
        clear cTest vTest
    end
end

if isempty(resBaja)
    error('ParteB_rendimiento:noLowRes', 'No se pudo inicializar ni 160x120 ni 320x240.');
end

resoluciones = {resBaja, resAlta};
resData = struct();

for r = 1:numel(resoluciones)
    resActual = resoluciones{r};
    fprintf('\n====================================================\n');
    fprintf('Midiendo rendimiento en resolucion: %s\n', resActual);
    fprintf('====================================================\n');

    hp_cam('resolution', resActual);

    % 1) snapshot (webcam)
    cam = webcam(1);
    snapshot(cam); % warm-up
    tic;
    for k = 1:N
        img = snapshot(cam); %#ok<NASGU>
    end
    fpsWeb = N / toc;
    fprintf('snapshot (webcam):          %6.2f FPS (N=%d)\n', fpsWeb, N);
    clear cam

    % Preparar videoinput
    imaqreset;
    dev   = imaqhwinfo('linuxvideo');
    devID = dev.DeviceInfo(1).DeviceID;
    fmt   = dev.DeviceInfo(1).DefaultFormat;

    vid = videoinput('linuxvideo', devID, fmt);
    vid.ReturnedColorSpace = 'rgb';

    % 2) getsnapshot simple (sin iniciar)
    tOne = tic;
    img = getsnapshot(vid); %#ok<NASGU>
    dtOne = toc(tOne);
    if dtOne > 0.5
        nSimple = 25;
        obsSimple = sprintf('N=%d por latencia apertura/cierre (~%.2f s/frame)', nSimple, dtOne);
    else
        nSimple = N;
        obsSimple = sprintf('Abre y cierra flujo en cada foto (N=%d)', nSimple);
    end
    tic;
    for k = 1:nSimple
        img = getsnapshot(vid); %#ok<NASGU>
    end
    fps1 = nSimple / toc;
    fprintf('getsnapshot simple:         %6.2f FPS (%s)\n', fps1, obsSimple);

    % 3) getsnapshot con disparo manual (flujo abierto)
    triggerconfig(vid, 'manual');
    start(vid);
    getsnapshot(vid); % warm-up
    tic;
    for k = 1:N
        img = getsnapshot(vid); %#ok<NASGU>
    end
    fps2 = N / toc;
    stop(vid);
    fprintf('getsnapshot manual:         %6.2f FPS (N=%d)\n', fps2, N);

    % 4) Flujo continuo con marcas de tiempo
    triggerconfig(vid, 'immediate');
    vid.FramesPerTrigger = N;
    start(vid);
    wait(vid, 30);
    [frames, t] = getdata(vid); %#ok<ASGLU>
    dt = diff(t);
    fps3 = 1 / mean(dt);
    flucMs = std(dt) * 1000;
    fprintf('Flujo continuo (getdata):   %6.2f FPS (fluctuacion %.2f ms, N=%d)\n', fps3, flucMs, N);

    delete(vid);
    clear vid

    resData(r).resolucion = resActual;
    resData(r).fpsWeb     = fpsWeb;
    resData(r).fps1       = fps1;
    resData(r).obsSimple  = obsSimple;
    resData(r).fps2       = fps2;
    resData(r).fps3       = fps3;
    resData(r).flucMs     = flucMs;
end

%% Prueba experimental Pregunta 7: FramesPerTrigger = Inf sin llamar a getdata
fprintf('\n=== Prueba de memoria (Pregunta 7: FramesPerTrigger=Inf sin getdata) ===\n');
vidMem = videoinput('linuxvideo', devID, fmt);
vidMem.ReturnedColorSpace = 'rgb';
triggerconfig(vidMem, 'immediate');
vidMem.FramesPerTrigger = Inf;
start(vidMem);
pause(3);
nAcum = vidMem.FramesAvailable;
resWh = sscanf(resAlta, '%dx%d');
mbAcum = double(nAcum) * double(resWh(1)) * double(resWh(2)) * 3 / 1e6;
stop(vidMem);
flushdata(vidMem);
delete(vidMem);
clear vidMem
fprintf('Tras 3.0 s sin getdata en %s: %d fotogramas acumulados (~%.1f MB en RAM)\n', ...
    resAlta, nAcum, mbAcum);

%% Construir y guardar tabla comparativa final
Metodo = { ...
    'snapshot (webcam)'; ...
    'getsnapshot simple'; ...
    'getsnapshot con disparo manual'; ...
    'Flujo continuo (getdata)'};

FPS_Baja_Res = round([resData(1).fpsWeb; resData(1).fps1; resData(1).fps2; resData(1).fps3], 2);
FPS_Alta_Res = round([resData(2).fpsWeb; resData(2).fps1; resData(2).fps2; resData(2).fps3], 2);
Resolucion_Baja = repmat({resData(1).resolucion}, 4, 1);
Resolucion_Alta = repmat({resData(2).resolucion}, 4, 1);
Fluctuacion_Baja_ms = [NaN; NaN; NaN; round(resData(1).flucMs, 2)];
Fluctuacion_Alta_ms = [NaN; NaN; NaN; round(resData(2).flucMs, 2)];
Observaciones = { ...
    sprintf('Captura individual por llamada (N=%d)', N); ...
    sprintf('Baja: %s | Alta: %s', resData(1).obsSimple, resData(2).obsSimple); ...
    sprintf('Flujo ya iniciado en memoria (N=%d)', N); ...
    sprintf('Fluctuacion baja=%.2f ms, alta=%.2f ms', resData(1).flucMs, resData(2).flucMs)};

T = table(Metodo, Resolucion_Baja, FPS_Baja_Res, Resolucion_Alta, FPS_Alta_Res, ...
    Fluctuacion_Baja_ms, Fluctuacion_Alta_ms, Observaciones);

csvPath = fullfile(datosDir, 'tabla_fps_parte2B.csv');
writetable(T, csvPath);
fprintf('\n=== Tabla resumen Parte 2B (Actividad C) ===\n');
disp(T);
fprintf('Guardada en: %s\n', csvPath);

% Guardar tambien detalle de prueba de memoria
Tmem = table({resAlta}, 3.0, nAcum, round(mbAcum, 2), ...
    'VariableNames', {'Resolucion', 'Duracion_s', 'FramesAvailable', 'MemoriaEstimada_MB'});
writetable(Tmem, fullfile(datosDir, 'memoria_frames_parte2B.csv'));

function restoreDefaultResolution()
    try
        if ~strcmp(hp_cam('get_resolution'), '1280x720')
            hp_cam('resolution', '1280x720');
        end
    catch
    end
end
