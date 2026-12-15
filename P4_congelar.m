% P4_congelar.m
% Problema 4: Congelar el movimiento con exposicion corta y evaluar la compensacion
% de oscuridad con Gain y Brightness (comparando nitidez, intensidad y ruido).
clc; clear; close all;

baseDir     = fileparts(mfilename('fullpath'));
fotosDir    = fullfile(baseDir, 'fotos');
graficosDir = fullfile(baseDir, 'graficos');
datosDir    = fullfile(baseDir, 'datos');
if ~exist(fotosDir, 'dir'),    mkdir(fotosDir);    end
if ~exist(graficosDir, 'dir'), mkdir(graficosDir); end
if ~exist(datosDir, 'dir'),    mkdir(datosDir);    end

cleanupObj = onCleanup(@() hp_cam('reset'));

if ~strcmp(hp_cam('get_resolution'), '1280x720')
    hp_cam('resolution', '1280x720');
end

fprintf('=== PROBLEMA 4: Congelar el movimiento ===\n');
fprintf('Para cada condicion, agita la mano o deja caer un lapiz frente a la camara.\n\n');

hp_cam('set', 'auto_exposure', 1);
hp_cam('set', 'Brightness', 0);
hp_cam('set', 'Gain', 64);

cam = webcam(1);
nitidezFn = @(g) var(double(reshape(imfilter(double(g), fspecial('laplacian')), [], 1)));
nFotos = 5;

%% Barrido de 4 valores de Exposure (de larga a corta, en unidades de 0.1 ms)
expVals = [600, 250, 80, 25];
casos = struct();

for k = 1:numel(expVals)
    expV = expVals(k);
    etiqueta = sprintf('Exp_%d', expV);
    fotoName = sprintf('P4_exp_%d.png', expV);
    msg = sprintf('[%d/%d] Exposure=%d (%.1f ms): empieza a mover la mano/lapiz y presiona Enter...', ...
        k, numel(expVals), expV, expV * 0.1);
    casos(k) = ejecutarSerie(cam, etiqueta, expV, 64, 0, nFotos, nitidezFn, ...
        fullfile(fotosDir, fotoName), msg);
end

%% Compensacion de oscuridad con Gain alto (Gain=128) en exposicion corta (25)
idxGain = numel(casos) + 1;
casos(idxGain) = ejecutarSerie(cam, 'Exp_25_Gain_128', 25, 128, 0, nFotos, nitidezFn, ...
    fullfile(fotosDir, 'P4_exp_25_gain128.png'), ...
    'Compensacion con Gain=128 (Exp=25): mueve la mano/lapiz y presiona Enter...');

%% Comparacion con Brightness alto (Gain=64, Brightness=48) en exposicion corta (25)
idxBri = numel(casos) + 1;
casos(idxBri) = ejecutarSerie(cam, 'Exp_25_Bright_48', 25, 64, 48, nFotos, nitidezFn, ...
    fullfile(fotosDir, 'P4_exp_25_bright48.png'), ...
    'Comparacion con Brightness=48 (Exp=25, Gain=64): mueve la mano/lapiz y presiona Enter...');

clear cam

%% Grafico resumen (fotos representativas + curva Exposure vs Nitidez/Intensidad)
figure('Name', 'P4 - Congelar el movimiento', 'Position', [70 70 1250 760]);
for k = 1:numel(casos)
    subplot(2, 4, k);
    imshow(casos(k).imgRep);
    title(sprintf('%s\nNit=%.0f | Int=%.1f', ...
        strrep(casos(k).etiqueta, '_', ' '), casos(k).nitidezMed, casos(k).intMed));
end

subplot(2, 4, 7:8);
expPlot  = [casos(1:4).exp];
nitPlot  = [casos(1:4).nitidezMed];
intPlot  = [casos(1:4).intMed];
yyaxis left;  plot(expPlot, nitPlot, 'bo-', 'LineWidth', 1.6); ylabel('Nitidez (Var Laplaciano)');
yyaxis right; plot(expPlot, intPlot, 'rs--', 'LineWidth', 1.6); ylabel('Intensidad media (0-255)');
set(gca, 'XDir', 'reverse');
xlabel('exposure\_time\_absolute (0.1 ms, izq=larga -> der=corta)');
title('Efecto de acortar Exposure en nitidez e intensidad');
grid on;
drawnow;
saveas(gcf, fullfile(graficosDir, 'P4_congelar_movimiento.png'));

%% Guardar tabla CSV
Condicion         = {casos.etiqueta}';
Exposure_01ms     = [casos.exp]';
Gain              = [casos.gain]';
Brightness        = [casos.bright]';
Nitidez_Promedio  = round([casos.nitidezMed]', 1);
Intensidad_Media  = round([casos.intMed]', 2);
Ruido_Fondo_Std2  = round([casos.ruidoMed]', 2);

T = table(Condicion, Exposure_01ms, Gain, Brightness, ...
    Nitidez_Promedio, Intensidad_Media, Ruido_Fondo_Std2);
csvPath = fullfile(datosDir, 'P4_movimiento.csv');
writetable(T, csvPath);

fprintf('\n=== Resumen Problema 4 ===\n');
disp(T);
fprintf('Grafico guardado en: %s\n', fullfile(graficosDir, 'P4_congelar_movimiento.png'));

clear cleanupObj

function res = ejecutarSerie(cam, etiqueta, expVal, gainVal, brightVal, nFotos, nitidezFn, fotoPath, promptMsg)
    hp_cam('set', 'Exposure', expVal);
    hp_cam('set', 'Gain', gainVal);
    hp_cam('set', 'Brightness', brightVal);
    pause(1.0);
    snapshot(cam);

    input(promptMsg, 's');

    nitArr   = zeros(nFotos, 1);
    intArr   = zeros(nFotos, 1);
    ruidoArr = zeros(nFotos, 1);
    imgs     = cell(nFotos, 1);

    for j = 1:nFotos
        img = snapshot(cam);
        g   = rgb2gray(img);
        imgs{j}     = img;
        nitArr(j)   = nitidezFn(g);
        intArr(j)   = mean2(g);
        ruidoArr(j) = estimarRuidoFondo(g);
        if j < nFotos
            pause(0.15);
        end
    end

    [~, iBest] = max(nitArr);
    imwrite(imgs{iBest}, fotoPath);

    res.etiqueta   = etiqueta;
    res.exp        = expVal;
    res.gain       = gainVal;
    res.bright     = brightVal;
    res.nitidezMed = mean(nitArr);
    res.intMed     = mean(intArr);
    res.ruidoMed   = mean(ruidoArr);
    res.imgRep     = imgs{iBest};

    fprintf('%-18s | Exp=%3d Gain=%3d Bri=%2d -> Nitidez=%.1f | Intensidad=%.1f | Ruido(std2)=%.2f\n', ...
        etiqueta, expVal, gainVal, brightVal, res.nitidezMed, res.intMed, res.ruidoMed);
end

function r = estimarRuidoFondo(g)
    % Estima ruido usando la desviacion estandar del cuadrante de esquina mas uniforme
    [h, w] = size(g);
    ph = max(20, round(h * 0.12));
    pw = max(20, round(w * 0.12));
    parches = { ...
        g(1:ph, 1:pw), ...
        g(1:ph, w-pw+1:w), ...
        g(h-ph+1:h, 1:pw), ...
        g(h-ph+1:h, w-pw+1:w)};
    stds = cellfun(@(p) std2(double(p)), parches);
    r = min(stds);
end
