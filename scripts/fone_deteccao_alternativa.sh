#!/system/bin/sh
# Liga a "deteccao alternativa de fone" (overlay devinputjack do phh): o Android passa a ouvir o detector
# de fone do kernel (mt63xx-accdet) em vez do metodo antigo por uevent. Vale apos reiniciar.
P=/data/data/me.phh.treble.app/shared_prefs/me.phh.treble.app_preferences.xml
K=key_misc_headset_devinput
am force-stop me.phh.treble.app
cp $P /data/local/tmp/phh_prefs_antes_fone.xml
if grep -q "$K" $P; then
  sed "s/name=\"$K\" value=\"false\"/name=\"$K\" value=\"true\"/" /data/local/tmp/phh_prefs_antes_fone.xml > /data/local/tmp/phh_prefs_novo.xml
else
  sed "s#</map>#    <boolean name=\"$K\" value=\"true\" />\n</map>#" /data/local/tmp/phh_prefs_antes_fone.xml > /data/local/tmp/phh_prefs_novo.xml
fi
cat /data/local/tmp/phh_prefs_novo.xml > $P
setprop persist.sys.overlay.devinputjack true
cat $P
echo "prop=$(getprop persist.sys.overlay.devinputjack)"
