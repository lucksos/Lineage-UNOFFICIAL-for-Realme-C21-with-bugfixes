#!/system/bin/sh
# Rolagem roteirizada num app, com coordenadas calculadas a partir da tela atual e orientacao registrada.
# Uso: rolagem_app.sh <pacote> "<sequencia de valores>" [espera_s] [variavel]
#   variavel = toque  -> cada valor liga/desliga o modo jogo do painel (padrao)
#   variavel = uclamp -> cada valor e o piso de carga do app em primeiro plano (0-100)
#   variavel = gpu    -> cada valor e o indice do piso da GPU (0=680 1=500 2=400 MHz)
#   5o argumento: lista (padrao, ida e volta iguais) ou feed (desce 3 telas antes e a volta e mais curta,
#   para nunca chegar ao topo e disparar o puxar-para-atualizar)
PKG=$1; SEQ=${2:-"0 1 0 1"}; WAIT=${3:-3}; VAR=${4:-toque}; MODO=${5:-lista}
EAS=/proc/perfmgr/boost_ctrl/eas_ctrl
P0=/sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq
P4=/sys/devices/system/cpu/cpufreq/policy4/scaling_cur_freq
dims() {
  S=$(dumpsys window displays 2>/dev/null | grep -o 'cur=[0-9]*x[0-9]*' | head -1); S=${S#cur=}
  W=${S%x*}; H=${S#*x}
  ROT=$(dumpsys window displays 2>/dev/null | grep -o 'mCurrentRotation=[A-Z_0-9]*' | head -1); ROT=${ROT#mCurrentRotation=}
}
cpustat() { head -1 /proc/stat | awk '{print $2+$3+$4+$7+$8, $5, $6}'; }
med() { sort -n | awk '{a[NR]=$1} END {if (NR) printf "%d", a[int((NR+1)/2)]/1000; else printf "-"}'; }
run() {
  case "$VAR" in uclamp) echo $1 > $EAS/perf_ta_uclamp_min;; gpu) echo $1 > /sys/kernel/ged/hal/custom_boost_gpu_freq;; *) echo $1 > /proc/touchpanel/game_switch_enable;; esac
  am force-stop $PKG; sleep 1
  # Nao usar "monkey" para abrir o app: ele altera a rotacao da tela.
  settings put system accelerometer_rotation 0; settings put system user_rotation 0
  timeout 30 am start -n $COMP >/dev/null 2>&1
  sleep $WAIT
  dims; X=$((W/2)); Y1=$((H*3/4)); Y2=$((H/4))
  if [ "$ROT" != ROTATION_0 ]; then
    echo "$VAR=$1 ABORTADO: tela em $ROT ${W}x${H}, esperado em pe"; am force-stop $PKG; input keyevent KEYCODE_HOME; return
  fi
  Y3=$Y1
  if [ "$MODO" = feed ]; then Y3=$((H*9/16)); j=0; while [ $j -lt 3 ]; do input swipe $X $Y1 $X $Y2 250; sleep 0.6; j=$((j+1)); done; sleep 2; fi
  dumpsys gfxinfo $PKG reset >/dev/null
  : > /data/local/tmp/f0.txt; : > /data/local/tmp/f4.txt
  ( while true; do cat $P0 >> /data/local/tmp/f0.txt; cat $P4 >> /data/local/tmp/f4.txt; sleep 0.1; done ) &
  SAMPLER=$!
  S0=$(cpustat)
  i=0
  while [ $i -lt 8 ]; do
    input swipe $X $Y1 $X $Y2 250; sleep 0.4
    [ $i -eq 4 ] && GPU="gpu=$(cat /sys/kernel/ged/hal/current_freqency | cut -d' ' -f2 | sed 's/000$//')MHz carga=$(cat /sys/kernel/ged/hal/gpu_utilization | cut -d' ' -f1)%"
    input swipe $X $Y2 $X $Y3 250; sleep 0.4
    i=$((i+1))
  done
  S1=$(cpustat)
  kill $SAMPLER 2>/dev/null
  USO=$(echo "$S0 $S1" | awk '{b=$4-$1; id=$5-$2; io=$6-$3; t=b+id+io; if (t>0) printf "cpu ocupada=%d%% disco=%d%%", 100*b/t, 100*io/t}')
  FREQ="freq mediana=$(cat /data/local/tmp/f0.txt | med)/$(cat /data/local/tmp/f4.txt | med)MHz"
  R=$(dumpsys gfxinfo $PKG | grep -E 'Total frames rendered|Janky frames|50th percentile|90th percentile|99th percentile|Number Slow UI|Number Slow bitmap|Number Slow issue draw' | sed 's/Number //; s/ percentile//; s/Total frames rendered/quadros/; s/Janky frames/atrasados/; s/Slow UI thread/uiLenta/; s/Slow bitmap uploads/bitmap/; s/Slow issue draw commands/desenho/' | tr '\n' ' ')
  am force-stop $PKG; input keyevent KEYCODE_HOME; sleep 1
  echo "$VAR=$1 $ROT ${W}x${H} | $USO $FREQ $GPU | $R"
}
COMP=$(cmd package resolve-activity --brief -c android.intent.category.LAUNCHER $PKG 2>/dev/null | tail -1)
echo "## $PKG  variavel=$VAR toque=$(cat /proc/touchpanel/game_switch_enable) uclamp=$(cat $EAS/perf_ta_uclamp_min)  temp cpu=$(cat /sys/class/thermal/thermal_zone1/temp)"
for t in $SEQ; do run $t; done
echo "temp final cpu=$(cat /sys/class/thermal/thermal_zone1/temp)"
