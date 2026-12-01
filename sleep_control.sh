#!/bin/sh
# sleep_control.sh — 合蓋睡眠開關（停用／恢復）
#
#   ./sleep_control.sh                          選單，打 1 / 2 / q
#   ./sleep_control.sh --disable-80             停用合蓋睡眠（充電 80% 上限）
#   ./sleep_control.sh --enable-100             恢復合蓋睡眠（充電 100% 上限）
#   ./sleep_control.sh --status                 顯示睡眠狀態及充電上限
#   ./sleep_control.sh --help                   顯示用法
#
# 短寫法：-d80 / -e100 / -s / -h
# 舊寫法：--disable / --enable / on / off / status

PMSET=/usr/bin/pmset
OSASCRIPT=/usr/bin/osascript

usage() {
  cat <<EOF
用法：$0 [選項]

  --disable-80, -d80   停用合蓋睡眠（充電 80% 上限）
                       執行：sudo pmset -a disablesleep 1
                             + 設定充電上限 80%
  --enable-100, -e100  恢復合蓋睡眠（充電 100% 上限）
                       執行：sudo pmset -a disablesleep 0
                             + 設定充電上限 100%
  --status, -s         顯示睡眠狀態及充電上限
  --help,    -h        顯示本說明

唔帶選項        互動選單（1 = 停用（80% 上限）/ 2 = 恢復（100% 上限）/ q = 離開）

充電上限需要 macOS 26.4 或以上（Apple Silicon）。
EOF
}

is_disabled() {
  "$PMSET" -g | grep -q 'SleepDisabled[[:space:]]*1'
}

# 用內建 osascript 直接呼叫 PowerUI 私有介面（同系統設定用嘅同一條路徑）。
# SLEEP_CONTROL_ACTION=80|100|status
charge_run() {
  SLEEP_CONTROL_ACTION=$1 "$OSASCRIPT" -l JavaScript -e '
    ObjC.import("Foundation");

    function fail(msg) {
      throw new Error(msg);
    }

    var action = ObjC.unwrap(
      $.NSProcessInfo.processInfo.environment.objectForKey("SLEEP_CONTROL_ACTION")
    );
    if (!action) fail("缺少動作參數");

    var bundle = $.NSBundle.bundleWithPath(
      "/System/Library/PrivateFrameworks/PowerUI.framework"
    );
    if (!bundle || !bundle.load) {
      fail("載入不到 PowerUI；需要 macOS 26.4 或以上（Apple Silicon）");
    }

    var cls = $.NSClassFromString("PowerUISmartChargeClient");
    if (!cls) fail("找不到充電上限介面（PowerUISmartChargeClient）");

    var client = cls.alloc.initWithClientName("sleep-control");
    if (!client) fail("無法建立充電上限介面");

    function has(name) {
      return client.respondsToSelector($.NSSelectorFromString(name));
    }

    if (action === "status") {
      if (!has("getMCLLimitWithError:") || !has("isMCLCurrentlyEnabled:")) {
        fail("此 macOS 版本不支援讀取充電上限");
      }
      var limit = client.getMCLLimitWithError(null);
      var enabled = client.isMCLCurrentlyEnabled(null);
      limit + " " + enabled;
    } else {
      if (action !== "80" && action !== "100") fail("無效充電上限：" + action);
      if (!has("setMCLLimit:error:")) {
        fail("此 macOS 版本不支援設定充電上限");
      }
      var target = parseInt(action, 10);
      if (!client.setMCLLimitError(target, null)) {
        fail("設定充電上限失敗");
      }
      "limit=" + target;
    }
  '
}

set_charge_limit() {
  out=$(charge_run "$1") || return 1
  case "$out" in
    "limit=$1") return 0 ;;
    *) echo "設定充電上限失敗。" >&2; return 1 ;;
  esac
}

read_charge() {
  out=$(charge_run status 2>/dev/null) || return 1
  set -- $out
  [ "$#" -eq 2 ] || return 1
  CHARGE_LIMIT=$1
  CHARGE_ENABLED=$2
}

status() {
  if is_disabled; then
    state="已停用（合蓋唔會睡）"
  else
    state="正常（合蓋會睡）"
  fi
  if read_charge; then
    if [ "$CHARGE_ENABLED" = "1" ]; then
      echo "現在：${state}；充電上限 ${CHARGE_LIMIT}%"
    else
      echo "現在：${state}；充電上限 100%（冇限制）"
    fi
  else
    echo "現在：${state}"
  fi
}

do_on() {
  sudo -v || return 1
  set_charge_limit 80 || return 1
  sudo "$PMSET" -a disablesleep 1 || return 1
  echo "已停用合蓋睡眠（充電 80% 上限）。"
}

do_off() {
  sudo -v || return 1
  sudo "$PMSET" -a disablesleep 0 || return 1
  set_charge_limit 100 || return 1
  echo "已恢復合蓋睡眠（充電 100% 上限）。"
}

case "$1" in
  --disable-80|-d80|disable-80|--disable|-d|on|disable)
    do_on; exit $? ;;
  --enable-100|-e100|enable-100|--enable|-e|off|enable)
    do_off; exit $? ;;
  --status|-s|status)
    status; exit 0 ;;
  --help|-h|help)
    usage; exit 0 ;;
  "")
    status
    printf '1) 停用合蓋睡眠（充電 80%% 上限）   2) 恢復合蓋睡眠（充電 100%% 上限）   q) 離開：'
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
