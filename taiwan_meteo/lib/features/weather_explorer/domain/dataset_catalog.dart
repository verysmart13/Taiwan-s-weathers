/// Official dataset identities and key-free landing pages.
///
/// These URLs never contain an Authorization value; they are shown as
/// selectable text with a "copy official link" action.
class CwaDatasetInfo {
  const CwaDatasetInfo({
    required this.id,
    required this.name,
    required this.landingUrl,
  });

  final String id;
  final String name;
  final String landingUrl;
}

const String _landing = 'https://opendata.cwa.gov.tw/dataset/all/';

abstract final class CwaDatasets {
  static const forecast = CwaDatasetInfo(
    id: 'F-C0032-001',
    name: '一般天氣預報－今明36小時天氣預報',
    landingUrl: '${_landing}F-C0032-001',
  );
  static const observations = CwaDatasetInfo(
    id: 'O-A0003-001',
    name: '氣象觀測站－10分鐘綜觀氣象資料',
    landingUrl: '${_landing}O-A0003-001',
  );
  static const warnings = CwaDatasetInfo(
    id: 'W-C0033-001',
    name: '天氣特報－各別縣市地區目前之天氣警特報情形',
    landingUrl: '${_landing}W-C0033-001',
  );
  static const bulletins = CwaDatasetInfo(
    id: 'W-C0033-002',
    name: '天氣特報－各別天氣警特報之內容及所影響之區域',
    landingUrl: '${_landing}W-C0033-002',
  );
  static const earthquakes = CwaDatasetInfo(
    id: 'E-A0015-001',
    name: '顯著有感地震報告',
    landingUrl: '${_landing}E-A0015-001',
  );
  static const climate = CwaDatasetInfo(
    id: 'C-B0024-001',
    name: '30天觀測資料－地面測站觀測資料',
    landingUrl: '${_landing}C-B0024-001',
  );
  static const astronomy = CwaDatasetInfo(
    id: 'A-B0062-001',
    name: '日出日沒時刻－全臺各縣市年度逐日日出日沒時刻資料',
    landingUrl: '${_landing}A-B0062-001',
  );
}

/// Official product entries that this version links to but does not parse.
class CwaProductEntry {
  const CwaProductEntry({
    required this.title,
    required this.description,
    required this.url,
    required this.urlLabel,
  });

  final String title;
  final String description;
  final String url;
  final String urlLabel;
}

abstract final class CwaProductEntries {
  static const marine = CwaProductEntry(
    title: '海面與潮汐預報',
    description:
        '海面預報含風向、風速、浪高與浪況，潮汐另有獨立產品；各產品單位與格式需依官方契約核對。'
        '本版提供官方資料目錄入口，尚未載入或解析這些資料。',
    url: 'https://opendata.cwa.gov.tw/dataset/forecast',
    urlLabel: '氣象署開放資料－預報目錄',
  );
  static const tsunami = CwaProductEntry(
    title: '海嘯資訊（E-A0014-001）',
    description:
        '海嘯資訊為獨立產品。本版只提供官方資料入口，尚未載入；'
        '畫面未顯示資料不代表沒有海嘯。',
    url: '${_landing}E-A0014-001',
    urlLabel: '氣象署開放資料－E-A0014-001',
  );
  static const numerical = CwaProductEntry(
    title: '數值預報模式產品',
    description:
        'WRF 等數值模式資料含 GRIB2 格式，需專業解譯，並非一般 JSON 天氣序列。'
        '本版提供官方說明文件入口，尚未載入或解譯模式資料，也不繪製示意圖。',
    url: 'https://opendata.cwa.gov.tw/opendatadoc/Model/M-A0061.pdf',
    urlLabel: '氣象署數值模式產品說明（M-A0061）',
  );
}
