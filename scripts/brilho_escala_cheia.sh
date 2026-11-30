#!/system/bin/sh
# Liga a escala alternativa da luz de fundo do phh: o brilho do Android (0-255) passa a ser
# convertido para a faixa real do painel (max_brightness), em vez de ser gravado direto.
P=/data/data/me.phh.treble.app/shared_prefs/me.phh.treble.app_preferences.xml
K=key_misc_backlight_scale
am force-stop me.phh.treble.app
cp $P /data/local/tmp/phh_prefs_antes_brilho.xml
if grep -q "$K" $P; then
  sed "s/name=\"$K\" value=\"false\"/name=\"$K\" value=\"true\"/" /data/local/tmp/phh_prefs_antes_brilho.xml > /data/local/tmp/phh_prefs_novo.xml
else
  sed "s#</map>#    <boolean name=\"$K\" value=\"true\" />\n</map>#" /data/local/tmp/phh_prefs_antes_brilho.xml > /data/local/tmp/phh_prefs_novo.xml
fi
cat /data/local/tmp/phh_prefs_novo.xml > $P
setprop persist.sys.phh.backlight.scale 1
grep "$K" $P
echo "prop=$(getprop persist.sys.phh.backlight.scale)"
echo "max_brightness=$(cat /sys/class/leds/lcd-backlight/max_brightness)"
