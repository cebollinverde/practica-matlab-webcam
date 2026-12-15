% Practica1_basico.m
% Parte 1: Conexion, primera captura (Ej. 1.1) y medicion de FPS (Ej. 1.2)
clc; clear; close all;

baseDir = fileparts(mfilename('fullpath'));
fotosDir = fullfile(baseDir, 'fotos');
if ~exist(fotosDir, 'dir'), mkdir(fotosDir); end

%% Ejercicio 1.1 - Primera captura
lista = webcamlist                 % Muestra camaras conectadas
cam = webcam(1)                    % Sin ';' para listar las propiedades
disp('Resoluciones disponibles:');
disp(cam.AvailableResolutions);

preview(cam);                      % Vista en vivo
pause(3);                          % 3 segundos para encuadrar
img = snapshot(cam);               % Captura fotograma RGB (uint8)
closePreview(cam);

figure('Name', 'Ejercicio 1.1');
imshow(img);
title(sprintf('Mi primera captura (%s)', cam.Resolution));
imwrite(img, fullfile(fotosDir, 'captura_01.png'));    % Respaldo para el informe

fprintf('Resolucion activa: %s\n', cam.Resolution);
fprintf('Tamano de matriz : %d x %d x %d\n', size(img));
fprintf('Clase de datos   : %s (rango: %d a %d)\n', ...
    class(img), intmin(class(img)), intmax(class(img)));

%% Ejercicio 1.2 - Captura en bucle (video simple y FPS reales)
N = 50;
figure('Name', 'Ejercicio 1.2 - Video simple');
tic;
for k = 1:N
    frame = snapshot(cam);
    imshow(frame);
    drawnow;
end
fps = N / toc;
fprintf('FPS medidos (%s, con imshow): %.1f FPS\n', cam.Resolution, fps);

clear cam                          % Liberar camara