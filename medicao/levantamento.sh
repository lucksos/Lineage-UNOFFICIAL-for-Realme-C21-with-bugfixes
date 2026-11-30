#!/system/bin/sh
# Levantamento somente leitura de CPU, GPU, termico, memoria e I/O. Nao altera nada.
sec() { echo; echo "##### $1"; }
show() { for f in "$@"; do [ -r "$f" ] && echo "$f = $(cat "$f" 2>/dev/null | tr '\n' ' ')"; done; }

sec KERNEL
uname -r; getprop ro.board.platform; getprop ro.hardware; cat /proc/cpuinfo | grep -m1 Hardware
echo "cpus online: $(cat /sys/devices/system/cpu/online)  present: $(cat /sys/devices/system/cpu/present)"

sec CPUFREQ
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo "--- $p"
  show $p/related_cpus $p/scaling_governor $p/scaling_available_governors $p/scaling_available_frequencies \
       $p/cpuinfo_min_freq $p/cpuinfo_max_freq $p/scaling_min_freq $p/scaling_max_freq $p/scaling_cur_freq
  for t in $p/schedutil/* $p/interactive/*; do [ -f "$t" ] && show $t; done
done

sec MTK_PPM
show /proc/ppm/enabled
[ -r /proc/ppm/policy_status ] && cat /proc/ppm/policy_status
for f in /proc/ppm/policy/*; do [ -f "$f" ] && echo "$f = $(cat $f 2>/dev/null | head -4 | tr '\n' ' ')"; done
for f in /proc/ppm/dump_cluster_*_dvfs_table; do [ -r "$f" ] && echo "$f = $(cat $f | tr '\n' ' ')"; done

sec SCHED
show /proc/sys/kernel/sched_schedstats /proc/sys/kernel/sched_latency_ns /proc/sys/kernel/sched_min_granularity_ns \
     /proc/sys/kernel/sched_wakeup_granularity_ns /proc/sys/kernel/sched_child_runs_first /proc/sys/kernel/sched_migration_cost_ns \
     /proc/sys/kernel/sched_boost /proc/sys/kernel/sched_big_task_rotation /proc/sys/kernel/sched_stune_task_threshold
for d in /dev/stune /dev/stune/*/; do [ -d "$d" ] && echo "$d boost=$(cat $d/schedtune.boost 2>/dev/null) prefer_idle=$(cat $d/schedtune.prefer_idle 2>/dev/null)"; done
for d in /dev/cpuset/*/; do [ -d "$d" ] && echo "$d cpus=$(cat $d/cpus 2>/dev/null)"; done
ls /proc/sys/kernel/ | grep -i -E 'uclamp|sched_' | tr '\n' ' '; echo

sec GPU
ls /proc/gpufreq/ 2>/dev/null | tr '\n' ' '; echo
for f in /proc/gpufreq/gpufreq_opp_dump /proc/gpufreq/gpufreq_var_dump /proc/gpufreq/gpufreq_opp_freq /proc/gpufreq/gpufreq_power_dump; do
  [ -r "$f" ] && { echo "--- $f"; cat $f | head -30; }
done
echo "--- ged"; ls /sys/kernel/ged/hal/ 2>/dev/null | tr '\n' ' '; echo
for f in /sys/kernel/ged/hal/*; do [ -f "$f" ] && echo "$f = $(cat $f 2>/dev/null | head -3 | tr '\n' ' ')"; done
ls /sys/module/ged/parameters/ 2>/dev/null | tr '\n' ' '; echo
for f in /sys/module/ged/parameters/*; do [ -f "$f" ] && echo "$f = $(cat $f 2>/dev/null | head -1)"; done
dumpsys SurfaceFlinger 2>/dev/null | grep -m3 -i -E 'GLES:|refresh-rate|fps'

sec THERMAL
for z in /sys/class/thermal/thermal_zone*; do echo "$(basename $z) $(cat $z/type 2>/dev/null) temp=$(cat $z/temp 2>/dev/null) mode=$(cat $z/mode 2>/dev/null) trips=$(for t in $z/trip_point_*_temp; do [ -f $t ] && printf '%s,' $(cat $t); done)"; done
for c in /sys/class/thermal/cooling_device*; do echo "$(basename $c) $(cat $c/type 2>/dev/null) cur=$(cat $c/cur_state 2>/dev/null) max=$(cat $c/max_state 2>/dev/null)"; done | head -40
ls /proc/driver/thermal/ 2>/dev/null | tr '\n' ' '; echo
ls -la /vendor/etc/.tp/ /data/vendor/.tp/ 2>/dev/null | head -20
getprop | grep -i -E 'thermal'

sec POWERHAL
getprop | grep -i -E 'mtkpower|powerhal|perf\.|ro.vendor.mtk_perf|init.svc.*power'
ls -la /vendor/etc/power* /vendor/etc/perf* /vendor/etc/powerhal* 2>/dev/null | head

sec MEMORY
head -5 /proc/meminfo
cat /proc/swaps
show /proc/sys/vm/swappiness /proc/sys/vm/vfs_cache_pressure /proc/sys/vm/dirty_ratio /proc/sys/vm/dirty_background_ratio \
     /proc/sys/vm/min_free_kbytes /proc/sys/vm/extra_free_kbytes /proc/sys/vm/page-cluster /sys/block/zram0/disksize /sys/block/zram0/comp_algorithm
getprop | grep -E 'ro.lmk|lmkd|ro.config.low_ram|dalvik.vm.heap(size|growthlimit|startsize)|ro.sys.fw.bg_apps_limit'

sec IO
for b in mmcblk0 dm-0; do show /sys/block/$b/queue/scheduler /sys/block/$b/queue/read_ahead_kb /sys/block/$b/queue/nr_requests /sys/block/$b/queue/rotational; done
cat /sys/block/mmcblk0/device/name /sys/block/mmcblk0/device/life_time 2>/dev/null | tr '\n' ' '; echo

sec LOAD_NOW
uptime
dumpsys battery | grep -E 'temperature|level|status'
