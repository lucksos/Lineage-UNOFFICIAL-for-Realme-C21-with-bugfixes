#!/system/bin/sh
# Brilho minimo extra: quando o sistema grava o menor valor que a barra de brilho alcanca,
# troca por um valor ainda menor. Subiu a barra, o sistema grava outro valor e nada e alterado.
# Depende da escala cheia da luz de fundo (opcao "backlight scale" do Phh Treble Settings).

EXTRA=4                                   # valor gravado no lugar do piso (ajuste aqui)
NODE=/sys/class/leds/lcd-backlight/brightness
MAXF=/sys/class/leds/lcd-backlight/max_brightness
BB=/data/adb/magisk/busybox

until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 2; done

[ -w "$NODE" ] && [ -r "$MAXF" ] && [ -x "$BB" ] || exit 0
read -r MAX < "$MAXF"
PISO=$((MAX / 255))                       # o que o degrau 1 da barra vira na escala do painel
[ "$PISO" -gt "$EXTRA" ] || exit 0        # sem escala cheia nao ha o que fazer

# Um unico processo: le os avisos de gravacao e compara o valor, sem criar processos por evento.
"$BB" inotifyd - "$NODE:w" | while read -r _; do
  read -r v < "$NODE"
  [ "$v" = "$PISO" ] && echo "$EXTRA" > "$NODE"
done
