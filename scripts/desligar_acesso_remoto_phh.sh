#!/system/bin/sh
setprop persist.sys.phh.remote false
stop phh-remotectl
pkill dbclient
setprop persist.adb.tcp.port ""
setprop service.adb.tcp.port ""
sleep 1
echo "remote=$(getprop persist.sys.phh.remote)"
echo "svc=$(getprop init.svc.phh-remotectl)"
echo "persist.adb.tcp.port=[$(getprop persist.adb.tcp.port)]"
setprop ctl.restart adbd
