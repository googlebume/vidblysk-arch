#!/usr/bin/env bash

############ Variables ############
enable_battery=false
battery_charging=false

####### Check availability ########
for battery in /sys/class/power_supply/*BAT*; do
  if [[ -f "$battery/uevent" ]]; then
    enable_battery=true
    if [[ $(cat /sys/class/power_supply/*/status | head -1) == "Charging" ]]; then
      battery_charging=true
    fi
    break
  fi
done

############# Output #############
if [[ $1 == icon || $1 == level ]]; then # status.sh icon|level <low, %> <color when low>: for the generated look
  [[ $enable_battery == true ]] || exit 0
  level=$(cat /sys/class/power_supply/*BAT*/capacity | head -1)
  text=$level
  [[ $1 == icon ]] && { [[ $battery_charging == true ]] && text=bolt || text=battery_android_full; }
  if [[ $battery_charging == false && $level -le $2 ]]; then text="<span foreground='$3'>$text</span>"; fi
  echo "$text"
  exit
fi
if [[ $enable_battery == true ]]; then
  if [[ $battery_charging == true ]]; then
    echo -n "(+) "
  fi
  echo -n "$(cat /sys/class/power_supply/*/capacity | head -1)"%
  if [[ $battery_charging == false ]]; then
    echo -n " remaining"
  fi
fi

echo ''