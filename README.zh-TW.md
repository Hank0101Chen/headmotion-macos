# Sony Head Tracker for ETS2 — macOS

[English](README.md) | [下載附加工具](https://github.com/Hank0101Chen/sony-head-tracker-ets2-macos/releases/latest)

**這是原版 Sony Head Tracker 的非官方附加工具，不是追蹤 App 的替代品。**

獨立的 macOS ETS2 插件與全域置中快捷鍵工具。搭配原專案的預編譯下載檔，
不必修改、重新編譯或替換 Sony Head Tracker App。

## 下載與使用

1. 從 [原專案 v2.2.0 release](https://github.com/NicholasSlattery/sony-head-tracker/releases/tag/v2.2.0)
   下載 `sony-head-tracker-v2.2.0-macos-universal.zip`。使用裡面的 App，依原說明給予 Input Monitoring 權限。
2. 解壓本專案的 `sony-head-tracker-ets2-macos.zip`。這個套件包含已編譯的插件、
   `ETS2Companion.app` 及安裝腳本，不需要 Xcode 或 CMake。
3. 關閉 ETS2，執行套件裡的 `install.command`。預設尋找 Steam 的遊戲和唯一設定檔。
   若有多個設定檔或自訂遊戲位置，在 Terminal 執行：

   ```sh
   ./install.command --game-app "/path/to/Euro Truck Simulator 2.app" --controls "/path/to/controls_osx.sii"
   ```

4. 開啟原版 Sony Head Tracker App，UDP 設為 **4242**，按 **Start**。
5. 開啟 `ETS2Companion.app`，選單列會出現 **ETS2**。啟動 ETS2 並使用已設定的 profile。
6. 看向正前方，按 **Control–Option–R**，重新設定遊戲視角中心。

工具為 ad-hoc 簽署、尚未 notarize。下載後首次開啟如被 macOS 阻擋，
可在 System Settings > Privacy & Security 使用 Open Anyway。
快捷鍵工具只註冊指定的全域按鍵，不讀取耳機、不操控滑鼠。

## 全域置中的範圍

原版 GUI App 沒有外部置中接口，不能靠附加工具直接呼叫它內部的 recenter。
這個專案在 **ETS2 插件內**用三維旋轉重新設定中心：

```text
原版 Sony Head Tracker App → UDP 4242 → ETS2 插件 → 遊戲視角
                                              ↑
選單列工具 → 全域快捷鍵 → UDP 4244 置中命令 ────┘
```

因此原版 App 顯示的角度不會歸零；ETS2 中的視角會歸零。
快捷鍵不是替原版 App、其他遊戲或 OpenTrack 提供通用置中接口。
原版下載包內的 CLI 另有 SIGUSR1 接口，但此工具不使用它，也不向 GUI 發送信號。

快捷鍵可選 ⌃⌥R、⌃⇧R、⌘⇧R、⌃⌥C 或 Off，設定會保存。
註冊失敗會顯示提示，可改用另一組；不要同時執行舊版內建快捷鍵工具。
選單列的「Recenter sent」只代表命令送出，不代表遊戲已收到。
遊戲尚未啟動、尚未載入輸入插件、暫停輸入輪詢或沒有新鮮姿態時，請恢復追蹤後再按一次。

中心以當前有效姿態設定，500 ms 無資料就停用輸出；過期時按置中不會使用舊姿態。
中心在短暫斷線後保留，重啟遊戲會重設。原 App 若重啟或按了自身的 Recenter，
請再按一次本工具快捷鍵，重新建立遊戲中心。

## 相容性

- 原版 v2.2.0 macOS App／CLI 的 48-byte OpenTrack UDP 格式：
  六個 little-endian double，依序為 x、y、z、yaw、pitch、roll，角度單位為度。
- 不依賴 sony-head-tracker-macos 的 Mouse Look；不需要 OpenTrack。
- App 與本工具需要 macOS 14+。選單列工具是 arm64/x86_64 universal；
  插件為 x86_64，供 Intel macOS ETS2 使用，Apple Silicon 遊戲透過 Rosetta 載入。
- 不支援 Windows ETS2 或未來改成 arm64 的遊戲執行檔，除非另行調整插件架構。
- UDP 4242、4244 必須空出給插件，不要同時開啟 OpenTrack 接收器或多個 tracker sender。
- 保留 0.2 度穩定區及絕對視角輸出，不使用 anti-windup。

## 安裝、移除與備份

安裝器將 dylib 和 SCS SDK license 放進遊戲 `Contents/MacOS/plugins`，
只修改 profile 中四個 `trackir*` expressions。首次修改前建立
`controls_osx.sii.sony-head-tracker.backup`，後續不覆寫它。

關閉遊戲，執行 `uninstall.command`（支援同樣路徑參數），並從選單列退出工具。
移除會還原四個**標準** TrackIR expressions；若先前有自訂設定，請從保留的備份手動恢復。
刪除或移走 ETS2Companion.app 即可移除快捷鍵工具，沒有背景 daemon 或自動啟動項目。

## 從原始碼建置

此 repo 自包含，使用 CMake 3.25+ 及 Xcode macOS SDK：

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure
./script/build_and_run.sh
./script/package.sh
```

`script/package.sh` 產出 `dist/sony-head-tracker-ets2-macos.zip` 及 SHA256SUMS.txt。
從原始碼直接安裝插件用 `./script/install_ets2_plugin.sh`；根目錄的
`install.command` 則專供預編譯套件使用。

可選 `-DSHT_TRACKER_SOURCE=/absolute/path/to/sony-head-tracker`，額外測試原版 serializer。
這是唯一可選的跨 repo 建置依賴；正常建置不需要原 repo。
SCS 整合測試以 x86_64 執行，在 Apple Silicon 需要 Rosetta，並需允許本機 UDP socket。

測試涵蓋姿態轉換、過期、異常封包、置中、旋轉跨界與 SCS callback/UDP 置中整合。
自動化測試不等同於耳機與 ETS2 內的完整實機驗證。

## 來源與授權

衍生自 [NicholasSlattery/sony-head-tracker](https://github.com/NicholasSlattery/sony-head-tracker)
及本機 sony-head-tracker-macos 工作目錄的 ETS2 插件。
追蹤相關程式保留 MIT LICENSE；SCS SDK 使用 third_party/scs-sdk-1.14/LICENSE.txt。
這是非官方專案，與 Sony 或 SCS Software 無隸屬關係。
