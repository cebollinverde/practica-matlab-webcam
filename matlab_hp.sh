#!/usr/bin/env bash
DIR="$(cd "$(dirname "$0")" && pwd)"
LINK="$HOME/.local/lib/libfix_gst_v4l2.so"
mkdir -p "$HOME/.local/lib"
ln -sf "$DIR/libfix_gst_v4l2.so" "$LINK"
exec env LD_PRELOAD="$LINK${LD_PRELOAD:+:$LD_PRELOAD}" matlab "$@"
