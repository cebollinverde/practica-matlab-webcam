#!/usr/bin/env bash
set -u
unset LD_LIBRARY_PATH
unset LD_PRELOAD

if [ "$#" -lt 2 ]; then
    echo "Uso: $0 <WIDTH> <HEIGHT> [FPS]" >&2
    exit 2
fi

W="$1"
H="$2"
FPS="${3:-30}"
HOST="hp"
DEV="/dev/video10"

if [ ! -e "$DEV" ]; then
    echo "No existe $DEV: falta cargar v4l2loopback" >&2
    exit 1
fi

# Verificar si el flujo actual ya coincide en resolucion y tiene productor ffmpeg activo
if pgrep -f "ffmpeg.*${DEV}" >/dev/null 2>&1; then
    cur_fmt=$(v4l2-ctl -d "$DEV" --get-fmt-video 2>/dev/null || true)
    if echo "$cur_fmt" | grep -Eq "Width/Height[[:space:]]*:[[:space:]]*${W}/${H}$"; then
        exit 0
    fi
fi

# Detener productores previos hacia /dev/video10 y en HP
pkill -f '/home/cebollinverde/.local/bin/hp-camera' 2>/dev/null || true
pkill -f "ffmpeg.*${DEV}" 2>/dev/null || true
ssh -o BatchMode=yes -o ConnectTimeout=5 "$HOST" "pkill -f 'ffmpeg.*/dev/video0'" >/dev/null 2>&1 || true
sleep 0.8

# Configurar formato de salida en v4l2loopback
if ! v4l2-ctl -d "$DEV" --set-fmt-video-out=width="$W",height="$H",pixelformat=YUYV >/dev/null 2>&1; then
    echo "Error al configurar formato ${W}x${H} en $DEV" >&2
    exit 1
fi

# Lanzar pipeline completamente desacoplado sin descriptores abiertos
setsid bash -c "ssh -o BatchMode=yes -o ServerAliveInterval=5 -o ServerAliveCountMax=3 '${HOST}' 'ffmpeg -loglevel error -f v4l2 -input_format mjpeg -video_size ${W}x${H} -framerate ${FPS} -i /dev/video0 -c copy -f matroska -' | ffmpeg -loglevel error -fflags nobuffer -flags low_delay -i - -pix_fmt yuyv422 -f v4l2 '${DEV}'" </dev/null >/dev/null 2>&1 &

# Esperar hasta 10 s a que v4l2loopback tome el formato nuevo
ok=0
for _ in $(seq 1 50); do
    cur_fmt=$(v4l2-ctl -d "$DEV" --get-fmt-video 2>/dev/null || true)
    if echo "$cur_fmt" | grep -Eq "Width/Height[[:space:]]*:[[:space:]]*${W}/${H}$" && pgrep -f "ffmpeg.*${DEV}" >/dev/null 2>&1; then
        ok=1
        break
    fi
    sleep 0.2
done

if [ "$ok" -ne 1 ]; then
    echo "Timeout esperando stream ${W}x${H} en $DEV" >&2
    exit 1
fi

# Estabilizar primeros fotogramas
sleep 1.5
exit 0
