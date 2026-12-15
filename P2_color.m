% P2_color.m
% Problema 2: Corregir el color con una hoja blanca barriendo WhiteBalance
% (2800-6500 K) con exposicion manual sin saturacion y comparando luz calida vs natural.
clc; clear; close all;

baseDir     = fileparts(mfilename('fullpath'));
fotosDir    = fullfile(baseDir, 'fotos');
graficosDir = fullfile(baseDir, 'graficos');
datosDir    = fullfile(baseDir, 'datos');
if ~exist(fotosDir, 'dir'),    mkdir(fotosDir);    end
if ~exist(graficosDir, 'dir'), mkdir(graficosDir); end
if ~exist(datosDir, 'dir'),    mkdir(datosDir);    end

cleanupObj = onCleanup(@() hp_cam('reset'));

fprintf('=== PROBLEMA 2: Correccion de color (WhiteBalance) con hoja blanca ===\n');
escenaRaw = strtrim(input('Tipo de luz para esta corrida (ej. calida / natural) [Enter = calida]: ', 's'));
if isempty(escenaRaw)
    escenaRaw = 'calida';
end
escena = regexprep(lower(escenaRaw), '[^a-z0-9_-]', '_');

if ~strcmp(hp_cam('get_resolution'), '1280x720')
    hp_cam('resolution', '1280x720');
end

cam = webcam(1);
preview(cam);
input('Encuadra la hoja blanca llenando el centro de la imagen y presiona Enter...', 's');
closePreview(cam);

%% Fijar controles manuales y ajustar exposicion sin saturar ningun canal (> 245)
hp_cam('set', 'auto_exposure', 1);
hp_cam('set', 'white_balance_automatic', 0);
hp_cam('set', 'Brightness', 0);
hp_cam('set', 'Saturation', 64);

expVal = 150;
fprintf('\nCalibrando exposicion manual sin saturacion (max canal <= 245 en ROI)...\n');
for iter = 1:8
    hp_cam('set', 'Exposure', expVal);
    pause(0.8);
    snapshot(cam);
    imgTmp = snapshot(cam);
    roiTmp = extraerRoiCentro(imgTmp);
    maxCh  = double(max(roiTmp(:)));
    medCh  = mean(roiTmp(:));
    fprintf('  Iter %d: Exposure=%d -> max=%g, media=%.1f\n', iter, expVal, maxCh, medCh);

    if maxCh > 245 && expVal > 10
        expVal = max(10, round(expVal * 0.65));
    elseif medCh < 60 && expVal < 1000
        expVal = min(1000, round(expVal * 1.6));
    else
        break;
    end
end
fprintf('Exposicion manual fijada en %d (max RGB en ROI = %g).\n', expVal, maxCh);

%% Barrido de WhiteBalance en 8 valores (2800 a 6500 K, paso 10)
wbVals = [2800, 3200, 3600, 4100, 4600, 5200, 5800, 6500];
nWb    = numel(wbVals);

R_med  = zeros(nWb, 1);
G_med  = zeros(nWb, 1);
B_med  = zeros(nWb, 1);
RB_rat = zeros(nWb, 1);
GB_rat = zeros(nWb, 1);
maxROI = zeros(nWb, 1);
imgs   = cell(nWb, 1);

fprintf('\n=== Barrido de WhiteBalance (%s) ===\n', escena);
for k = 1:nWb
    hp_cam('set', 'WhiteBalance', wbVals(k));
    pause(1.0);
    snapshot(cam); % descarta buffer anterior
    img = snapshot(cam);
    imgs{k} = img;

    roi = extraerRoiCentro(img);
    R_med(k)  = mean2(roi(:, :, 1));
    G_med(k)  = mean2(roi(:, :, 2));
    B_med(k)  = mean2(roi(:, :, 3));
    RB_rat(k) = R_med(k) / max(B_med(k), 1e-6);
    GB_rat(k) = G_med(k) / max(B_med(k), 1e-6);
    maxROI(k) = double(max(roi(:)));

    fprintf('WB = %4d K | R=%5.1f G=%5.1f B=%5.1f | R/B=%.3f G/B=%.3f | max=%g\n', ...
        wbVals(k), R_med(k), G_med(k), B_med(k), RB_rat(k), GB_rat(k), maxROI(k));
end

%% Determinar optimo por minimo |R/B - 1| e interpolacion lineal
[~, idxBest] = min(abs(RB_rat - 1.0));
wbOpt = wbVals(idxBest);
imgOpt = imgs{idxBest};
rbOpt  = RB_rat(idxBest);
gbOpt  = GB_rat(idxBest);

% Interpolacion lineal si R/B cruza 1.0
wbInterp = wbOpt;
crossIdx = find((RB_rat(1:end-1) - 1) .* (RB_rat(2:end) - 1) <= 0, 1);
if ~isempty(crossIdx)
    r1 = RB_rat(crossIdx);
    r2 = RB_rat(crossIdx + 1);
    if abs(r2 - r1) > 1e-6
        wRaw = wbVals(crossIdx) + (1.0 - r1) * (wbVals(crossIdx + 1) - wbVals(crossIdx)) / (r2 - r1);
        wbInterp = min(6500, max(2800, 10 * round(wRaw / 10)));
    end
end

if wbInterp ~= wbOpt
    fprintf('\nProbando valor interpolado WB = %d K (cruce R/B = 1)...\n', wbInterp);
    hp_cam('set', 'WhiteBalance', wbInterp);
    pause(1.0);
    snapshot(cam);
    imgInt = snapshot(cam);
    roiInt = extraerRoiCentro(imgInt);
    rbInt  = mean2(roiInt(:, :, 1)) / max(mean2(roiInt(:, :, 3)), 1e-6);
    gbInt  = mean2(roiInt(:, :, 2)) / max(mean2(roiInt(:, :, 3)), 1e-6);
    fprintf('WB interp = %4d K | R/B=%.3f G/B=%.3f\n', wbInterp, rbInt, gbInt);
    if abs(rbInt - 1.0) <= abs(rbOpt - 1.0)
        wbOpt  = wbInterp;
        imgOpt = imgInt;
        rbOpt  = rbInt;
        gbOpt  = gbInt;
    end
end

clear cam

%% Guardar foto optima, grafico y tabla CSV
fotoPath = fullfile(fotosDir, sprintf('P2_hoja_%s_optimo.png', escena));
imwrite(imgOpt, fotoPath);

figure('Name', sprintf('P2 - WhiteBalance (%s)', escena), 'Position', [80 80 1200 760]);
for k = 1:nWb
    subplot(3, 4, k);
    imshow(imgs{k});
    title(sprintf('%d K | R/B=%.2f', wbVals(k), RB_rat(k)));
end

subplot(3, 4, 9:12);
hold on;
patch([wbVals(1) wbVals(end) wbVals(end) wbVals(1)], [0.95 0.95 1.05 1.05], ...
    [0.85 0.95 0.85], 'EdgeColor', 'none', 'FaceAlpha', 0.45, 'DisplayName', 'Meta [0.95, 1.05]');
plot(wbVals, RB_rat, 'ro-', 'LineWidth', 1.6, 'DisplayName', 'R/B');
plot(wbVals, GB_rat, 'gs-', 'LineWidth', 1.6, 'DisplayName', 'G/B');
xline(wbOpt, 'b--', 'LineWidth', 1.4, 'DisplayName', sprintf('Optimo %d K', wbOpt));
yline(1.0, 'k:', 'HandleVisibility', 'off');
hold off;
grid on;
xlabel('WhiteBalance (K)');
ylabel('Relacion de canales');
title(sprintf('Escena "%s" | Exp=%d | WB optimo=%d K (R/B=%.3f, G/B=%.3f)', ...
    escena, expVal, wbOpt, rbOpt, gbOpt));
legend('Location', 'best');
drawnow;
grafPath = fullfile(graficosDir, sprintf('P2_wb_%s.png', escena));
saveas(gcf, grafPath);

WhiteBalance_K = wbVals(:);
Exposicion     = repmat(expVal, nWb, 1);
R              = round(R_med, 2);
G              = round(G_med, 2);
B              = round(B_med, 2);
Relacion_RB    = round(RB_rat, 3);
Relacion_GB    = round(GB_rat, 3);
Max_Canal_ROI  = maxROI;

T = table(WhiteBalance_K, Exposicion, R, G, B, Relacion_RB, Relacion_GB, Max_Canal_ROI);
csvPath = fullfile(datosDir, sprintf('P2_wb_%s.csv', escena));
writetable(T, csvPath);

cumple = (rbOpt >= 0.95 && rbOpt <= 1.05) && (gbOpt >= 0.95 && gbOpt <= 1.05);
fprintf('\n=== Resumen Problema 2 (%s) ===\n', escena);
fprintf('WB optimo: %d K | R/B = %.3f | G/B = %.3f | Cumple [0.95, 1.05]: %d\n', ...
    wbOpt, rbOpt, gbOpt, cumple);
fprintf('Foto optima : %s\nGrafico     : %s\nCSV         : %s\n', fotoPath, grafPath, csvPath);

clear cleanupObj

function roi = extraerRoiCentro(img)
    r1 = max(1, round(size(img, 1) * 0.4));
    r2 = min(size(img, 1), round(size(img, 1) * 0.6));
    c1 = max(1, round(size(img, 2) * 0.4));
    c2 = min(size(img, 2), round(size(img, 2) * 0.6));
    roi = img(r1:r2, c1:c2, :);
end
