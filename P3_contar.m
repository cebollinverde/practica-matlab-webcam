% P3_contar.m
% Problema 3: Contar objetos de un color elegido (ej. rojo) sobre hoja blanca.
% Compara saturacion baja, media y alta, y verifica el conteo en 3 fotos distintas.
clc; clear; close all;

baseDir     = fileparts(mfilename('fullpath'));
fotosDir    = fullfile(baseDir, 'fotos');
graficosDir = fullfile(baseDir, 'graficos');
datosDir    = fullfile(baseDir, 'datos');
if ~exist(fotosDir, 'dir'),    mkdir(fotosDir);    end
if ~exist(graficosDir, 'dir'), mkdir(graficosDir); end
if ~exist(datosDir, 'dir'),    mkdir(datosDir);    end

cleanupObj = onCleanup(@() hp_cam('reset'));

fprintf('=== PROBLEMA 3: Contar objetos de un color (HSV) ===\n');
colorObj = lower(strtrim(input('Color a contar (rojo / azul / verde / amarillo) [Enter = rojo]: ', 's')));
if isempty(colorObj)
    colorObj = 'rojo';
end
assert(any(strcmp(colorObj, {'rojo', 'azul', 'verde', 'amarillo'})), ...
    'Color no soportado. Elige rojo, azul, verde o amarillo.');

nRealTxt = strtrim(input(sprintf('Cantidad real de tapas de color %s [Enter = 3]: ', colorObj), 's'));
if isempty(nRealTxt)
    nReal = 3;
else
    nReal = round(str2double(nRealTxt));
    assert(~isnan(nReal) && nReal >= 0, 'La cantidad real debe ser un entero >= 0.');
end

if ~strcmp(hp_cam('get_resolution'), '1280x720')
    hp_cam('resolution', '1280x720');
end

% Fijar exposicion manual para evitar deriva automatica entre fotos
hp_cam('set', 'auto_exposure', 1);
hp_cam('set', 'Exposure', 150);
hp_cam('set', 'Brightness', 0);

cam = webcam(1);
preview(cam);
input('Coloca las tapas sobre la hoja blanca y presiona Enter para iniciar...', 's');
closePreview(cam);

%% Parte A: Comparacion con saturacion baja, media y alta
satVals = [15, 64, 100];
satRes  = struct();

fprintf('\n=== Parte A: Comparacion de saturacion (%s) ===\n', colorObj);
figure('Name', 'P3 - Comparacion de saturacion', 'Position', [90 90 1150 620]);
for k = 1:numel(satVals)
    hp_cam('set', 'Saturation', satVals(k));
    pause(1.0);
    snapshot(cam);
    img = snapshot(cam);

    [mask, cc, stats] = segmentarColor(img, colorObj);
    satRes(k).sat    = satVals(k);
    satRes(k).conteo = cc.NumObjects;
    satRes(k).ok     = (cc.NumObjects == nReal);

    fprintf('Saturation = %3d -> Detectados = %d (real = %d)\n', satVals(k), cc.NumObjects, nReal);

    subplot(2, 3, k);
    imshow(img);
    dibujarCajas(stats);
    title(sprintf('Sat=%d | Conteo=%d', satVals(k), cc.NumObjects));

    subplot(2, 3, k + 3);
    imshow(mask);
    title(sprintf('Mascara %s (Sat=%d)', colorObj, satVals(k)));
end
drawnow;
saveas(gcf, fullfile(graficosDir, 'P3_saturacion_comparacion.png'));

% Elegir saturacion recomendada (la mas alta entre las que acertaron, o 80 si ninguna/empate en media-alta)
idxOk = find([satRes.ok]);
if any(satVals(idxOk) == 64)
    satOpt = 80;
elseif ~isempty(idxOk)
    satOpt = satVals(idxOk(end));
else
    satOpt = 80;
end
fprintf('\nUsando Saturation = %d para la verificacion en 3 fotos.\n', satOpt);
hp_cam('set', 'Saturation', satOpt);
pause(0.8);

%% Parte B: Verificacion en 3 fotos distintas moviendo las tapas
nFotos   = 3;
verifRes = struct();

figure('Name', 'P3 - Verificacion 3 fotos', 'Position', [100 100 1200 620]);
for f = 1:nFotos
    preview(cam);
    input(sprintf('Foto %d/%d: mueve las tapas de lugar y presiona Enter...', f, nFotos), 's');
    closePreview(cam);
    snapshot(cam);
    img = snapshot(cam);

    imwrite(img, fullfile(fotosDir, sprintf('P3_foto_%d.png', f)));
    [mask, cc, stats] = segmentarColor(img, colorObj);

    verifRes(f).foto   = f;
    verifRes(f).conteo = cc.NumObjects;
    verifRes(f).ok     = (cc.NumObjects == nReal);

    fprintf('Foto %d/%d -> Objetos %s detectados: %d (real = %d)\n', ...
        f, nFotos, colorObj, cc.NumObjects, nReal);

    subplot(2, 3, f);
    imshow(img);
    dibujarCajas(stats);
    title(sprintf('Foto %d | Detectados: %d/%d', f, cc.NumObjects, nReal));

    subplot(2, 3, f + 3);
    imshow(mask);
    title(sprintf('Mascara Foto %d', f));
end
drawnow;
saveas(gcf, fullfile(graficosDir, 'P3_verificacion_3fotos.png'));
clear cam

%% Guardar tabla resumen en CSV
Prueba        = {'Saturacion_15'; 'Saturacion_64'; 'Saturacion_100'; ...
                 'Verificacion_Foto1'; 'Verificacion_Foto2'; 'Verificacion_Foto3'};
Saturation    = [satVals(:); repmat(satOpt, nFotos, 1)];
Color         = repmat({colorObj}, 6, 1);
Conteo_Real   = repmat(nReal, 6, 1);
Conteo_Camara = [[satRes.conteo]'; [verifRes.conteo]'];
Coincide      = [[satRes.ok]'; [verifRes.ok]'];

T = table(Prueba, Color, Saturation, Conteo_Real, Conteo_Camara, Coincide);
csvPath = fullfile(datosDir, 'P3_conteo.csv');
writetable(T, csvPath);

fprintf('\n=== Resumen Problema 3 ===\n');
disp(T);
fprintf('Cumple verificacion (3/3 fotos exactas): %d\n', all([verifRes.ok]));

clear cleanupObj

function [mask, cc, stats] = segmentarColor(img, colorObj)
    hsv = rgb2hsv(img);
    H = hsv(:, :, 1);
    S = hsv(:, :, 2);
    V = hsv(:, :, 3);

    switch colorObj
        case 'rojo'
            mask = (H < 0.05 | H > 0.95) & S > 0.40 & V > 0.20;
        case 'amarillo'
            mask = (H >= 0.10 & H <= 0.20) & S > 0.35 & V > 0.25;
        case 'verde'
            mask = (H >= 0.24 & H <= 0.46) & S > 0.30 & V > 0.18;
        case 'azul'
            mask = (H >= 0.52 & H <= 0.72) & S > 0.35 & V > 0.18;
    end

    mask = imfill(mask, 'holes');
    mask = imclose(mask, strel('disk', 3));
    mask = bwareaopen(mask, 300);

    cc = bwconncomp(mask);
    stats = regionprops(cc, 'BoundingBox', 'Centroid', 'Area');
end

function dibujarCajas(stats)
    hold on;
    for i = 1:numel(stats)
        rectangle('Position', stats(i).BoundingBox, 'EdgeColor', 'g', 'LineWidth', 2);
        text(stats(i).Centroid(1), stats(i).Centroid(2), sprintf('#%d', i), ...
            'Color', 'yellow', 'FontWeight', 'bold', 'FontSize', 12, ...
            'HorizontalAlignment', 'center');
    end
    hold off;
end
