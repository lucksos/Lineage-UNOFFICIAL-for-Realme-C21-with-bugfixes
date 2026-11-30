#!/system/bin/sh
# Liga o "modo jogo do toque" nas preferencias do app Phh Treble Settings, que e quem reaplica o valor a cada boot.
P=/data/data/me.phh.treble.app/shared_prefs/me.phh.treble.app_preferences.xml
echo "--- antes"; cat $P; echo
am force-stop me.phh.treble.app
cp $P /data/local/tmp/phh_prefs_antes_modo_jogo.xml
if grep -q 'key_oppo_ts_game_mode' $P; then
  sed 's/name="key_oppo_ts_game_mode" value="false"/name="key_oppo_ts_game_mode" value="true"/' /data/local/tmp/phh_prefs_antes_modo_jogo.xml > /data/local/tmp/phh_prefs_novo.xml
else
  sed 's#</map>#    <boolean name="key_oppo_ts_game_mode" value="true" />\n</map>#' /data/local/tmp/phh_prefs_antes_modo_jogo.xml > /data/local/tmp/phh_prefs_novo.xml
fi
cat /data/local/tmp/phh_prefs_novo.xml > $P
echo "--- depois"; cat $P; echo
ls -laZ $P
