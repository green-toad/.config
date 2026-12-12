#!/usr/bin/env bash
# Определение железа для панели. Печатает строки key=value.
# Ничего не будит (nvidia-smi здесь не вызывается), можно гонять часто.
# ARCH_PANEL_SYSFS - подмена /sys для тестов.

SYS="${ARCH_PANEL_SYSFS:-/sys}"

rd() { [ -r "$1" ] && head -c 256 "$1" 2>/dev/null | tr -d '\n'; }

# --- тип корпуса (SMBIOS chassis_type) ---------------------------------
ct=$(rd "$SYS/class/dmi/id/chassis_type")
case "$ct" in
  8|9|10|11|14|30|31|32) chassis=laptop ;;
  3|4|5|6|7|13|15|16|17|23|24|35|36) chassis=desktop ;;
  *) chassis=unknown ;;
esac
echo "chassis=$chassis"

# --- батарея (периферия вроде беспроводных мышей имеет scope=Device) ----
bat=0
for p in "$SYS"/class/power_supply/*; do
  [ -d "$p" ] || continue
  [ "$(rd "$p/type")" = "Battery" ] || continue
  [ "$(rd "$p/scope")" = "Device" ] && continue
  bat=1; break
done
echo "battery=$bat"

# --- сеть: проводной линк и наличие wifi-железа -------------------------
wired=0; wired_hw=0; wifi_hw=0
for n in "$SYS"/class/net/*; do
  [ -d "$n" ] || continue
  name=$(basename "$n")
  case "$name" in lo|veth*|docker*|br-*|virbr*|tun*|tap*|wg*) continue ;; esac
  [ -e "$n/device" ] || continue                 # виртуальные интерфейсы без device
  if [ -d "$n/wireless" ] || [ -d "$n/phy80211" ]; then
    wifi_hw=1
  else
    wired_hw=1
    [ "$(rd "$n/operstate")" = "up" ] && wired=1
  fi
done
echo "wired=$wired"
echo "wired_hw=$wired_hw"
echo "wifi_hw=$wifi_hw"

# --- bluetooth ----------------------------------------------------------
bt=0
for h in "$SYS"/class/bluetooth/hci*; do [ -e "$h" ] && bt=1 && break; done
echo "bluetooth_hw=$bt"

# --- дискретная видеокарта ---------------------------------------------
# NVIDIA: есть драйвер/утилита nvidia-smi.
# AMD: amdgpu с VRAM >= 2 GiB (у встроенной графики APU выделение меньше).
gpu=none
for c in "$SYS"/class/drm/card*; do
  case "$(basename "$c")" in card[0-9]*-*) continue ;; esac
  d="$c/device"
  [ -r "$d/vendor" ] || continue
  case "$(rd "$d/vendor")" in
    0x10de)
      if command -v nvidia-smi >/dev/null 2>&1; then gpu=nvidia; fi ;;
    0x1002)
      vt=$(rd "$d/mem_info_vram_total")
      if [ "$gpu" = none ] && [ -n "$vt" ] && [ "$vt" -ge 2147483648 ] 2>/dev/null; then gpu=amd; fi ;;
  esac
done
echo "gpu=$gpu"
