#!/usr/bin/env bash
# Один снимок метрик для панели. Аргумент 1: nvidia | amd | none (что опрашивать
# для GPU). Вывод - строки "ключ значения...", разбор в Services/SystemUsage.qml.
# ARCH_PANEL_SYSFS - подмена /sys для тестов.

SYS="${ARCH_PANEL_SYSFS:-/sys}"
GPU="${1:-none}"

rd() { [ -r "$1" ] && head -c 256 "$1" 2>/dev/null | tr -d '\n'; }

# CPU: суммарные счётчики
head -n1 /proc/stat | sed 's/^cpu *//; s/^/cpu /'

# память (kB)
awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} /^SwapTotal:/{st=$2} /^SwapFree:/{sf=$2}
     END{print "mem", t+0, a+0, st+0, sf+0}' /proc/meminfo

# температура CPU (милли-°C), -1 если датчика нет
temp=-1
for h in "$SYS"/class/hwmon/hwmon*; do
  case "$(rd "$h/name")" in
    k10temp|coretemp|zenpower|cpu_thermal|cpu-thermal|thinkpad)
      v=$(rd "$h/temp1_input"); [ -n "$v" ] && { temp=$v; break; } ;;
  esac
done
if [ "$temp" = -1 ]; then
  for z in "$SYS"/class/thermal/thermal_zone*; do
    [ "$(rd "$z/type")" = "x86_pkg_temp" ] || continue
    v=$(rd "$z/temp"); [ -n "$v" ] && { temp=$v; break; }
  done
fi
echo "temp $temp"

# диск /
df -B1 --output=used,size / 2>/dev/null | awk 'NR==2{print "disk", $1, $2}'

# сеть: суммарные счётчики физических интерфейсов
rx=0; tx=0
for n in "$SYS"/class/net/*; do
  [ -e "$n/device" ] || continue
  r=$(rd "$n/statistics/rx_bytes"); t=$(rd "$n/statistics/tx_bytes")
  rx=$((rx + ${r:-0})); tx=$((tx + ${t:-0}))
done
echo "net $rx $tx"

echo "load $(cut -d' ' -f1 /proc/loadavg)"
echo "uptime $(cut -d. -f1 /proc/uptime)"

# --- GPU: "gpu util vramUsedMiB vramTotalMiB tempC powerW name" -----------
case "$GPU" in
  nvidia)
    asleep=0
    for c in "$SYS"/class/drm/card*; do
      case "$(basename "$c")" in card[0-9]*-*) continue ;; esac
      d="$c/device"
      [ "$(rd "$d/vendor")" = "0x10de" ] || continue
      # на гибридных ноутбуках nvidia-smi будит спящую карту - не трогаем
      [ "$(rd "$d/power/runtime_status")" = "suspended" ] && asleep=1
    done
    if [ "$asleep" = 1 ]; then
      echo "gpu asleep"
    else
      nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,name \
          --format=csv,noheader,nounits 2>/dev/null | head -n1 \
        | awk -F', *' 'BEGIN{OFS=" "} NF>=6 {for(i=1;i<=5;i++) if($i !~ /^[0-9.]+$/) $i=-1; $1=$1; print "gpu", $0}'
    fi ;;
  amd)
    for c in "$SYS"/class/drm/card*; do
      case "$(basename "$c")" in card[0-9]*-*) continue ;; esac
      d="$c/device"
      [ "$(rd "$d/vendor")" = "0x1002" ] || continue
      vt=$(rd "$d/mem_info_vram_total"); [ -n "$vt" ] || continue
      busy=$(rd "$d/gpu_busy_percent"); vu=$(rd "$d/mem_info_vram_used")
      gt=-1; gp=-1
      for h in "$d"/hwmon/hwmon*; do
        v=$(rd "$h/temp1_input"); [ -n "$v" ] && gt=$((v / 1000))
        v=$(rd "$h/power1_average"); [ -z "$v" ] && v=$(rd "$h/power1_input")
        [ -n "$v" ] && gp=$((v / 1000000))
        break
      done
      name=$(rd "$d/product_name"); [ -n "$name" ] || name="AMD GPU"
      echo "gpu ${busy:--1} $(( ${vu:-0} / 1048576 )) $(( vt / 1048576 )) $gt $gp $name"
      break
    done ;;
esac
