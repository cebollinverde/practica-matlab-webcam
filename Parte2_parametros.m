% Parte2_parametros.m
% Parte 2: Exploracion de rangos (Ej. 2.1) y barridos de Brillo, Contraste y Exposicion (Ej. 2.2)
clc; clear; close all;

baseDir = fileparts(mfilename('fullpath'));
graficosDir = fullfile(baseDir, 'graficos');
if ~exist(graficosDir, 'dir'), mkdir(graficosDir); end

% Helper para modificar controles fisicos de la webcam en el HP via SSH
setCtrl = @(expr) system(sprintf('ssh hp "v4l2-ctl -d /dev/video0 -c %s"', expr));

cam = webcam(1);

%% Ejercicio 2.1 - Explorar propiedades expuestas por el objeto webcam
fprintf('=== EJERCICIO 2.1: Propiedades en objeto webcam (%s) ===\n', cam.Name);
props = {'Brightness','Contrast','Saturation','Sharpness','Exposure','WhiteBalance','Focus','Gain'};
for i = 1:numel(props)
    p = props{i};
    if isprop(cam, p)
        try
            cam.(p) = 1e6; % valor imposible a proposito para ver rango
        catch err
            fprintf('%-13s actual = %g | %s\n', p, cam.(p), err.message);
        end
    else
        fprintf('%-13s NO disponible en objeto webcam (controlado via v4l2-ctl en HP)\n', p);
    end
end

fprintf('\n=== Controles fisicos reales en HP (/dev/video0) ===\n');
system('ssh hp "v4l2-ctl -d /dev/video0 --list-ctrls"');

%% Ejercicio 2.2a - Barrido de Brightness (-64 a 64)
fprintf('\n=== Barrido de Brightness ===\n');
val_b = linspace(-64, 64, 5);
media_b = zeros(size(val_b));
figure('Name', 'Barrido Brightness', 'Position', [100 100 1100 550]);
for k = 1:numel(val_b)
    setCtrl(sprintf('brightness=%d', round(val_b(k))));
    pause(1.2);
    snapshot(cam); % descarta fotograma previo en buffer
    g = rgb2gray(snapshot(cam));
    media_b(k) = mean2(g);
    subplot(2,3,k); imshow(g); title(sprintf('B = %d (media=%.1f)', round(val_b(k)), media_b(k)));
    fprintf('Brightness = %3d -> Intensidad media = %.1f\n', round(val_b(k)), media_b(k));
end
subplot(2,3,6); plot(val_b, media_b, 'o-', 'LineWidth', 1.5);
xlabel('Brightness'); ylabel('Intensidad media (0-255)'); title('Brightness vs Intensidad'); grid on;
drawnow;
saveas(gcf, fullfile(graficosDir, 'barrido_brightness.png'));
setCtrl('brightness=0'); % restaurar defecto

%% Ejercicio 2.2b - Barrido de Contrast (0 a 100)
fprintf('\n=== Barrido de Contrast ===\n');
val_c = linspace(0, 100, 5);
std_c = zeros(size(val_c));
figure('Name', 'Barrido Contrast', 'Position', [120 120 1100 550]);
for k = 1:numel(val_c)
    setCtrl(sprintf('contrast=%d', round(val_c(k))));
    pause(1.2);
    snapshot(cam);
    g = rgb2gray(snapshot(cam));
    std_c(k) = std2(g);
    subplot(2,3,k); imshow(g); title(sprintf('C = %d (std=%.1f)', round(val_c(k)), std_c(k)));
    fprintf('Contrast   = %3d -> Desviacion estandar (std2) = %.1f\n', round(val_c(k)), std_c(k));
end
subplot(2,3,6); plot(val_c, std_c, 's-', 'LineWidth', 1.5);
xlabel('Contrast'); ylabel('Desviacion estandar (std2)'); title('Contrast vs std2'); grid on;
drawnow;
saveas(gcf, fullfile(graficosDir, 'barrido_contrast.png'));
setCtrl('contrast=50'); % restaurar defecto

%% Ejercicio 2.2c - Barrido de Exposure (modo manual: auto_exposure=1)
fprintf('\n=== Barrido de Exposure (manual) ===\n');
setCtrl('auto_exposure=1'); % 1 = Manual Mode en V4L2
val_e = [20, 60, 150, 400, 1000]; % unidades de 0.1 ms (2 ms a 100 ms)
media_e = zeros(size(val_e));
sat_e = zeros(size(val_e));
figure('Name', 'Barrido Exposure', 'Position', [140 140 1100 550]);
for k = 1:numel(val_e)
    setCtrl(sprintf('exposure_time_absolute=%d', val_e(k)));
    pause(1.5);
    snapshot(cam);
    g = rgb2gray(snapshot(cam));
    media_e(k) = mean2(g);
    sat_e(k) = mean(g(:) >= 250) * 100;
    subplot(2,3,k); imshow(g);
    title(sprintf('Exp=%d (m=%.0f, sat=%.1f%%)', val_e(k), media_e(k), sat_e(k)));
    fprintf('Exposure   = %4d -> Media = %.1f | Saturados (>=250) = %.2f%%\n', ...
        val_e(k), media_e(k), sat_e(k));
end
subplot(2,3,6);
yyaxis left;  plot(val_e, media_e, 'o-', 'LineWidth', 1.5); ylabel('Intensidad media (0-255)');
yyaxis right; plot(val_e, sat_e, 'd--', 'LineWidth', 1.5);  ylabel('Pixeles saturados (%)');
xlabel('exposure\_time\_absolute (0.1 ms)'); title('Exposure vs Intensidad y Saturacion'); grid on;
drawnow;
saveas(gcf, fullfile(graficosDir, 'barrido_exposure.png'));

% Restaurar camara a valores por defecto y liberar
setCtrl('auto_exposure=3');
clear cam
fprintf('\nListo: guardados barrido_brightness.png, barrido_contrast.png y barrido_exposure.png\n');