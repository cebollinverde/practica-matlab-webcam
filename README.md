# Práctica MATLAB: Adquisición y procesamiento de imágenes con webcam

Repositorio grupal de respaldo y coordinación para la **Entrega 1 (Práctica 1) — Electivo II** (100 puntos).

> Si vas a ejecutar los **Problemas 1 al 5**, revisa la guía paso a paso en [`GUIA_PROBLEMAS.md`](./GUIA_PROBLEMAS.md).

---

## Estado general según la rúbrica (100 pts)

| Criterio | Puntaje | Estado actual | Responsable sugerido |
|---|---:|---|---|
| **Parte 1 y 2**: código funcional, tabla de rangos y gráficos | 20 | Mayormente listo (falta anotar salida Ej. 1.1/1.2 y preguntas Parte 1) | Todo el grupo |
| **Parte 2B**: actividades A–C, tabla FPS y desarrollo posterior (`ParteB_alarma.m`) | 20 | Completo y verificado (falta comparar latencia vs `P5_alarma.m`) | Todo el grupo |
| **Problemas 1–5**: código + verificación física + foto del montaje | 40 | Scripts programados y validados con `checkcode`; falta correr los 5 experimentos | Por repartir |
| **Análisis**: respuestas Parte 2B (8 preguntas) + reflexión (5 preguntas) | 10 | Pendiente de redactar con datos finales | Por repartir |
| **Presentación**: informe PDF ordenado, fotos y código comentado | 10 | Pendiente | Por repartir |

---

## Checklist de avance (para ir tickeando en grupo)

En GitHub pueden marcar/desmarcar estas casillas directamente editando este `README.md` o desde un Pull Request / commit.

### Parte 1 y Parte 2 (20 pts)
- [x] `Practica1_basico.m` ejecutado y captura guardada en `fotos/captura_01.png`
- [x] `Parte2_parametros.m` ejecutado (Ej. 2.1 y 2.2)
- [x] Gráficos de barrido generados: `graficos/barrido_brightness.png`, `graficos/barrido_contrast.png`, `graficos/barrido_exposure.png`
- [x] Tabla completa de rangos de la cámara física del HP guardada en `datos/rangos_parametros.csv`
- [ ] Registrar salida de consola exacta de Ej. 1.1 / 1.2 (tamaño de imagen y FPS con `imshow`) y responder las preguntas de Parte 1 (`uint8`, rango `0–255` y propiedades listadas por `cam`)

### Parte 2B: `webcam` vs `videoinput` (20 pts)
- [x] `ParteB_explorar.m` ejecutado (Actividades A y B: comparación de propiedades y `propinfo`)
- [x] `ParteB_rendimiento.m` ejecutado en baja (`160x120`) y alta (`1280x720`) resolución (`datos/tabla_fps_parte2B.csv`)
- [x] Prueba experimental de memoria (`FramesPerTrigger = Inf` sin `getdata`): `91` fotogramas / `~251.6 MB` en `3 s` (`datos/memoria_frames_parte2B.csv`)
- [x] `ParteB_alarma.m` ejecutado durante `60 s` con **10/10 encendidos** detectados (`registro_luz.csv` y `datos/registro_luz.csv`)
- [ ] Comparar tiempo de detección entre `ParteB_alarma.m` (callback) y `P5_alarma.m` (bucle `while`) una vez ejecutado el Problema 5

### Parte 3: Problemas 1 a 5 (40 pts — 8 pts cada uno)

#### Problema 1 — Medir objetos con la cámara (`P1_medir.m`)
- [x] Script programado y verificado sin advertencias (`checkcode`)
- [ ] Experimento ejecutado en `1280x720` y `160x120` con regla + moneda (meta: error `< 5 %` en alta resolución, resultado en `datos/P1_medicion.csv`)
- [ ] Foto del montaje casero tomada con celular y guardada en `fotos/`

#### Problema 2 — Corregir el color con hoja blanca (`P2_color.m`)
- [x] Script programado y verificado sin advertencias (`checkcode`)
- [ ] Corrida con **luz cálida** + corrida con **luz natural de día** (meta: `R/B` y `G/B` en `[0.95, 1.05]`, `WhiteBalance` cálido menor en K que luz natural)
- [ ] Foto del montaje casero tomada con celular y guardada en `fotos/`

#### Problema 3 — Contar objetos de un color (`P3_contar.m`)
- [x] Script programado y verificado sin advertencias (`checkcode`)
- [ ] Experimento ejecutado con tapas/lápices (comparación saturación baja/media/alta + **3/3 fotos exactas** moviendo objetos, resultado en `datos/P3_conteo.csv`)
- [ ] Foto del montaje casero tomada con celular y guardada en `fotos/`

#### Problema 4 — Congelar el movimiento (`P4_congelar.m`)
- [x] Script programado y verificado sin advertencias (`checkcode`)
- [ ] Experimento ejecutado con 4 exposiciones + compensación con `Gain = 128` y `Brightness = 48` (tabla en `datos/P4_movimiento.csv`)
- [ ] Foto del montaje casero tomada con celular y guardada en `fotos/`

#### Problema 5 — Alarma de luz (`P5_alarma.m`)
- [x] Script programado y verificado sin advertencias (`checkcode`)
- [ ] Prueba de `30 s` en **modo manual (5/5 encendidos)** vs **modo automático** (gráfico en `graficos/P5_manual_vs_auto.png` y tablas en `datos/`)
- [ ] Foto del montaje casero tomada con celular y guardada en `fotos/`

### Análisis y Preguntas (10 pts)
- [ ] Responder las **8 preguntas de la Parte 2B** (usando las mediciones reales de `datos/`)
- [ ] Responder las **5 preguntas de reflexión** (al final de la guía PDF)

### Presentación e Informe PDF (10 pts)
- [ ] Redactar y compilar el **informe breve (PDF)** con tablas, gráficos, fotos de montaje y comparaciones de verificación
- [ ] Verificar orden, comentarios y legibilidad de todos los scripts `.m`
- [ ] Revisar paquete completo de entrega (PDF + scripts `.m` + `registro_luz.csv` + evidencias)

---

## Resultados ya medidos (listos para el informe)

### Parte 2: Barridos de parámetros (`Parte2_parametros.m`)
Controles físicos reales en cámara HP (`/dev/video0`): `brightness` `[-64, 64]`, `contrast` `[0, 100]`, `saturation` `[0, 100]`, `sharpness` `[0, 100]`, `exposure_time_absolute` `[10, 3000]` (0.1 ms), `white_balance_temperature` `[2800, 6500]` K, `gain` `[0, 128]`. Sin control de `Focus` (foco fijo).

| Parámetro barrido | Valores probados | Métrica medida |
|---|---|---|
| **Brightness** | `-64, -32, 0, 32, 64` | Intensidad media: `61.4 → 83.4 → 110.8 → 140.3 → 167.3` |
| **Contrast** | `0, 25, 50, 75, 100` | Desviación estándar (`std2`): `36.0 → 51.8 → 69.8 → 94.0 → 102.0` |
| **Exposure (manual)** | `20, 60, 150, 400, 1000` | Media: `12.8 → 34.6 → 71.7 → 131.7 → 143.0` \| Saturados (`>= 250`): `0.10% → 0.15% → 0.21% → 6.58% → 11.04%` |

Gráficos generados: `graficos/barrido_brightness.png`, `graficos/barrido_contrast.png`, `graficos/barrido_exposure.png`.

### Parte 2B: Comparación de rendimiento (`datos/tabla_fps_parte2B.csv`)

| Método | FPS (`160x120`) | FPS (`1280x720`) | Fluctuación / Observaciones |
|---|---:|---:|---|
| `snapshot (webcam)` | 30.02 | 29.89 | Captura individual (`N = 100`) |
| `getsnapshot simple` | 29.89 | 97.91 | En `1280x720` el bucle leyó frames del buffer de `v4l2loopback` sin cierre físico USB |
| `getsnapshot con disparo manual` | 29.99 | 30.09 | Flujo ya iniciado en memoria (`N = 100`) |
| `Flujo continuo (getdata)` | 30.04 | 30.22 | Fluctuación: `4.63 ms` (`160x120`) / `5.39 ms` (`1280x720`) |

- **Prueba de memoria (`FramesPerTrigger = Inf` sin `getdata`):** en `3.0 s` a `1280x720` se acumularon **91 fotogramas** (`~251.6 MB` en RAM).
- **Alarma por eventos (`ParteB_alarma.m`):** en `60 s` procesó **1801 fotogramas**, cola máxima de `1` fotograma y detectó **10/10 encendidos** (`registro_luz.csv`).

---

## Estructura del repositorio

```text
practica_1/
├── README.md                  Resumen, resultados medidos y checklist del grupo
├── GUIA_PROBLEMAS.md          Explicación paso a paso de los Problemas 1–5
├── Practica1_basico.m         Parte 1 (Ej. 1.1 captura inicial y Ej. 1.2 FPS)
├── Parte2_parametros.m        Parte 2 (Ej. 2.1 rangos y Ej. 2.2 barridos)
├── ParteB_explorar.m          Parte 2B (Actividades A y B: webcam vs videoinput)
├── ParteB_rendimiento.m       Parte 2B (Actividad C: FPS baja/alta res + prueba memoria)
├── ParteB_alarma.m            Parte 2B (Desarrollo posterior: alarma con FramesAcquiredFcn)
├── P1_medir.m                 Problema 1: medición de moneda calibrando con regla
├── P2_color.m                 Problema 2: calibración de WhiteBalance con hoja blanca
├── P3_contar.m                Problema 3: conteo de objetos por color en HSV
├── P4_congelar.m              Problema 4: congelar movimiento (Exposure, Gain, Brightness)
├── P5_alarma.m                Problema 5: alarma con webcam (manual vs automático)
├── registro_luz.csv           Registro oficial de 10 eventos de ParteB_alarma.m
├── hp_cam.m                   Helper MATLAB para controlar parámetros y resolución vía SSH/v4l2-ctl
├── hp_stream.sh               Script para reiniciar el stream MJPEG->YUYV desde el HP
├── matlab_hp.sh               Lanzador de MATLAB con shim GStreamer/sysinfo para Linux
├── fix_gst_v4l2.c             Código fuente del shim local (se compila a libfix_gst_v4l2.so)
├── datos/                     Tablas CSV generadas por cada script
├── fotos/                     Capturas y fotos de respaldo/montaje
└── graficos/                  Gráficos comparativos PNG
```

---

## Cómo ejecutar y colaborar en grupo

### En el equipo con cámara HP (`/dev/video0` → `/dev/video10`)
1. Si vas a usar `videoinput('linuxvideo', ...)` en Arch/Manjaro con GStreamer 1.28+, compila el shim una sola vez y abre MATLAB con `./matlab_hp.sh`:
   ```bash
   gcc -shared -fPIC -O2 -o libfix_gst_v4l2.so fix_gst_v4l2.c
   ./matlab_hp.sh
   ```
2. Para los scripts de Parte 3 (`P1_medir` a `P5_alarma`), en MATLAB ejecuta:
   ```matlab
   cd('/ruta/a/practica_1')
   P1_medir   % o P2_color, P3_contar, P4_congelar, P5_alarma
   ```

### Si un compañero prueba desde Windows o macOS con webcam propia
- `Practica1_basico.m`, `Parte2_parametros.m` y los scripts `P1`–`P5` usan aquí `hp_cam(...)` porque la cámara física está en otro equipo (`hp`) vía `v4l2loopback` (`/dev/video10`).
- Si se corre en Windows/macOS con cámara conectada directamente, las llamadas a `hp_cam('set', ...)` se reemplazan por propiedades directas del objeto `cam` (ej. `cam.ExposureMode = 'manual'; cam.Exposure = -6;`) y en `ParteB_*` se cambia `'linuxvideo'` por `'winvideo'` o `'macvideo'`.
- Para **dividirse el trabajo rápido**, lo más práctico es que quien tiene el montaje con la cámara ejecute los Problemas 1–5 (o se repartan por videollamada/en persona) y el resto del grupo avance con las respuestas de análisis (Parte 2B y reflexión) y la redacción del informe PDF usando los CSV y PNG de este repo.
