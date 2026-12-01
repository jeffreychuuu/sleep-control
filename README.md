# sleep-control

macOS 合蓋睡眠開關。停用合蓋睡眠時，同時將 MacBook 充電上限設為 80%；恢復睡眠時設回 100%。

## 需求

- macOS 26.4 或以上（Apple Silicon）
- 執行時需要管理員密碼（`sudo pmset`）
- 無需安裝第三方工具

## 用法

```sh
./sleep_control.sh                # 互動選單
./sleep_control.sh --disable-80   # 停用合蓋睡眠 + 充電上限 80%
./sleep_control.sh --enable-100   # 恢復合蓋睡眠 + 充電上限 100%
./sleep_control.sh --status       # 顯示睡眠狀態及充電上限
./sleep_control.sh --help         # 顯示用法
```

短寫法：`-d80` / `-e100` / `-s` / `-h`
舊寫法：`--disable` / `--enable` / `on` / `off` / `status`

### 互動選單

```text
> 停用合蓋睡眠（充電 80% 上限）
  恢復合蓋睡眠（充電 100% 上限）
  離開（不做任何變更）
```

`↑` / `↓` 選擇，`Enter` 確認，`q` 離開。非互動環境（pipe）會使用數字輸入。

## 行為

| 選項 | 合蓋睡眠 | 充電上限 |
|------|----------|----------|
| `--disable-80` | 停用（合蓋唔會睡） | 80% |
| `--enable-100` | 恢復（合蓋會睡） | 100% |
| `--status` | 顯示目前狀態 | 顯示目前上限 |

- `--disable-80` 先設定充電上限 80%，成功後才執行 `sudo pmset -a disablesleep 1`。
- `--enable-100` 先執行 `sudo pmset -a disablesleep 0`，再設定充電上限 100%。
- 兩個指令都會先要求管理員密碼。

## 狀態輸出

```text
現在：已停用（合蓋唔會睡）；充電上限 80%
現在：正常（合蓋會睡）；充電上限 100%（冇限制）
```

## 實作

- 合蓋睡眠：`/usr/bin/pmset -a disablesleep`。
- 充電上限：以內建 `/usr/bin/osascript` 呼叫 macOS 私有 `PowerUISmartChargeClient`（`PowerUI.framework`），即系統設定「電池 → 充電上限」所用的同一條路徑。
- 不使用 daemon，亦不依賴 `batt`、AlDente 等第三方工具。

## 注意

- 充電上限功能依靠 macOS 私有 API；未來 macOS 版本可能改變，屆時 script 會顯示錯誤。
- 即使設了上限，macOS 偶爾仍會為校正電池而充到 100%，屬系統行為。
- `--status` 可確認目前睡眠狀態及充電上限。
