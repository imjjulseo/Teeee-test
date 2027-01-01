/**
 * Slide Dish 테스트 기록을 받는 스크립트 (docs/records_setup.md, 기획서 E73).
 * 구글 시트의 확장 프로그램 > Apps Script에 그대로 붙여 넣고 "웹 앱"으로 배포한다.
 *
 * 게임이 보내는 것: {"rows":[{"tab":"판","row":{"테스터":"T-ABCDE","줄":12, ...}}, ...]}
 * 답: {"ok":true} = 모두 적음, {"ok":false,"bad":true} = 쓸 수 없는 줄이 있음, {"ok":false} = 바쁨 (게임이 나중에 다시 보낸다)
 *
 * - 처음 보는 탭과 칸은 알아서 만든다. 게임에 잴 값이 늘어도 여기를 고칠 필요가 없다.
 * - 같은 줄이 두 번 오면 (답이 가다가 끊긴 때) 한 번만 적는다: 테스터마다 마지막 줄 번호를 기억한다.
 */

var MAX_ROWS = 500;
var MAX_CELL = 50000;
var TABS = ['판', '레벨', '장부', '사건', '설문', '의견'];
/** 시트가 날짜로 읽어도 되는 칸. 나머지 글은 "1-2"가 날짜가 되거나 "="가 수식이 되지 않게 글 그대로 적는다. */
var DATE_COLUMNS = ['시각'];

function doPost(e) {
  var rows = readRows(e);
  if (rows === null) return answer({ ok: false, bad: true });

  var lock = LockService.getScriptLock();
  if (!lock.tryLock(20000)) return answer({ ok: false });
  try {
    writeRows(rows);
  } finally {
    lock.releaseLock();
  }
  return answer({ ok: true });
}

/** 주소가 살아 있는지 브라우저로 열어 볼 때. */
function doGet() {
  return answer({ ok: true, name: 'Slide Dish 기록' });
}

/** 보낸 것을 읽는다. 모양이 다르면 null. */
function readRows(e) {
  var body;
  try {
    body = JSON.parse(e.postData.contents);
  } catch (error) {
    return null;
  }
  if (!body || !Array.isArray(body.rows) || body.rows.length === 0 || body.rows.length > MAX_ROWS) return null;
  for (var i = 0; i < body.rows.length; i++) {
    if (!isRow(body.rows[i])) return null;
  }
  return body.rows;
}

function isRow(entry) {
  if (!entry || TABS.indexOf(entry.tab) < 0 || !entry.row || typeof entry.row !== 'object') return false;
  if (!/^T-[A-Z2-9]{5}$/.test(String(entry.row['테스터'])) || !(entry.row['줄'] > 0)) return false;
  for (var key in entry.row) {
    if (key.length > 60 || String(entry.row[key]).length >= MAX_CELL) return false;
  }
  return true;
}

function writeRows(rows) {
  var store = PropertiesService.getScriptProperties();
  var last = {};
  var byTab = {};
  rows.forEach(function (entry) {
    var tester = entry.row['테스터'];
    if (!(tester in last)) last[tester] = Number(store.getProperty(tester) || 0);
    if (entry.row['줄'] <= last[tester]) return; // 이미 적은 줄
    last[tester] = entry.row['줄'];
    (byTab[entry.tab] = byTab[entry.tab] || []).push(entry.row);
  });
  for (var tab in byTab) appendTo(tab, byTab[tab]);
  SpreadsheetApp.flush();
  for (var tester in last) store.setProperty(tester, String(last[tester]));
}

function appendTo(tab, rows) {
  var sheet = sheetOf(tab);
  var header = headerOf(sheet, rows);
  var values = rows.map(function (row) {
    return header.map(function (name) {
      return name in row ? cellOf(name, row[name]) : '';
    });
  });
  var start = sheet.getLastRow() + 1;
  var missing = start + values.length - 1 - sheet.getMaxRows();
  if (missing > 0) sheet.insertRowsAfter(sheet.getMaxRows(), missing + 200);
  sheet.getRange(start, 1, values.length, header.length).setValues(values);
}

function sheetOf(tab) {
  var book = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = book.getSheetByName(tab);
  if (sheet === null) {
    sheet = book.insertSheet(tab, book.getNumSheets());
    sheet.setFrozenRows(1);
  }
  return sheet;
}

/** 첫 줄의 칸 이름들. 처음 보는 이름은 오른쪽 끝에 더한다. */
function headerOf(sheet, rows) {
  var width = sheet.getLastColumn();
  var header = width > 0 ? sheet.getRange(1, 1, 1, width).getValues()[0].map(String) : [];
  var before = header.length;
  rows.forEach(function (row) {
    for (var name in row) {
      if (header.indexOf(name) < 0) header.push(name);
    }
  });
  if (header.length > before) {
    var missing = header.length - sheet.getMaxColumns();
    if (missing > 0) sheet.insertColumnsAfter(sheet.getMaxColumns(), missing);
    sheet.getRange(1, before + 1, 1, header.length - before)
      .setNumberFormat('@').setValues([header.slice(before)]).setFontWeight('bold');
  }
  return header;
}

function cellOf(name, value) {
  if (typeof value !== 'string' || value === '' || DATE_COLUMNS.indexOf(name) >= 0) return value;
  return "'" + value; // 앞의 '는 "글 그대로"라는 표시이고 시트에는 보이지 않는다
}

function answer(body) {
  return ContentService.createTextOutput(JSON.stringify(body)).setMimeType(ContentService.MimeType.JSON);
}
