# HeadMotion for macOS

[下載 HeadMotion](https://github.com/Hank0101Chen/headmotion-macos/releases/latest/download/headmotion-macos.zip) · [English](README.md) · [GitHub Actions](https://github.com/Hank0101Chen/headmotion-macos/actions/workflows/build.yml)

戴上相容的 Sony 耳機，轉頭就能環顧遊戲場景。HeadMotion 讀取耳機的動作感測器，將左右轉頭、抬頭和低頭轉換成滑鼠移動，控制遊戲鏡頭。

## 使用需求

- 搭載 Apple 晶片或 Intel 處理器的 Mac，執行 macOS 14 或以上版本。
- 支援 Android Head Tracker HID 的耳機。目前不支援 AirPods。
- 能接收模擬滑鼠移動的遊戲。只讀取硬體原始輸入的遊戲可能沒有反應。

## 開始使用

1. [下載 ZIP](https://github.com/Hank0101Chen/headmotion-macos/releases/latest/download/headmotion-macos.zip)，解壓縮後將 **HeadMotion.app** 放進「應用程式」。App 採 ad-hoc 簽署，尚未經 Apple 公證。
2. 連上耳機並開啟 HeadMotion。選擇 **Mouse Look**，按 **Allow Accessibility…**，在系統設定中允許「輔助使用」，讓 HeadMotion 能移動滑鼠。
3. 按 **Start**。若出現提示，請允許「輸入監控」以讀取耳機動作。依系統提示重新開啟 App，確認轉頭時畫面上的角度會跟著改變。
4. 進入遊戲，確認能用滑鼠轉動鏡頭。面向正前方按 **⌃⌥M** 開始控制。開啟遊戲選單前，可再按一次暫停。

| 快捷鍵 | 功能 |
| --- | --- |
| **⌃⌥M** | 啟用或暫停目前遊戲的視角控制。每次啟用時，HeadMotion 都會把當下的頭部朝向設為正前方。 |
| **⌃⌥R** | 重新校準頭部朝向。可在 HeadMotion 裡更改這組快捷鍵。 |

切換到其他 App 或追蹤中斷時，視角控制會自動暫停。回到遊戲後按 **⌃⌥M** 恢復。關閉視窗後，仍可從選單列的耳機圖示操作。

## 選擇視角模式

| 模式 | 轉頭時的效果 |
| --- | --- |
| **Follow** | 鏡頭跟著頭部移動，頭停下來時鏡頭也會停。玩《歐洲卡車模擬 2》時，建議在駕駛座視角先試這個模式。 |
| **Continuous** | 偏離正前方越多，鏡頭轉得越快。面向正前方就會停止。 |
| **Hybrid** | 小幅度轉頭時跟隨頭部動作，水平或垂直偏轉超過 15° 時會持續旋轉。 |

預設水平靈敏度為 16、垂直靈敏度為 12、死區為 2°。如果輕微晃動就會帶動鏡頭，可以調大死區。方向相反時勾選 **Invert X** 或 **Invert Y**，按 **Reset** 可恢復預設值。

## 操作提示

- 若遊戲畫面偏離正前方，先暫停追蹤，用遊戲內的控制將鏡頭置中，再面向正前方恢復。遊戲的滑鼠加速度和視角上限都可能影響回正精度。
- 遊戲若沒有獨立的自由視角，轉頭也會改變瞄準方向。左右歪頭的角度僅供顯示。
- 若要將姿態資料傳給其他程式，請先停止追蹤，再選擇 **OpenTrack UDP**。這個模式會關閉滑鼠輸出，透過本機連接埠 4242 傳送姿態、4243 傳送 JSON。

## 開發與測試

使用支援 Swift 6 的 Xcode，打包另需 CMake 3.25 以上版本。專案已包含 Xcode 專案檔。若修改原始碼清單或 `project.yml`，請在 `macos/` 執行 XcodeGen 重新產生專案。

```sh
./script/build_and_run.sh --verify
./script/test_mouse_look.sh
./script/package.sh
```

打包流程會執行追蹤與視角測試、檢查 App 簽章和兩種處理器架構，再將 ZIP 與 SHA256SUMS.txt 寫入 `dist/`。測試會建立 Quartz 事件，不會移動系統滑鼠。個別耳機和遊戲仍需實機驗證。

## 來源與授權

衍生自 [Sony Head Tracker](https://github.com/NicholasSlattery/sony-head-tracker/tree/e351e9d)，沿用 [MIT 授權](LICENSE)。另見 [SCS SDK 授權](third_party/scs-sdk-1.14/LICENSE.txt)。本專案與 Sony、SCS Software 無隸屬關係。
