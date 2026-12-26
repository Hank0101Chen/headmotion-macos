# HeadMotion for macOS

[English](README.md) · [下載 HeadMotion](https://github.com/Hank0101Chen/headmotion-macos/releases/latest) · [GitHub Actions](https://github.com/Hank0101Chen/headmotion-macos/actions/workflows/build.yml)

將相容 Sony 耳機的左右轉頭與上下點頭轉換成滑鼠相對位移。**ETS2 和其他支援滑鼠視角的遊戲共用 Mouse Look**，不需安裝遊戲外掛、修改遊戲檔案或另開 OpenTrack。

## 第一次使用

1. 從 Releases 下載 **[headmotion-macos.zip](https://github.com/Hank0101Chen/headmotion-macos/releases/latest/download/headmotion-macos.zip)**，解壓縮後將 **HeadMotion.app** 放到「應用程式」。App 採 ad-hoc 簽署，尚未經 Apple 公證。
2. 退出舊追蹤器和 Companion，連上耳機。選擇 **Mouse Look**，按 **Allow Accessibility…** 允許「輔助使用」以送出滑鼠事件。按 **Start**，依提示授予讀取耳機所需的「輸入監控」權限。若系統要求，重新開啟後再按 Start。
3. 確認角度會跟著頭部改變。進入遊戲，開啟平常的滑鼠視角，面向正前方按 **⌃⌥M** 開始控制。第一筆新資料會成為中立位置。開啟遊戲選單前可再按一次暫停。
4. **⌃⌥R** 重新校準頭部中立位置。若要重設遊戲畫面，先暫停，用遊戲自己的控制將鏡頭轉回正前方，再面向前方恢復。

切換到其他 App、耳機重設、資料中斷或失去權限時會暫停。回到遊戲後按 ⌃⌥M 恢復。關閉視窗仍可從耳機選單操作。切換輸出模式前請先停止追蹤。

## 視角模式

| 模式 | 操作方式 |
| --- | --- |
| Follow | 頭轉多少，鏡頭就跟著移動。保持姿勢時停止，轉回來時反向移動。ETS2 建議先用這個模式。 |
| Continuous | 偏離正前方越多，鏡頭轉得越快。回正後停止。 |
| Hybrid | 小幅度時跟隨頭部動作，任一軸偏轉超過 15° 時加上持續旋轉。 |

預設水平靈敏度 16、垂直 12、死區 2°。方向不符時使用 Invert X 或 Invert Y，按 Reset 恢復預設值。設定會保留，每次啟動都先暫停滑鼠輸出。

## 相容性與升級

- 支援 macOS 14 以上、Apple Silicon 及 Intel，需要提供 Android Head Tracker HID 的相容耳機。此版本未加入 AirPods 輸入。
- 遊戲必須接受 macOS 合成滑鼠事件。只讀取原始硬體輸入、會過濾合成事件或有相關限制的遊戲可能無法使用。遊戲的加速度和視角上限可能影響回正精度。遊戲若沒有獨立自由視角，轉頭也會改變瞄準方向。歪頭角度僅供顯示。
- **ETS2** 建議進入駕駛座視角並確認實體滑鼠能轉動鏡頭。請退出其他 UDP 發送器。Mouse Look 不開啟 UDP，現有外掛沒有收到資料會自動停用，可直接保留。要移除時請退出遊戲，用舊版 App 的 Game setup 或舊版移除腳本。移除會將四個綁定重設為預設值並保留備份。
- **OpenTrack UDP** 供既有接收器或已安裝的 ETS2 外掛使用。這個模式關閉滑鼠輸出，只傳送本機 4242 姿態和 4243 JSON。

## 開發與測試

使用支援 Swift 6 的 Xcode 執行 `./script/build_and_run.sh --verify`。以 `./script/test_mouse_look.sh` 測試相對位移與 Quartz 事件，測試不會移動系統滑鼠。安裝 CMake 3.25 以上後，可執行 `./script/package.sh` 測試並產生通用版 ZIP。個別遊戲相容性仍需實機確認。

舊版 ETS2 外掛只保留供維護，需另開 `-DBUILD_LEGACY_ETS2=ON` 才會編譯。預設建置及 App 都不包含外掛。

衍生自 [Sony Head Tracker v2.2.0](https://github.com/NicholasSlattery/sony-head-tracker/tree/e351e9d)，沿用 [MIT 授權](LICENSE)。舊外掛另適用 [SCS SDK 授權](third_party/scs-sdk-1.14/LICENSE.txt)。本專案與 Sony、SCS Software 無隸屬關係。
