#!/system/bin/sh
MODDIR=${0%/*}
magiskpolicy --live --apply "$MODDIR/sepolicy.rule"
