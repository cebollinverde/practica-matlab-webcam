% P1_medir.m
% Problema 1: Medir el diametro de una moneda con la camara calibrando con una regla
% en alta resolucion (1280x720) y baja resolucion (160x120), y comparar el error.
clc; clear; close all;

baseDir     = fileparts(mfilename('fullpath'));
fotosDir    = fullfile(baseDir, 'fotos');
graficosDir = fullfile(baseDir, 'graficos');
datosDir    = fullfile(baseDir, 'datos');
if ~exist(fotosDir, 'dir'),    mkdir(fotosDir);    end
if ~exist(graficosDir, 'dir'), mkdir(graficosDir); end
if ~exist(datosDir, 'dir'),    mkdir(datosDir);    end

%% Parametros configurables
DIST_REGLA_MM = 100;
RES_ALTA      = '1280x720';
RES_BAJA      = '160x120';  % Cambiar a '320x240' si en 160x120 no se distinguen las marcas

cleanupObj = onCleanup(@() restaurarCamara());

fprintf('=== PROBLEMA 1: Medicion de objetos con la camara ===\n');
fprintf('Nota hardware: la camara del HP no expone control Focus (foco fijo).\n');
fprintf('Manten la camara fija a distancia constante durante toda la medicion.\n\n');

diamTxt = strtrim(input('Diametro real de la moneda medido con regla en mm [Enter = 27.0]: ', 's'));
if isempty(diamTxt)
    diamRealMm = 27.0;
else
    diamRealMm = str2double(diamTxt);
    assert(~isnan(diamRealMm) && diamRealMm > 0, 'El diametro real debe ser un numero positivo.');
end

resoluciones = {RES_ALTA, RES_BAJA};
etiquetas    = {'alta', 'baja'};
resultados   = struct();

for r = 1:numel(resoluciones)
    res = resoluciones{r};
    tag = etiquetas{r};

    fprintf('\n----------------------------------------------------\n');
    fprintf('Midiendo en resolucion %s (%s)\n', res, tag);
    fprintf('----------------------------------------------------\n');

    hp_cam('resolution', res);
    cam = webcam(1);

    % 1) Calibracion con regla
    preview(cam);
    input('Coloca la REGLA sobre la hoja blanca y presiona Enter para capturar...', 's');
    closePreview(cam);
    snapshot(cam); % descarta fotograma previo en buffer
    imgRegla = snapshot(cam);
    imwrite(imgRegla, fullfile(fotosDir, sprintf('P1_regla_%s.png', tag)));

    figCal = figure('Name', sprintf('Calibracion %s', res));
    imshow(imgRegla);
    title(sprintf('Marca 0 mm y %d mm de la regla (%s)', DIST_REGLA_MM, res));
    [x, y] = ginput(2);
    close(figCal);
    px_por_mm = hypot(diff(x), diff(y)) / DIST_REGLA_MM;
    fprintf('Calibracion (%s): %.3f px/mm\n', res, px_por_mm);

    % 2) Captura y medicion de la moneda
    preview(cam);
    input('Retira la regla, coloca la MONEDA sobre la hoja blanca y presiona Enter...', 's');
    closePreview(cam);
    snapshot(cam);
    imgMoneda = snapshot(cam);
    imwrite(imgMoneda, fullfile(fotosDir, sprintf('P1_moneda_%s.png', tag)));
    clear cam

    g = rgb2gray(imgMoneda);
    bw = imfill(~imbinarize(g), 'holes');
    minArea = max(20, round(500 * numel(g) / (1280 * 720)));
    bw = bwareaopen(bw, minArea);

    % Fallback con umbral adaptativo si la binaria global quedo vacia
    if ~any(bw(:))
        fprintf('Aviso: imbinarize global no detecto objeto; aplicando umbral adaptativo...\n');
        bw = imfill(~imbinarize(g, 'adaptive', 'ForegroundPolarity', 'dark', 'Sensitivity', 0.45), 'holes');
        bw = bwareaopen(bw, minArea);
    end

    s = regionprops(bw, 'EquivDiameter', 'Area', 'Centroid', 'BoundingBox');
    assert(~isempty(s), 'No se detecto la moneda en resolucion %s. Mejora el contraste del fondo.', res);

    % Descartar regiones que ocupen > 80% de la imagen (posible borde completo)
    areas = [s.Area];
    validIdx = find(areas < 0.80 * numel(g));
    if isempty(validIdx)
        validIdx = 1:numel(s);
    end
    [~, relIdx] = max(areas(validIdx));
    idxBest = validIdx(relIdx);

    diamPx = s(idxBest).EquivDiameter;
    diamMm = diamPx / px_por_mm;
    errPct = abs(diamMm - diamRealMm) / diamRealMm * 100;

    fprintf('Moneda (%s): EquivDiameter = %.2f px -> %.2f mm | Real = %.2f mm | Error = %.2f%%\n', ...
        res, diamPx, diamMm, diamRealMm, errPct);

    resultados(r).res       = res;
    resultados(r).tag       = tag;
    resultados(r).px_por_mm = px_por_mm;
    resultados(r).diamMm    = diamMm;
    resultados(r).errPct    = errPct;
    resultados(r).cumple    = errPct < 5.0;
    resultados(r).imgMoneda = imgMoneda;
    resultados(r).bw        = bw;
    resultados(r).centro    = s(idxBest).Centroid;
    resultados(r).radioPx   = diamPx / 2;
end

%% Figura comparativa alta vs baja resolucion
figure('Name', 'P1 - Comparacion de resoluciones', 'Position', [100 100 1100 720]);
for r = 1:numel(resultados)
    subplot(2, 2, (r - 1) * 2 + 1);
    imshow(resultados(r).imgMoneda); hold on;
    viscircles(resultados(r).centro, resultados(r).radioPx, 'EdgeColor', 'g', 'LineWidth', 1.5);
    hold off;
    title(sprintf('%s: %.2f mm (error %.2f%%)', ...
        resultados(r).res, resultados(r).diamMm, resultados(r).errPct));

    subplot(2, 2, (r - 1) * 2 + 2);
    imshow(resultados(r).bw);
    title(sprintf('Mascara binaria (%s, %.2f px/mm)', resultados(r).res, resultados(r).px_por_mm));
end
drawnow;
saveas(gcf, fullfile(graficosDir, 'P1_comparacion_resoluciones.png'));

%% Guardar tabla de resultados
Resolucion         = {resultados.res}';
Px_por_mm          = round([resultados.px_por_mm]', 3);
Diametro_Real_mm   = repmat(diamRealMm, numel(resultados), 1);
Diametro_Camara_mm = round([resultados.diamMm]', 2);
Error_Porc         = round([resultados.errPct]', 2);
Cumple_Meta_5pct   = [resultados.cumple]';

T = table(Resolucion, Px_por_mm, Diametro_Real_mm, Diametro_Camara_mm, Error_Porc, Cumple_Meta_5pct);
writetable(T, fullfile(datosDir, 'P1_medicion.csv'));
fprintf('\n=== Resumen Problema 1 ===\n');
disp(T);
fprintf('Grafico guardado en: %s\n', fullfile(graficosDir, 'P1_comparacion_resoluciones.png'));

clear cleanupObj

function restaurarCamara()
    try
        if ~strcmp(hp_cam('get_resolution'), '1280x720')
            hp_cam('resolution', '1280x720');
        end
    catch
    end
    try
        hp_cam('reset');
    catch
    end
end
