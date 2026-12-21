# Sony Head Tracker ETS2 macOS 整合版

[English](README.md) · [下載建置成品](https://github.com/Hank0101Chen/sony-head-tracker-ets2-macos/actions/workflows/build.yml)

**日常只需開啟 SonyHeadTrackerETS2.app。** 耳機追蹤、全域置中、選單列和外掛管理都已整合。ETS2 啟動時會自行載入遊戲外掛，不必再開原版 Sony Head Tracker、ETS2 Companion、OpenTrack 或終端機。

## 第一次使用

1. 在 GitHub Actions 選擇 main 最新成功的建置，下載 macOS 成品。解開外層及內層 ZIP，把 **0.2.0** 的 App 放到「應用程式」。舊版 v0.1.0 只有附加工具。整合版採 ad-hoc 簽署，尚未經 Apple 公證。
2. 退出原版追蹤器、選單列的 ETS2 Companion 和遊戲，再開啟新版 App。**若之前已裝好 v0.1.0 外掛且使用相同設定檔，可直接跳到第 4 步。**
3. 按 **Game setup…**，確認 Steam 遊戲和設定檔位置，按一次 **Install / Update**。找不到遊戲時可按 **Choose…**。有多個角色時，請從 `~/Library/Application Support/Euro Truck Simulator 2/` 的 `steam_profiles` 或 `profiles` 選取對應角色的 `controls_osx.sii`。
4. 連上耳機，按 **Start**。若系統詢問，在「隱私權與安全性 → 輸入監控」允許新版 App，重新開啟後再按 Start。確認角度會跟著頭部改變，再開啟 ETS2 並使用已設定的角色。
5. 看向正前方，按 **Control–Option–R** 置中。主視窗和選單列都能更改或關閉快捷鍵。關閉視窗仍會繼續追蹤，可從耳機圖示重新開啟、停止或退出。

快捷鍵和 Recenter 按鈕會直接重設追蹤中心，App 和遊戲共用同一組角度。首次使用會嘗試沿用舊版 Companion 的快捷鍵。追蹤設定與原版 App 分開保存。

## 相容性與移除

- 需要 macOS 14 以上及支援 Android Head Tracker HID 的耳機。這個版本未包含 AirPods 或通用滑鼠控制。
- App 支援 Apple Silicon 和 Intel。遊戲外掛供 x86_64 macOS 版 ETS2 使用，Apple Silicon 需透過 Rosetta 執行遊戲。
- 本機 UDP 4242 傳送姿態、4243 傳送 JSON，外掛保留舊版 4244 接收功能。請勿同時開啟其他追蹤器或舊版 Companion。超過 500 毫秒沒有新姿態時，外掛會停用追蹤。
- 安裝器會將外掛與 SCS 授權放進遊戲的 `Contents/MacOS/plugins`，修改四個 TrackIR 綁定。若寫入被拒絕，請檢查「App 管理」和卸除式卷宗權限。遊戲更新後若外掛消失，可重新安裝。
- 退出遊戲後按 **Game setup… → Remove plugin…**，會移除所有角色共用的外掛，並把所選角色的四個綁定恢復到 TrackIR 預設值。首次備份 `controls_osx.sii.sony-head-tracker.backup` 會保留且不覆寫。原本自訂的綁定可從備份取回。

## 開發與授權

使用具備 Swift 6 的完整 Xcode 執行 `./script/build_and_run.sh --verify`。以 CMake 3.25 以上及 `./script/package.sh` 執行測試並產生 `dist/` 內的單一 App 壓縮檔及校驗碼。整合測試需允許本機 UDP，Apple Silicon 需安裝 Rosetta。自動化測試使用臨時設定檔，實體耳機與遊戲視角需另行驗證。

整合自 [Sony Head Tracker v2.2.0](https://github.com/NicholasSlattery/sony-head-tracker/tree/e351e9d)，沿用 [MIT 授權](LICENSE) 及 [SCS SDK 授權](third_party/scs-sdk-1.14/LICENSE.txt)。本專案與 Sony、SCS Software 無隸屬關係。
