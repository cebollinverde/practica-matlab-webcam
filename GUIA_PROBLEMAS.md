# Guía rápida: Problemas 1 al 5 (Parte 3)

Cada problema tiene un criterio de verificación físico. Recuerda sacar **una foto con el celular del montaje casero** de cada problema y guardarla en `fotos/` para incluirla en el informe PDF.

---

## Problema 1 — Medir una moneda con la cámara (`P1_medir.m`)
- **Materiales:** hoja blanca, regla, una moneda y soporte firme para dejar la cámara fija apuntando hacia abajo a distancia constante.
- **Antes de correrlo:** mide el diámetro real de tu moneda con la regla (en mm).
- **Pasos al ejecutar `P1_medir`:**
  1. Ingresa el diámetro real en mm cuando lo pida.
  2. Con vista en vivo en `1280x720`, coloca la **regla** sobre la hoja blanca y presiona `Enter`.
  3. Haz **2 clics** exactos sobre la foto: en la marca `0 cm` y en la marca `10 cm` (`100 mm`).
  4. Retira la regla, pon la **moneda** sobre la hoja blanca sin mover la cámara y presiona `Enter`.
  5. El script cambia automáticamente a `160x120` y repite regla → 2 clics → moneda. *(Si en `160x120` no se distinguen las marcas, cambia `RES_BAJA = '320x240'` al inicio de `P1_medir.m`.)*
- **Verificación:** error `< 5 %` en alta resolución (`datos/P1_medicion.csv` y `graficos/P1_comparacion_resoluciones.png`).

---

## Problema 2 — Corregir el color con hoja blanca (`P2_color.m`)
- **Materiales:** hoja blanca, lámpara/linterna de luz cálida y luz natural de día.
- **Pasos al ejecutar `P2_color`:**
  1. **Corrida 1 (luz cálida):** ilumina la hoja blanca con luz cálida llenando el centro de la imagen, escribe `calida` y presiona `Enter`. El script ajusta exposición sin saturar (`<= 245`) y barre 8 valores de `WhiteBalance` (`2800–6500 K`).
  2. **Corrida 2 (luz natural):** repite el proceso junto a una ventana con luz de día escribiendo `natural`.
- **Verificación:** `R/B` y `G/B` entre `0.95` y `1.05`; el `WhiteBalance` óptimo con luz cálida debe ser más bajo (en K) que con luz natural (`datos/P2_wb_*.csv` y `graficos/P2_wb_*.png`).

---

## Problema 3 — Contar objetos de un color (`P3_contar.m`)
- **Materiales:** hoja blanca y entre 5 y 10 tapas de botella o lápices de colores (varios del color elegido, separados entre sí).
- **Pasos al ejecutar `P3_contar`:**
  1. Ingresa el color (`rojo`, `azul`, `verde` o `amarillo`) y la cantidad real de tapas de ese color.
  2. Encuadra las tapas sobre la hoja y presiona `Enter`. El script compara `Saturation = 15, 64, 100`.
  3. Luego te pide mover las tapas de posición **3 veces** (`Foto 1`, `Foto 2`, `Foto 3`) para verificar el conteo.
- **Verificación:** el conteo coincide exactamente con el conteo manual en las 3 fotos (`datos/P3_conteo.csv` y `graficos/P3_verificacion_3fotos.png`).

---

## Problema 4 — Congelar el movimiento (`P4_congelar.m`)
- **Materiales:** mano agitándose frente a la cámara o lápiz cayendo, con buena iluminación.
- **Pasos al ejecutar `P4_congelar`:**
  1. El script prueba 4 exposiciones (`600, 250, 80, 25` en unidades de `0.1 ms`), luego `Exp = 25` con `Gain = 128` y finalmente `Exp = 25` con `Brightness = 48`.
  2. En cada paso, empieza a mover la mano/lápiz frente a la cámara y presiona `Enter` mientras está en movimiento para capturar 5 fotos consecutivas.
- **Verificación:** tabla en `datos/P4_movimiento.csv` donde la nitidez (varianza del Laplaciano) aumenta al acortar la exposición, y comparación de ruido al subir `Gain` vs `Brightness` (`graficos/P4_congelar_movimiento.png`).

---

## Problema 5 — Alarma de luz con `webcam`: manual vs automático (`P5_alarma.m`)
- **Materiales:** lámpara o linterna (igual que en `ParteB_alarma.m`).
- **Pasos al ejecutar `P5_alarma`:**
  1. Deja la luz **apagada** y presiona `Enter` para calibrar; luego **enciéndela** y presiona `Enter`.
  2. **Prueba 1 (Modo manual, `30 s`):** apaga la luz, presiona `Enter` y enciende/apaga la luz exactamente **5 veces** en `30 s`.
  3. **Prueba 2 (Modo automático, `30 s`):** presiona `Enter` y repite exactamente **5 encendidos y apagados** en `30 s` con `auto_exposure = 3`.
- **Verificación:** `5/5` encendidos detectados en modo manual y contraste con lo ocurrido en modo automático (`graficos/P5_manual_vs_auto.png` y `datos/P5_alarma_resumen.csv`).
