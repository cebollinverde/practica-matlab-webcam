% P5_alarma.m
% Problema 5: Detector de luz con webcam (bucle while de 30 s) en modo manual vs automatico.
% Calibra el umbral midiendo luz apagada y encendida, y compara 5 encendidos en ambos modos.
clc; clear; close all;

baseDir     = fileparts(mfilename('fullpath'));
fotosDir    = fullfile(baseDir, 'fotos');
graficosDir = fullfile(baseDir, 'graficos');
datosDir    = fullfile(baseDir, 'datos');
if ~exist(fotosDir, 'dir'),    mkdir(fotosDir);    end
if ~exist(graficosDir, 'dir'), mkdir(graficosDir); end
if ~exist(datosDir, 'dir'),    mkdir(datosDir);    end

cleanupObj = onCleanup(@() hp_cam('reset'));

DURACION_S = 30;
HISTERESIS = 3;
EXP_MANUAL = 150;
BRI_MANUAL = 0;

if ~strcmp(hp_cam('get_resolution'), '1280x720')
    hp_cam('resolution', '1280x720');
end

fprintf('=== PROBLEMA 5: Alarma de luz (webcam: Manual vs Automatico) ===\n');

% Fijar exposicion y brillo en manual antes de calibrar
hp_cam('set', 'auto_exposure', 1);
hp_cam('set', 'Exposure', EXP_MANUAL);
hp_cam('set', 'Brightness', BRI_MANUAL);
pause(1.0);

cam = webcam(1);

%% Calibracion de umbral con luz apagada y encendida
input('Apaga la luz (estado basal) y presiona Enter para calibrar...', 's');
[mOff, imgOff] = medirMedia(cam, 5);
imwrite(imgOff, fullfile(fotosDir, 'P5_luz_apagada.png'));

input('Enciende la luz (o apunta la linterna) y presiona Enter para calibrar...', 's');
[mOn, imgOn] = medirMedia(cam, 5);
imwrite(imgOn, fullfile(fotosDir, 'P5_luz_encendida.png'));

umbral = round((mOff + mOn) / 2);
fprintf('\nCalibracion: Apagada = %.2f | Encendida = %.2f | Umbral intermedio = %d\n', ...
    mOff, mOn, umbral);
if mOn <= mOff + 10
    warning('P5_alarma:bajoContraste', ...
        'Diferencia pequena entre luz apagada y encendida (%.1f). Verifica iluminacion.', mOn - mOff);
end

%% Prueba 1: Modo MANUAL (30 s, 5 encendidos y apagados)
input('\nApaga la luz. En modo MANUAL, enciende y apaga 5 veces en 30 s. Presiona Enter para iniciar...', 's');
resMan = correrAlarmaWebcam(cam, 'Manual', umbral, HISTERESIS, DURACION_S);

%% Prueba 2: Modo AUTOMATICO (30 s, 5 encendidos y apagados)
fprintf('\nCambiando camara del HP a modo AUTOMATICO (auto_exposure=3)...\n');
hp_cam('reset');
pause(1.5);
input('Apaga la luz. Repite 5 encendidos/apagados en 30 s en modo AUTOMATICO. Presiona Enter para iniciar...', 's');
resAuto = correrAlarmaWebcam(cam, 'Automatico', umbral, HISTERESIS, DURACION_S);

clear cam

%% Grafico comparativo Manual vs Automatico
figure('Name', 'P5 - Alarma de luz: Manual vs Automatico', 'Position', [100 100 1100 650]);

subplot(2, 1, 1);
graficarSerie(resMan, umbral, 'Modo MANUAL (auto\_exposure=1, Exp=150, Bri=0)');

subplot(2, 1, 2);
graficarSerie(resAuto, umbral, 'Modo AUTOMATICO (auto\_exposure=3)');

drawnow;
grafPath = fullfile(graficosDir, 'P5_manual_vs_auto.png');
saveas(gcf, grafPath);

%% Guardar tablas resumen y series de tiempo
Modo              = {'Manual'; 'Automatico'};
Detecciones       = [resMan.nDetecciones; resAuto.nDetecciones];
Meta_Esperada     = [5; 5];
FPS_Bucle         = round([resMan.fps; resAuto.fps], 2);
Media_Min         = round([min(resMan.m); min(resAuto.m)], 2);
Media_Max         = round([max(resMan.m); max(resAuto.m)], 2);
Umbral_Usado      = [umbral; umbral];
Calib_Apagada     = round([mOff; mOff], 2);
Calib_Encendida   = round([mOn; mOn], 2);

T = table(Modo, Detecciones, Meta_Esperada, FPS_Bucle, ...
    Media_Min, Media_Max, Umbral_Usado, Calib_Apagada, Calib_Encendida);
writetable(T, fullfile(datosDir, 'P5_alarma_resumen.csv'));

nM = numel(resMan.t);
nA = numel(resAuto.t);
Modo_Serie = [repmat({'Manual'}, nM, 1); repmat({'Automatico'}, nA, 1)];
Tiempo_s   = round([resMan.t(:); resAuto.t(:)], 3);
Media      = round([resMan.m(:); resAuto.m(:)], 2);
Tserie     = table(Modo_Serie, Tiempo_s, Media);
writetable(Tserie, fullfile(datosDir, 'P5_series_tiempo.csv'));

fprintf('\n=== Resumen Problema 5 ===\n');
disp(T);
fprintf('Grafico guardado en: %s\n', grafPath);

clear cleanupObj

function [mediaVal, imgRef] = medirMedia(cam, n)
    snapshot(cam);
    vals = zeros(n, 1);
    for k = 1:n
        img = snapshot(cam);
        vals(k) = mean2(rgb2gray(img));
        if k == n
            imgRef = img;
        end
        pause(0.1);
    end
    mediaVal = mean(vals);
end

function res = correrAlarmaWebcam(cam, modoTag, umbral, histeresis, duracionS)
    fprintf('\n--- Ejecutando deteccion (%s) durante %d s (umbral=%d) ---\n', ...
        modoTag, duracionS, umbral);
    estado  = false;
    tVec    = [];
    mVec    = [];
    evT     = [];
    evM     = [];
    ultLog  = -1;

    t0 = tic;
    while toc(t0) < duracionS
        tNow = toc(t0);
        m = mean2(rgb2gray(snapshot(cam)));
        tVec(end+1) = tNow; %#ok<AGROW>
        mVec(end+1) = m;    %#ok<AGROW>

        if m > umbral && ~estado
            beep;
            estado = true;
            evT(end+1) = tNow; %#ok<AGROW>
            evM(end+1) = m;    %#ok<AGROW>
            fprintf('[%s t=%5.2fs] Media=%6.2f -> LUZ ENCENDIDA (#%d)\n', ...
                modoTag, tNow, m, numel(evT));
            ultLog = tNow;
        elseif m <= (umbral - histeresis) && estado
            estado = false;
            fprintf('[%s t=%5.2fs] Media=%6.2f -> luz apagada\n', modoTag, tNow, m);
            ultLog = tNow;
        elseif ultLog < 0 || (tNow - ultLog) >= 1.0
            fprintf('[%s t=%5.2fs] Media=%6.2f\n', modoTag, tNow, m);
            ultLog = tNow;
        end
    end

    res.modo          = modoTag;
    res.t             = tVec;
    res.m             = mVec;
    res.evT           = evT;
    res.evM           = evM;
    res.nDetecciones  = numel(evT);
    res.fps           = numel(tVec) / max(tVec(end), eps);

    fprintf('Fin %s: %d detecciones | %d frames (%.1f FPS promedio)\n', ...
        modoTag, res.nDetecciones, numel(tVec), res.fps);
end

function graficarSerie(res, umbral, titulo)
    plot(res.t, res.m, 'b-', 'LineWidth', 1.2, 'DisplayName', 'Intensidad media'); hold on;
    yline(umbral, 'r--', 'LineWidth', 1.2, 'DisplayName', sprintf('Umbral = %d', umbral));
    if ~isempty(res.evT)
        plot(res.evT, res.evM, 'go', 'MarkerFaceColor', 'g', 'MarkerSize', 7, ...
            'DisplayName', sprintf('Encendidos (%d)', res.nDetecciones));
    end
    hold off;
    grid on;
    xlabel('Tiempo (s)');
    ylabel('Intensidad media (0-255)');
    title(sprintf('%s | Detectados: %d/5', titulo, res.nDetecciones));
    legend('Location', 'best');
end
