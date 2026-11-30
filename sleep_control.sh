#!/bin/sh
# sleep_control.sh — 合蓋睡眠開關（停用／恢復）
#
#   ./sleep_control.sh                          選單，打 1 / 2 / q
#   ./sleep_control.sh --disable                停用合蓋睡眠 -> sudo pmset -a disablesleep 1
#   ./sleep_control.sh --enable                 恢復合蓋睡眠 -> sudo pmset -a disablesleep 0
#   ./sleep_control.sh --toggle                 按現狀切換
#   ./sleep_control.sh --status                 顯示狀態
#   ./sleep_control.sh --help                   顯示用法
#
# 短寫法：-d / -e / -t / -s / -h
# 舊寫法：on / off / toggle / status

PMSET=/usr/bin/pmset

usage() {
  cat <<EOF
用法：$0 [選項]

  --disable, -d   停用合蓋睡眠（合蓋唔會睡）
                  執行：sudo pmset -a disablesleep 1
  --enable,  -e   恢復合蓋睡眠（合蓋會睡）
                  執行：sudo pmset -a disablesleep 0
  --toggle,  -t   有開就關，有閂就開
  --status,  -s   顯示目前狀態
  --help,    -h   顯示本說明

唔帶選項      互動選單（1 = 停用 / 2 = 恢復 / q = 離開）
EOF
}

is_disabled() {
  "$PMSET" -g | grep -q 'SleepDisabled[[:space:]]*1'
}

status() {
  if is_disabled; then
    echo "現在：已停用（合蓋唔會睡）"
  else
    echo "現在：正常（合蓋會睡）"
  fi
}

do_on() {
  sudo "$PMSET" -a disablesleep 1 || return 1
  echo "已停用合蓋睡眠（合蓋唔會睡）。"
}

do_off() {
  sudo "$PMSET" -a disablesleep 0 || return 1
  echo "已恢復合蓋睡眠（合蓋會睡）。"
}

case "$1" in
  --disable|-d|on|disable)
    do_on; exit $? ;;
  --enable|-e|off|enable)
    do_off; exit $? ;;
  --toggle|-t|toggle)
    if is_disabled; then do_off; else do_on; fi; exit $? ;;
  --status|-s|status)
    status; exit 0 ;;
  --help|-h|help)
    usage; exit 0 ;;
  "")
    status
    printf '1) 停用合蓋睡眠   2) 恢復合蓋睡眠   q) 離開：'
    read -r ans || exit 0
    case "$ans" in
      1) do_on ;;
      2) do_off ;;
      *) echo "冇變更。" ;;
    esac
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
