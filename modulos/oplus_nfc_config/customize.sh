# Copia a configuracao de NFC do proprio aparelho para /system/etc/libnfc-nci.conf,
# onde a pilha de NFC do AOSP procura. Nada do fabricante vem dentro do modulo.

DST="$MODPATH/system/etc/libnfc-nci.conf"
PRJ="$(getprop ro.boot.prjname)"

# 1a opcao: o arquivo que o servico de NFC da OPLUS ja escolheu para este aparelho.
# 2a opcao: o arquivo do projeto do aparelho em /odm/etc/nfc.
SRC=""
for C in /data/vendor/nfc/libnfc-nci.conf "/odm/etc/nfc/libnfc-nci.conf_$PRJ"; do
  if [ -s "$C" ]; then SRC="$C"; break; fi
done

if [ -z "$SRC" ]; then
  ui_print "! Nao achei a configuracao de NFC do fabricante."
  ui_print "! Procurei em /data/vendor/nfc/ e em /odm/etc/nfc/ (projeto: ${PRJ:-desconhecido})."
  abort "! Este modulo so serve para aparelhos OPPO/Realme com essa estrutura."
fi

mkdir -p "$MODPATH/system/etc"
cp "$SRC" "$DST" || abort "! Falha ao copiar $SRC"
set_perm_recursive "$MODPATH/system" 0 0 0755 0644 u:object_r:system_file:s0

ui_print "- Configuracao de NFC copiada de $SRC"
ui_print "- Projeto do aparelho: ${PRJ:-desconhecido}"
ui_print "- Reinicie e desbloqueie a tela para o NFC iniciar."
