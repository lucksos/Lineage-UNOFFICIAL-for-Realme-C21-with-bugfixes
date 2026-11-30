#!/system/bin/sh
# Compila por completo (ART "speed") todos os apps instalados pelo usuario que ainda nao estao assim.
OUT=/data/local/tmp/compilar_apps.txt
{
  echo "# $(date)"
  for P in $(pm list packages -3 | sed 's/package://'); do
    ST=$(dumpsys package dexopt | grep -A3 "\[$P\]" | grep -o 'status=[a-z-]*' | head -1)
    if [ "$ST" = "status=speed" ]; then echo "$P: ja estava em speed"; continue; fi
    T0=$(date +%s)
    R=$(cmd package compile -m speed -f $P 2>&1 | tail -1)
    echo "$P: $ST -> $(dumpsys package dexopt | grep -A3 "\[$P\]" | grep -o 'status=[a-z-]*' | head -1) ($R, $(( $(date +%s) - T0 )) s)"
  done
  echo "# fim $(date)  temp cpu=$(cat /sys/class/thermal/thermal_zone1/temp)"
} > $OUT 2>&1
