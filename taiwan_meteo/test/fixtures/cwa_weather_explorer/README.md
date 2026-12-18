# CWA Weather Explorer 測試 fixtures

複製自 `.spec/cwa-weather-explorer/contracts/`（氣象署官方公開資料預覽，2026-12-18 取得）。
來源 URL、原始 SHA-256 與裁切方式見 [manifest.json](manifest.json)。這些檔案只用於離線測試；
正式 App 一律呼叫 `https://opendata.cwa.gov.tw/api/v1/rest/datastore/` 並帶使用者手動輸入的
Authorization。不含任何真實授權碼。

- F-C0032-001、O-A0003-001、W-C0033-001、W-C0033-002、A-B0062-001：與 contracts 內容相同。
  （A-B0062-001 在 contracts 階段已裁為兩縣市各兩日。）
- E-A0015-001：**投影**。保留首筆地震全部報告欄位與所有 `ShakingArea` 的 AreaDesc／CountyName／
  InfoStatus／AreaIntensity，將各區 `EqStation` 測站明細清空，並省略 `result.fields`；數值未改。
- C-B0024-001：**投影**。`stationObsTime` 只保留前 3 筆逐時觀測，省略 `result.fields`；
  `stationObsStatistics.AirTemperature.daily` 原樣。
- auth_error.txt：以虛構無效授權碼實測之 HTTP 401 純文字 body。

測試中的額外變體（元素順序反轉、缺值、別站 ID、5弱/5強 等）一律在測試碼中以 `synthetic` 標示，
不是官方回應。
