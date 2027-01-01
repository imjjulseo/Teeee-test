/**
 * Appetiles 테스트 기록을 받고 정리하는 스크립트 (docs/records_setup.md, 기획서 E73 · E74).
 * 구글 시트의 확장 프로그램 > Apps Script에 그대로 붙여 넣고 "웹 앱"으로 배포한다.
 *
 * 게임이 보내는 것 (POST): {"rows":[{"tab":"판","row":{"테스터":"T-ABCDE","줄":12, ...}}, ...]}
 * 답: {"ok":true} = 모두 적음, {"ok":false,"bad":true} = 쓸 수 없는 줄이 있음, {"ok":false} = 바쁨 (게임이 나중에 다시 보낸다)
 * 게임이 묻는 것 (GET ?p=game): "설정" 탭의 값과 "질문" 탭에서 팀이 고친 문항. 먼저 떠난 사람의 설문은 ?p=left
 *
 * - 처음 보는 탭과 칸은 알아서 만든다. 게임에 잴 값이 늘어도 여기를 고칠 필요가 없다.
 * - 같은 줄이 두 번 오면 (답이 가다가 끊긴 때) 한 번만 적는다: 테스터마다 마지막 줄 번호를 기억한다.
 * - 시트 위의 메뉴 "Appetiles"에서 요약을 새로 만든다: 요약 · 사람 · 캐릭터 흐름 · 표 · 설문 결과 · 지표 탭.
 */

var MAX_ROWS = 500;
var MAX_CELL = 50000;
/** 의견에 붙는 화면 그림 (JPEG를 글자로 바꾼 것). 시트에는 글자가 아니라 그림으로 넣는다. */
var PICTURE = '그림';
var MAX_PICTURE = 400000;
var PICTURE_HEIGHT = 320;
var TABS = ['판', '레벨', '장부', '사건', '설문', '의견'];
/** 시트가 날짜로 읽어도 되는 칸. 나머지 글은 "1-2"가 날짜가 되거나 "="가 수식이 되지 않게 글 그대로 적는다. */
var DATE_COLUMNS = ['시각'];

// --- 받기 ---------------------------------------------------------------------

function doPost(e) {
  var rows = readRows(e);
  if (rows === null) return answer({ ok: false, bad: true });

  var lock = LockService.getScriptLock();
  if (!lock.tryLock(20000)) return answer({ ok: false });
  try {
    if (bookOf().getSheetByName(SETTINGS_TAB) === null) prepare();
    writeRows(rows);
  } finally {
    lock.releaseLock();
  }
  return answer({ ok: true });
}

/** 그냥 열면 주소가 살아 있는지만 알려 준다 (브라우저로 확인할 때). */
function doGet(e) {
  var page = e && e.parameter ? e.parameter.p : '';
  if (page === 'game') return answer(gameNotes());
  if (page === 'left') return leftPage();
  return answer({ ok: true, name: 'Appetiles 기록' });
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
    if (key.length > 60 || String(entry.row[key]).length >= (key === PICTURE ? MAX_PICTURE : MAX_CELL)) return false;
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
  var pictures = [];
  for (var tab in byTab) pictures = pictures.concat(appendTo(tab, byTab[tab]));
  SpreadsheetApp.flush();
  for (var tester in last) store.setProperty(tester, String(last[tester]));
  pictures.forEach(putPicture); // 그림은 글이 다 적힌 뒤에: 그림 하나가 안 들어가도 줄은 남는다
}

/** 줄들을 끝에 붙이고, 그림을 넣을 자리들을 돌려준다. */
function appendTo(tab, rows) {
  var sheet = sheetOf(tab);
  var header = headerOf(sheet, rows);
  var start = sheet.getLastRow() + 1;
  var pictures = [];
  var values = rows.map(function (row, y) {
    return header.map(function (name, x) {
      if (!(name in row)) return '';
      if (name === PICTURE && row[name] !== '') {
        pictures.push({ sheet: sheet, row: start + y, column: x + 1, data: row[name] });
        return '';
      }
      return cellOf(name, row[name]);
    });
  });
  fit(sheet, start + values.length - 1, header.length);
  sheet.getRange(start, 1, values.length, header.length).setValues(values);
  return pictures;
}

/** 칸 안에 그림을 넣는다. 안 되면 칸 위에 얹고, 그것도 안 되면 그렇다고 적는다. */
function putPicture(place) {
  var cell = place.sheet.getRange(place.row, place.column, 1, 1);
  try {
    cell.setValue(SpreadsheetApp.newCellImage().setSourceUrl('data:image/jpeg;base64,' + place.data).build());
    SpreadsheetApp.flush();
  } catch (inCell) {
    try {
      var blob = Utilities.newBlob(Utilities.base64Decode(place.data), 'image/jpeg', 'screen.jpg');
      var image = place.sheet.insertImage(blob, place.column, place.row);
      image.setWidth(Math.round(image.getWidth() * PICTURE_HEIGHT / image.getHeight())).setHeight(PICTURE_HEIGHT);
    } catch (overCell) {
      cell.setValue('그림을 넣지 못함: ' + overCell);
      return;
    }
  }
  place.sheet.setRowHeight(place.row, PICTURE_HEIGHT);
  place.sheet.setColumnWidth(place.column, Math.round(PICTURE_HEIGHT * 0.56));
}

function bookOf() {
  return SpreadsheetApp.getActiveSpreadsheet();
}

function sheetOf(tab) {
  var book = bookOf();
  var sheet = book.getSheetByName(tab);
  if (sheet === null) {
    sheet = book.insertSheet(tab, book.getNumSheets());
    sheet.setFrozenRows(1);
  }
  return sheet;
}

/** 시트의 칸이 모자라면 늘린다. */
function fit(sheet, rows, columns) {
  if (rows > sheet.getMaxRows()) sheet.insertRowsAfter(sheet.getMaxRows(), rows - sheet.getMaxRows() + 200);
  if (columns > sheet.getMaxColumns()) sheet.insertColumnsAfter(sheet.getMaxColumns(), columns - sheet.getMaxColumns());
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
    fit(sheet, 1, header.length);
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

// --- 메뉴와 팀이 고치는 탭 ------------------------------------------------------

var SETTINGS_TAB = '설정';
var QUESTIONS_TAB = '질문';
var MAX_CHOICES = 8;
/** 설정 탭에 처음 적어 두는 것: 이름, 값, 설명. */
var SETTINGS = [
  ['마지막 날', '', '2027-01-15처럼 적으면 그날부터 마무리 설문이 떠요. 비우면 뜨지 않아요'],
  ['설문', '켬', '끔으로 바꾸면 모든 설문이 뜨지 않아요 (의견 보내기는 그대로)'],
  ['요약에 넣을 묶음', '테스터', '테스터, 팀원, 개발 중 하나. 비우면 모두'],
];

function onOpen() {
  SpreadsheetApp.getUi().createMenu('Appetiles')
    .addItem('요약 새로 만들기', 'buildReports')
    .addItem('설정 · 질문 탭 만들기', 'prepare')
    .addToUi();
}

/** 설정 · 질문 탭을 만든다. 이미 있으면 빠진 줄만 더한다 (팀이 고친 글은 그대로). */
function prepare() {
  fillMissing(SETTINGS_TAB, ['이름', '값', '설명'], SETTINGS);
  var header = ['문항', '누구에게', '질문'];
  for (var i = 1; i <= MAX_CHOICES; i++) header.push('보기 ' + i);
  header.push('끄기');
  fillMissing(QUESTIONS_TAB, header, QUESTIONS.map(function (question) {
    var line = [question.id, question.who, question.q].concat(question.o);
    while (line.length < header.length) line.push('');
    return line;
  }));
}

function fillMissing(tab, header, lines) {
  var sheet = sheetOf(tab);
  var known = sheet.getLastRow() > 0 ? sheet.getRange(1, 1, sheet.getLastRow(), 1).getValues().map(function (r) { return String(r[0]); }) : [];
  var missing = (known.length === 0 ? [header] : []).concat(lines.filter(function (line) { return known.indexOf(line[0]) < 0; }));
  if (missing.length === 0) return;
  fit(sheet, known.length + missing.length, header.length);
  sheet.getRange(known.length + 1, 1, missing.length, header.length).setNumberFormat('@').setValues(missing);
  sheet.getRange(1, 1, 1, header.length).setFontWeight('bold');
}

/** 게임에 알려 줄 것: 설정 값과 팀이 고친 문항만. */
function gameNotes() {
  var notes = { ok: true, settings: {}, questions: {} };
  tableOf(SETTINGS_TAB).forEach(function (row) { notes.settings[row['이름']] = row['이름'] === '마지막 날' ? dayOf(row['값']) : String(row['값']).trim(); });
  var defaults = {};
  QUESTIONS.forEach(function (question) { defaults[question.id] = question; });
  tableOf(QUESTIONS_TAB).forEach(function (row) {
    var known = defaults[row['문항']];
    if (!known) return;
    var change = {};
    if (String(row['끄기']).trim() !== '') change.off = true;
    var text = String(row['질문']).trim();
    if (text !== '' && text !== known.q) change.q = text;
    var choices = known.o.map(function (was, i) { return String(row['보기 ' + (i + 1)]).trim() || was; });
    if (choices.join('\n') !== known.o.join('\n')) change.o = choices;
    if (Object.keys(change).length > 0) notes.questions[known.id] = change;
  });
  return notes;
}

// --- 먼저 떠난 사람 (단톡방 링크: 배포 주소 뒤에 ?p=left) --------------------------

var LEFT_QUESTIONS = [
  { q: '마지막으로 켠 뒤에 어떻게 지냈나요?', o: ['바빠서 잊고 있었어요', '더 할 것이 없다고 느꼈어요', '어려워서 손이 안 갔어요', '다른 게임을 했어요', '기타'] },
  { q: '다시 켠다면 무엇 때문일까요?', o: ['새 캐릭터', '친구와 점수 겨루기', '새로운 판', '아마 안 켤 것 같아요', '기타'] },
];

function leftPage() {
  var body = LEFT_QUESTIONS.map(function (question, i) {
    return '<h2>' + question.q + '</h2>' + question.o.map(function (choice) {
      return '<label><input type="radio" name="q' + i + '" value="' + choice + '"> ' + choice + '</label>';
    }).join('') + '<input type="text" name="t' + i + '" maxlength="200" placeholder="기타를 골랐다면 짧게 적어 주세요">';
  }).join('');
  var html = '<!DOCTYPE html><html><head><base target="_top"><style>'
    + 'body{font:17px/1.5 sans-serif;max-width:520px;margin:0 auto;padding:24px;color:#22243a;background:#faf8f0}'
    + 'h1{font-size:24px}h2{font-size:19px;margin:28px 0 8px}label{display:block;padding:12px 14px;margin:6px 0;background:#fff;border:1px solid #ddd6c4;border-radius:12px}'
    + 'input[type=text]{width:100%;box-sizing:border-box;padding:12px;font-size:16px;border:1px solid #ddd6c4;border-radius:12px}'
    + 'button{width:100%;margin-top:28px;padding:16px;font-size:18px;font-weight:bold;color:#fff;background:#3b74e0;border:0;border-radius:14px}'
    + '</style></head><body><form id="f"><h1>Appetiles를 해 주셔서 고마워요</h1><p>두 가지만 여쭤볼게요. 이름은 모으지 않아요.</p>' + body
    + '<button type="submit">보내기</button></form><script>'
    + 'var f=document.getElementById("f");f.onsubmit=function(){var a=' + JSON.stringify(LEFT_QUESTIONS.map(function () { return 0; }))
    + '.map(function(_,i){return [(f["q"+i].value||""),f["t"+i].value];});var b=f.querySelector("button");b.disabled=true;b.textContent="보내는 중";'
    + 'google.script.run.withSuccessHandler(function(){f.innerHTML="<h1>고마워요!</h1><p>창을 닫아도 돼요.</p>";})'
    + '.withFailureHandler(function(){b.disabled=false;b.textContent="다시 보내기";}).saveLeft(a);return false;};</script></body></html>';
  return HtmlService.createHtmlOutput(html).setTitle('Appetiles').addMetaTag('viewport', 'width=device-width, initial-scale=1');
}

/** 떠난 사람의 답 [[고른 것, 쓴 글], …]을 설문 탭에 적는다 (위의 쪽에서 부른다). */
function saveLeft(answers) {
  var rows = LEFT_QUESTIONS.map(function (question, i) {
    var given = (Array.isArray(answers) && answers[i]) || ['', ''];
    var picked = question.o.indexOf(given[0]) >= 0 ? given[0] : '';
    return { '테스터': '떠난 사람', '묶음': '테스터', '시각': Utilities.formatDate(new Date(), bookOf().getSpreadsheetTimeZone(), 'yyyy-MM-dd HH:mm:ss'),
      '설문': '떠난 사람', '문항': '떠난 사람 ' + (i + 1), '질문': question.q, '답': picked, '쓴 글': String(given[1] || '').slice(0, 200), '넘어감': picked === '' ? '예' : '' };
  });
  var lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try {
    appendTo('설문', rows);
  } finally {
    lock.releaseLock();
  }
}

// --- 요약 (메뉴에서 새로 만든다. 만들 때마다 탭을 통째로 다시 쓴다) ---------------------

var REPORT_NOTE = '이 탭은 메뉴 Appetiles > 요약 새로 만들기로 다시 만들어져요. 여기에 적은 것은 지워져요.';
var WARN = '#ffe08a';
var HEAD = '#dfe7f5';
/** 캐릭터 흐름의 칸 색. */
var FLOW_COLORS = ['#ffd6d6', '#ffe3c2', '#fff3b8', '#dff3c4', '#c8f0dc', '#c6ecf5', '#cfdcff', '#e0d1ff', '#f7d1f2', '#e3dccf', '#d3e0e8', '#f5e6ff'];
/** 보통 실력(2분 · 5,000점)이 그 레벨에 닿는 판 수 (docs/playtest_plan.md 4-1장의 계산). */
var LEVEL_PACE = { 5: 3, 10: 7, 15: 13, 20: 21, 25: 33, 30: 52 };
/** 업적 후보로 보지 않는 숫자 칸. */
var NOT_METRICS = ['줄', '유닉스', '접속', '판 번호', '레벨', '그전 최고 기록', '그전 캐릭터 최고', '지난 판 뒤 초', '보드 단계', '색 수', '제한시간', '조작 수', '평균 프레임', '끊긴 프레임',
  '부활 제안', '부활 뒤 점수', '매치 공백 시작 초', '마지막 매치 뒤 초', '30초마다 남은 시간'];

function buildReports() {
  var data = loadData();
  writeTab('요약', summaryTables(data));
  writeTab('사람', [peopleTable(data)]);
  writeTab('캐릭터 흐름', [flowTable(data)]);
  writeTab('표', detailTables(data));
  writeTab('설문 결과', [surveyTable(data)]);
  writeTab('지표', [metricTable(data)]);
  bookOf().toast('테스터 ' + data.people.length + '명, 판 ' + data.runs.length + '개로 만들었어요', 'Appetiles');
}

function loadData() {
  var group = '';
  tableOf(SETTINGS_TAB).forEach(function (row) { if (row['이름'] === '요약에 넣을 묶음') group = String(row['값']).trim(); });
  var load = function (tab) {
    return tableOf(tab).filter(function (row) { return group === '' || row['묶음'] === group; });
  };
  var data = { group: group, all: load('판'), levels: load('레벨'), ledger: load('장부'), events: load('사건'), surveys: load('설문'), opinions: load('의견') };
  data.real = data.all.filter(function (row) { return row['종류'] === '실전'; });
  data.runs = data.real.filter(function (row) { return row['끝'] === '결과'; });
  data.people = unique([].concat(data.all, data.events).map(function (row) { return row['테스터']; }));
  return data;
}

/** 탭을 [{칸 이름: 값}]으로 읽는다. 없는 탭은 빈 목록. */
function tableOf(tab) {
  var sheet = bookOf().getSheetByName(tab);
  if (sheet === null || sheet.getLastRow() < 2) return [];
  var cells = sheet.getRange(1, 1, sheet.getLastRow(), sheet.getLastColumn()).getValues();
  var header = cells[0].map(String);
  return cells.slice(1).map(function (line) {
    var row = {};
    header.forEach(function (name, x) { row[name] = line[x]; });
    return row;
  });
}

/** 표: {title, header, rows: [{cells, warn, colors}]} */
function writeTab(tab, tables) {
  var lines = [[REPORT_NOTE]];
  var colors = [[]];
  var heads = [];
  tables.forEach(function (table) {
    lines.push([], [table.title], table.header);
    colors.push([], [], table.header.map(function () { return HEAD; }));
    heads.push(lines.length - 1, lines.length);
    table.rows.forEach(function (row) {
      lines.push(row.cells);
      colors.push(row.colors || row.cells.map(function () { return row.warn ? WARN : null; }));
    });
    if (table.rows.length === 0) { lines.push(['아직 기록이 없어요']); colors.push([]); }
  });
  var width = lines.reduce(function (w, line) { return Math.max(w, line.length); }, 1);
  var square = function (matrix, blank) { return matrix.map(function (line) { line = line.slice(); while (line.length < width) line.push(blank); return line; }); };
  var sheet = sheetOf(tab);
  sheet.clear();
  sheet.setFrozenRows(0);
  fit(sheet, lines.length, width);
  sheet.getRange(1, 1, lines.length, width).setValues(square(lines, '').map(function (line) {
    return line.map(function (value) { return typeof value === 'string' && value !== '' ? "'" + value : value; });
  })).setBackgrounds(square(colors, null));
  heads.forEach(function (row) { sheet.getRange(row, 1, 1, width).setFontWeight('bold'); });
}

// 세는 도구

function unique(list) { return list.filter(function (value, i) { return value !== '' && list.indexOf(value) === i; }); }
function numbers(rows, name) { return rows.map(function (row) { return row[name]; }).filter(function (v) { return v !== '' && v !== undefined && v !== null && !isNaN(v); }).map(Number); }
function sum(list) { return list.reduce(function (a, b) { return a + b; }, 0); }
function total(rows, name) { return sum(numbers(rows, name)); }
function round(value, digits) { var k = Math.pow(10, digits || 0); return Math.round(value * k) / k; }
function share(part, whole) { return whole > 0 ? part / whole : 0; }
function percent(value) { return Math.round(value * 100) + '%'; }
/** 위에서 top만큼의 자리에 있는 값 (0.5 = 가운데). 없으면 ''. */
function rank(list, top) {
  if (list.length === 0) return '';
  var sorted = list.slice().sort(function (a, b) { return b - a; });
  return round(sorted[Math.min(Math.floor(sorted.length * top), sorted.length - 1)], 2);
}
function middle(list) { return rank(list, 0.5); }
function groupBy(rows, name) {
  var groups = {};
  rows.forEach(function (row) { (groups[row[name]] = groups[row[name]] || []).push(row); });
  return groups;
}
function dayOf(value) {
  if (value instanceof Date) return Utilities.formatDate(value, bookOf().getSpreadsheetTimeZone(), 'yyyy-MM-dd');
  return String(value === undefined || value === null ? '' : value).trim().slice(0, 10);
}
function dayNumber(day) { return Math.round(Date.parse(day + 'T00:00:00Z') / 86400000); }
/** "별=3, 힌트=1" → {별: '3', 힌트: '1'} */
function detailOf(row) {
  var found = {};
  String(row['자세히'] || '').split(', ').forEach(function (part) {
    var at = part.indexOf('=');
    if (at > 0) found[part.slice(0, at)] = part.slice(at + 1);
  });
  return found;
}
/** 두 값이 함께 오르는 정도 (-1~1). */
function together(a, b) {
  if (a.length < 5) return 0;
  var ma = sum(a) / a.length, mb = sum(b) / b.length;
  var top = sum(a.map(function (x, i) { return (x - ma) * (b[i] - mb); }));
  var under = Math.sqrt(sum(a.map(function (x) { return (x - ma) * (x - ma); })) * sum(b.map(function (x) { return (x - mb) * (x - mb); })));
  return under > 0 ? top / under : 0;
}
function eventsOf(data, kind) { return data.events.filter(function (row) { return row['사건'] === kind; }); }

// 요약 탭: 기획(docs/playtest_plan.md)의 "이러면"을 하나씩 계산해, 걸린 줄을 노랗게 칠한다

function summaryTables(data) {
  var runs = data.runs;
  var line = function (what, value, warn, meaning, fix) { return { cells: [what, value, warn ? '봐 주세요' : '', meaning, fix], warn: warn }; };
  var header = ['본 것', '값', '', '이러면 고쳐요', '고칠 것'];

  var people = data.people.length;
  var head = [
    line('테스터', people, false, '', ''),
    line('끝까지 한 판', runs.length, false, '', ''),
    line('한 사람이 한 판 수 (가운데)', middle(data.people.map(function (who) { return runs.filter(function (r) { return r['테스터'] === who; }).length; })), false, '', ''),
    line('판 길이 초 (가운데)', middle(numbers(runs, '판 길이 초')), false, '', ''),
    line('점수 (가운데 / 위 10%)', middle(numbers(runs, '점수')) + ' / ' + rank(numbers(runs, '점수'), 0.1), false, '', ''),
    line('들어온 의견', data.opinions.length, false, '', ''),
  ];

  var stuck = share(numbers(runs, '마지막 매치 뒤 초').filter(function (v) { return v >= 10; }).length, runs.length);
  var speed = runs.filter(function (r) { return r['판 길이 초'] > 0; });
  var byHand = together(speed.map(function (r) { return r['이동'] / r['판 길이 초']; }), speed.map(function (r) { return r['점수'] / r['판 길이 초']; }));
  var few = total(runs, '1~4수 매치'), some = total(runs, '5~7수 매치'), many = total(runs, '8수 넘는 매치');
  var back = share(total(runs, '바로 되돌린 이동'), total(runs, '이동'));
  var unused = share(total(runs, '족보를 못 채운 매치'), total(runs, '매치'));
  var full = runs.filter(function (r) { return r['보드 단계'] >= 3; });
  var fours = share(total(full, '4칸 족보'), full.length);
  var lost = share(total(runs, '코인 블록 사라짐'), total(runs, '코인 블록 생김'));
  var short = share(total(data.real, '짧아서 무시된 밀기'), total(data.real, '스와이프') + total(data.real, '짧아서 무시된 밀기'));
  var quits = share(data.real.length - runs.length, data.real.length);
  var revived = data.real.filter(function (r) { return r['부활 뒤 점수'] !== '' && r['부활 뒤 점수'] !== undefined; });
  var gain = middle(revived.map(function (r) { return share(r['부활 뒤 점수'], r['점수']) * 100; }));
  var onward = eventsOf(data, '결과 화면');
  var again = share(onward.filter(function (r) { return r['대상'] === '다시 시작'; }).length, onward.length);
  var hitches = Object.entries(groupBy(data.real, '기기')).map(function (pair) { return [pair[0], middle(numbers(pair[1], '끊긴 프레임'))]; }).sort(function (a, b) { return b[1] - a[1]; });
  var play = [
    line('마지막 10초에 매치가 없던 판', percent(stuck), stuck > 0.3, '30%가 넘는다 = 막혀서 끝난다', '매치 시간, 씨앗이 자라는 시간'),
    line('가장 길게 막힌 때 (가운데, 시작 뒤 초)', middle(numbers(runs, '매치 공백 시작 초')), false, '한때에 몰리면 그때 판이 말라 있다', '씨앗 색 나누기, 자라는 시간'),
    line('손이 빠를수록 점수가 높은 정도 (-1~1)', round(byHand, 2), byHand > 0.7, '0.7이 넘는다 = 손 빠르기 게임이다', '족보 점수, 매치 시간'),
    line('매치당 이동 1~4 / 5~7 / 8+', [few, some, many].map(function (n) { return percent(share(n, few + some + many)); }).join(' / '), share(few, few + some + many) > 0.8, '1~4수가 80%를 넘는다 = 계획하지 않는다', '족보 점수, 시작 판'),
    line('바로 되돌린 이동', percent(back), back > 0.2, '5번에 1번이 넘는다 = 헤맨다', '튜토리얼, 판 표시'),
    line('족보를 못 채운 매치', percent(unused), unused > 0.5, '절반이 넘는다 = 족보를 안 본다', '족보 카드 크기와 자리'),
    line('한 판에 완성한 4칸 족보 (Lv3부터)', round(fours, 2), full.length > 0 && fours < 0.5, '두 판에 하나도 안 된다', '족보 점수, 칸 수'),
    line('사라진 코인 블록', percent(lost), lost > 0.5, '절반이 넘는다 = 안 보이거나 너무 짧다', '코인 확률, 시간, 그림'),
    line('짧아서 무시된 밀기', percent(short), short > 0.05, '20번에 1번이 넘는다', '스와이프 기준 거리'),
    line('부활한 판 / 제안한 판', revived.length + ' / ' + data.real.filter(function (r) { return r['부활 제안'] > 0; }).length, false, '', ''),
    line('부활 뒤에 얻은 점수 몫 (가운데)', gain === '' ? '' : Math.round(gain) + '%', gain !== '' && gain < 10, '10%가 안 된다 = 부활할 까닭이 없다', '부활 시간, 가격'),
    line('결과에서 바로 다시 시작', percent(again), false, '', '결과 화면'),
    line('도중에 나가거나 다시 시작한 판', percent(quits), quits > 0.15, '15%가 넘는다 = 시작 판 운이 크다', '시작 판'),
    line('자주 끊긴 기기 (판마다 끊긴 프레임)', hitches.slice(0, 3).map(function (p) { return p[0] + ' ' + p[1]; }).join(', '), hitches.length > 0 && hitches[0][1] > 30, '30번이 넘는 기기가 있다', '이펙트'),
  ];

  var firsts = Object.values(groupBy(runs, '테스터')).map(function (list) { return list.reduce(function (a, b) { return Number(a['판 번호']) <= Number(b['판 번호']) ? a : b; }); });
  var firstRecipe = middle(numbers(firsts, '첫 족보 초'));
  var ruleEnds = eventsOf(data, '튜토리얼 끝').filter(function (r) { return r['대상'] === '규칙'; });
  var ruleSkips = eventsOf(data, '튜토리얼 건너뜀').filter(function (r) { return r['대상'] === '규칙'; });
  var start = [
    line('규칙 튜토리얼 끝냄 / 건너뜀', ruleEnds.length + ' / ' + ruleSkips.length, ruleSkips.length > ruleEnds.length, '건너뛴 사람이 더 많다', '튜토리얼 길이'),
    line('규칙 튜토리얼 걸린 초 (가운데)', middle(numbers(ruleEnds, '걸린 초')), false, '', ''),
    line('첫 판의 첫 매치까지 초 (가운데)', middle(numbers(firsts, '첫 매치 초')), false, '', ''),
    line('첫 판의 첫 족보까지 초 (가운데)', firstRecipe, firstRecipe !== '' && firstRecipe > 30, '30초가 넘는다 = 배운 것이 안 남았다', '튜토리얼의 족보 단계'),
  ];

  var earned = data.ledger.filter(function (r) { return r['재화'] === '코인' && r['얼마'] > 0 && r['이유'] !== '디버그'; });
  var income = function (reason) { return share(total(earned.filter(function (r) { return r['이유'] === reason; }), '얼마'), total(earned, '얼마')); };
  var pulls = data.ledger.filter(function (r) { return r['재화'] === '코인' && r['이유'] === '뽑기'; });
  var gaps = [];
  Object.values(groupBy(pulls, '테스터')).forEach(function (list) { for (var i = 1; i < list.length; i++) gaps.push(list[i]['판 번호'] - list[i - 1]['판 번호']); });
  var spent = data.ledger.filter(function (r) { return r['재화'] === '다이아' && r['얼마'] < 0; });
  var firstSpent = Object.values(groupBy(spent, '테스터')).map(function (list) { return list[0]['이유']; });
  var rich = lastBalances(data, '코인').filter(function (n) { return n >= 500; }).length;
  var money = [
    line('코인을 번 곳: 판 / 레벨 / 업적 / 퍼즐', ['판', '레벨 보상', '업적', '퍼즐'].map(function (r) { return percent(income(r)); }).join(' / '), earned.length > 0 && Math.abs(income('판') - 0.5) > 0.25, '목표는 판 50% · 레벨 10% · 업적 14%', '레벨과 업적 보상'),
    line('뽑기 사이의 판 수 (가운데)', middle(gaps), middle(gaps) !== '' && middle(gaps) > 8, '8판이 넘는다 = 너무 멀다', '뽑기 가격, 코인 계수'),
    line('코인 500개 넘게 들고 있는 사람', rich + ' / ' + people, people > 0 && share(rich, people) > 0.4, '40%가 넘는다 = 뽑을 마음이 없거나 모른다', '뽑기 매력, 알림'),
    line('다이아를 처음 쓴 곳', counted(firstSpent), false, '', '가격'),
    line('다이아를 하나도 안 쓴 사람', (people - firstSpent.length) + ' / ' + people, people > 0 && firstSpent.length < people * 0.5, '절반이 넘는다 = 쓸 곳을 모른다', '첫 안내, 상품'),
    line('경험치 2배를 쓴 수', eventsOf(data, '경험치 2배').length, people > 0 && eventsOf(data, '경험치 2배').length < people, '한 사람에 한 번도 안 된다 = 있는 줄 모른다', '결과 화면 버튼'),
  ];

  var days = activeDays(data);
  var last = Math.max.apply(null, [0].concat(Object.values(days).map(function (list) { return list[list.length - 1]; })));
  var back1 = comeback(days, last, 1), back3 = comeback(days, last, 3);
  var visits = Object.values(groupBy(data.real, '테스터')).map(function (list) { return list.length / Math.max(unique(list.map(function (r) { return r['접속']; })).length, 1); });
  var stay = [
    line('첫날 뒤로 다시 온 사람', back1.text, back1.of > 0 && back1.came / back1.of < 0.4, '40%가 안 된다', '다음 날 목표 (경험치 2배, 업적)'),
    line('사흘이 지나서도 온 사람', back3.text, back3.of > 0 && back3.came / back3.of < 0.25, '25%가 안 된다', '오래 할 목표'),
    line('켤 때마다 한 판 수 (가운데)', middle(visits), middle(visits) !== '' && middle(visits) <= 2, '2판이 안 넘는다', '판 길이, 결과 화면'),
  ];
  return [
    { title: '한눈에' + (data.group === '' ? '' : ' (' + data.group + '만)'), header: ['본 것', '값', '', '', ''], rows: head },
    { title: '판', header: header, rows: play },
    { title: '튜토리얼', header: header, rows: start },
    { title: '경제', header: header, rows: money },
    { title: '다시 오는가', header: header, rows: stay },
  ];
}

/** "가 3, 나 1" (많은 것부터). unit = 수 뒤에 붙일 말. */
function counted(list, unit) {
  var count = {};
  list.forEach(function (value) { count[value] = (count[value] || 0) + 1; });
  return Object.keys(count).sort(function (a, b) { return count[b] - count[a]; }).map(function (key) { return key + ' ' + count[key] + (unit || ''); }).join(', ');
}

function lastBalances(data, currency) {
  return Object.values(groupBy(data.ledger.filter(function (r) { return r['재화'] === currency; }), '테스터')).map(function (list) { return Number(list[list.length - 1]['남은 양']); });
}

/** 테스터마다 접속한 날 번호 (이른 날부터). */
function activeDays(data) {
  var days = {};
  [].concat(data.events, data.all).forEach(function (row) {
    var day = dayNumber(dayOf(row['시각']));
    if (isNaN(day)) return;
    var list = days[row['테스터']] = days[row['테스터']] || [];
    if (list.indexOf(day) < 0) list.push(day);
  });
  for (var who in days) days[who].sort(function (a, b) { return a - b; });
  return days;
}

/** 첫날부터 gap일이 지난 사람 중 그날이나 그 뒤에 다시 온 사람. */
function comeback(days, today, gap) {
  var ready = Object.values(days).filter(function (list) { return today - list[0] >= gap; });
  var came = ready.filter(function (list) { return list.some(function (day) { return day - list[0] >= gap; }); });
  return { came: came.length, of: ready.length, text: came.length + ' / ' + ready.length };
}

// 사람 탭: 한 사람 = 한 줄

function peopleTable(data) {
  var days = activeDays(data);
  var rows = data.people.map(function (who) {
    var mine = function (list) { return list.filter(function (r) { return r['테스터'] === who; }); };
    var real = mine(data.real), runs = mine(data.runs), events = mine(data.events), surveys = mine(data.surveys);
    var levels = [].concat(mine(data.all), events).map(function (r) { return Number(r['레벨']) || 1; });
    var tutorial = events.filter(function (r) { return r['대상'] === '규칙' && (r['사건'] === '튜토리얼 끝' || r['사건'] === '튜토리얼 건너뜀'); })[0];
    var latest = events[events.length - 1] || {};
    var answered = function (name) { return surveys.filter(function (r) { return r['설문'] === name && r['답'] !== ''; }).length || ''; };
    var mineDays = days[who] || [];
    return { cells: [who, latest['기기'] || '', mineDays.length > 0 ? new Date(mineDays[0] * 86400000).toISOString().slice(0, 10) : '', dayOf(latest['시각']), mineDays.length, unique(events.map(function (r) { return r['접속']; })).length,
      real.length, round(total(real, '판 길이 초') / 60), Math.max.apply(null, [0].concat(numbers(runs, '점수'))), Math.max.apply(null, [1].concat(levels)),
      events.filter(function (r) { return r['사건'] === '캐릭터 얻음'; }).length, tutorial ? (tutorial['사건'] === '튜토리얼 끝' ? '끝냄 ' : '건너뜀 ') + Math.round(tutorial['걸린 초']) + '초' : '',
      runs.slice(-3).map(function (r) { return r['점수']; }).join(', '), latest['화면'] || '', answered('시작'), answered('첫인상'), answered('중간'), answered('마무리'), mine(data.opinions).length || ''] };
  });
  rows.sort(function (a, b) { return b.cells[6] - a.cells[6]; });
  return { title: '사람마다 (판을 많이 한 순서)', header: ['테스터', '기기', '첫날', '마지막으로 온 날', '온 날 수', '켠 수', '판', '판 시간(분)', '최고 점수', '레벨', '얻은 캐릭터', '튜토리얼', '마지막 세 판', '마지막 화면', '시작 답', '첫인상 답', '중간 답', '마무리 답', '의견'], rows: rows };
}

// 캐릭터 흐름 탭: 한 사람 = 한 줄, 판 순서대로 쓴 캐릭터

function flowTable(data) {
  var names = unique(data.real.map(function (r) { return r['캐릭터']; }));
  var longest = 0;
  var rows = Object.keys(groupBy(data.real, '테스터')).map(function (who) {
    var runs = data.real.filter(function (r) { return r['테스터'] === who; });
    longest = Math.max(longest, runs.length);
    var switches = runs.filter(function (r, i) { return i > 0 && runs[i - 1]['캐릭터'] !== r['캐릭터']; }).length;
    return {
      cells: [who, runs.length, switches].concat(runs.map(function (r) { return r['캐릭터'] + ' ' + r['점수'] + (r['끝'] === '결과' ? '' : ' (' + r['끝'] + ')'); })),
      colors: [null, null, null].concat(runs.map(function (r) { return FLOW_COLORS[names.indexOf(r['캐릭터']) % FLOW_COLORS.length]; })),
    };
  });
  var header = ['테스터', '판', '바꾼 수'];
  for (var i = 1; i <= longest; i++) header.push(i + '판');
  return { title: '판 순서대로 쓴 캐릭터와 점수', header: header, rows: rows };
}

// 표 탭: 캐릭터 · 레벨 · 튜토리얼 단계 · 퍼즐 · 업적 · 화면

function detailTables(data) {
  return [characterTable(data), levelTable(data), stepTable(data), puzzleTable(data), achievementTable(data), screenTable(data)];
}

function characterTable(data) {
  var looks = eventsOf(data, '캐릭터 봄'), got = eventsOf(data, '캐릭터 얻음'), equips = eventsOf(data, '장착'), trials = eventsOf(data, '체험 시작');
  var of = function (list, name) { return list.filter(function (r) { return r['대상'] === name; }); };
  var names = unique([].concat(data.real.map(function (r) { return r['캐릭터']; }), looks.map(function (r) { return r['대상']; }), got.map(function (r) { return r['대상']; })));
  var rows = names.map(function (name) {
    var runs = data.runs.filter(function (r) { return r['캐릭터'] === name; });
    var seen = of(looks, name);
    var stopped = seen.filter(function (r) { return r['수'] > 0 || Number(r['걸린 초']) >= 3; });
    return { cells: [name, runs.length, unique(runs.map(function (r) { return r['테스터']; })).length, of(equips, name).length, middle(numbers(runs, '점수')), middle(numbers(runs, '발동')),
      unique(of(got, name).map(function (r) { return r['테스터']; })).length, seen.length, seen.length > 0 ? percent(stopped.length / seen.length) : '', of(trials, name).length] };
  });
  rows.sort(function (a, b) { return b.cells[1] - a.cells[1]; });
  return { title: '캐릭터', header: ['캐릭터', '판', '쓴 사람', '골라서 바꾼 수', '점수 (가운데)', '발동 (가운데)', '얻은 사람', '본 수', '3초 넘게 보거나 누름', '체험'], rows: rows };
}

function levelTable(data) {
  var groups = groupBy(data.levels, '오른 레벨');
  var rows = Object.keys(groups).sort(function (a, b) { return a - b; }).map(function (level) {
    var list = groups[level], games = middle(numbers(list, '판 수')), pace = LEVEL_PACE[level] || '';
    return { cells: [Number(level), list.length, games, pace, round(middle(numbers(list, '판 시간 초')) / 60, 1), middle(numbers(list, '캐릭터 수')), counted(list.map(function (r) { return r['가장 높은 등급']; }))],
      warn: pace !== '' && (games > pace * 2 || games < pace / 2) };
  });
  return { title: '레벨 (노란 줄 = 보통 실력의 계산보다 2배 넘게 빠르거나 느림)', header: ['레벨', '닿은 사람', '판 수 (가운데)', '계산한 판 수', '판 시간 분 (가운데)', '캐릭터 수 (가운데)', '가장 높은 등급'], rows: rows };
}

function stepTable(data) {
  var groups = groupBy(eventsOf(data, '튜토리얼 단계').filter(function (r) { return String(r['대상']).indexOf('규칙') === 0; }), '대상');
  var usual = middle(Object.values(groups).map(function (list) { return middle(numbers(list, '걸린 초')); }));
  var rows = Object.keys(groups).sort().map(function (name) {
    var list = groups[name], time = middle(numbers(list, '걸린 초'));
    var ends = list.map(function (r) { return detailOf(r)['끝']; }).filter(function (end) { return end !== '마침'; });
    return { cells: [name, list.length, time, middle(numbers(list, '수')), Math.max.apply(null, [0].concat(list.map(function (r) { return Number(detailOf(r)['힌트']) || 0; }))), counted(ends)], warn: time > usual * 2 || ends.length >= 2 };
  });
  return { title: '튜토리얼 단계 (노란 줄 = 다른 단계보다 2배 넘게 걸리거나 두 명 넘게 나감)', header: ['단계', '한 사람', '걸린 초 (가운데)', '이동 (가운데)', '가장 깊은 힌트', '나가거나 건너뜀'], rows: rows };
}

function puzzleTable(data) {
  var groups = groupBy(eventsOf(data, '퍼즐'), '대상');
  var rows = Object.keys(groups).sort().map(function (name) {
    var list = groups[name];
    var solved = list.filter(function (r) { return detailOf(r)['끝'] !== '그만둠'; });
    return { cells: [name, unique(list.map(function (r) { return r['테스터']; })).length, list.length, solved.length, solved.filter(function (r) { return detailOf(r)['별'] === '3'; }).length,
      middle(numbers(solved, '걸린 초')), middle(solved.map(function (r) { return r['수'] - detailOf(r)['최소']; })), list.length - solved.length], warn: list.length > solved.length * 2 };
  });
  return { title: '퍼즐 (노란 줄 = 푼 것보다 그만둔 것이 많음)', header: ['퍼즐', '한 사람', '시도', '풀었음', '별 3개', '걸린 초 (가운데)', '최소보다 더 쓴 수 (가운데)', '그만둠'], rows: rows };
}

function achievementTable(data) {
  var groups = groupBy(eventsOf(data, '업적 달성'), '대상');
  var rows = Object.keys(groups).map(function (name) {
    return { cells: [name, unique(groups[name].map(function (r) { return r['테스터']; })).length, middle(numbers(groups[name], '판 번호'))] };
  });
  rows.sort(function (a, b) { return b.cells[1] - a.cells[1]; });
  return { title: '업적', header: ['업적', '달성한 사람', '몇 판째 (가운데)'], rows: rows };
}

function screenTable(data) {
  var groups = groupBy(eventsOf(data, '화면'), '대상');
  var rows = Object.keys(groups).map(function (name) {
    var list = groups[name];
    return { cells: [name, unique(list.map(function (r) { return r['테스터']; })).length, list.length, round(total(list, '걸린 초') / 60, 1), middle(numbers(list, '걸린 초')), counted(list.map(function (r) { return detailOf(r)['다음']; }))] };
  });
  rows.sort(function (a, b) { return b.cells[3] - a.cells[3]; });
  return { title: '화면', header: ['화면', '연 사람', '연 수', '머문 시간 분 (모두)', '머문 초 (가운데)', '다음에 간 곳'], rows: rows };
}

// 설문 결과 탭: 문항마다 한 줄

function surveyTable(data) {
  var groups = groupBy(data.surveys, '문항');
  var order = QUESTIONS.map(function (question) { return question.id; });
  var place = function (id) { var at = order.indexOf(id.split(' · ')[0]); return at < 0 ? order.length : at; };
  var rows = Object.keys(groups).sort(function (a, b) { return place(a) - place(b); }).map(function (id) {
    var list = groups[id], ours = QUESTIONS[place(id)] || { q: '', who: '' };
    var given = list.filter(function (r) { return r['답'] !== ''; });
    var scores = numbers(given, '점수');
    var picks = function (r) { return r['점수'] !== '' && r['점수'] !== undefined ? [r['답'] + '점'] : String(r['답']).split(' / ').filter(function (pick) { return pick !== '글'; }); };
    var led = given.filter(function (r) { return r['앞 답'] !== '' && r['앞 답'] !== undefined && isNaN(r['앞 답']); });
    return { cells: [id, ours.who || '모두', ours.q.indexOf('{') >= 0 ? ours.q : list[list.length - 1]['질문'], given.length, list.length - given.length, scores.length > 0 ? round(sum(scores) / scores.length, 1) : '',
      counted([].concat.apply([], given.map(picks)), '명'),
      unique(list.map(function (r) { return String(r['쓴 글'] || ''); })).join(' | '),
      unique(led.map(function (r) { return r['앞 답']; })).length > 1 ? counted([].concat.apply([], led.map(function (r) { return picks(r).map(function (pick) { return r['앞 답'] + ' → ' + pick; }); })), '명') : ''] };
  });
  return { title: '설문 결과', header: ['문항', '누구에게', '질문', '답한 수', '넘어간 수', '평균 점수', '답마다', '직접 쓴 글', '앞에서 고른 것 → 답'], rows: rows };
}

// 지표 탭: 업적의 입문 · 숙련 · 극한으로 옮길 수 있게 판마다 센 값의 자리

function metricTable(data) {
  var names = data.runs.length > 0 ? Object.keys(data.runs[0]).filter(function (name) { return NOT_METRICS.indexOf(name) < 0; }) : [];
  var rows = [];
  names.forEach(function (name) {
    var list = numbers(data.runs, name);
    if (list.length < data.runs.length / 2 && name.indexOf('초') < 0) return; // 글이 든 칸
    if (list.length === 0) return;
    rows.push({ cells: [name, list.length, middle(list), rank(list, 0.3), rank(list, 0.1), rank(list, 0)] });
  });
  return { title: '지표 (끝까지 한 판)', header: ['지표', '판', '가운데', '위 30%', '위 10%', '최고'], rows: rows };
}

// --- 설문 문항 (tools/sheet/make_questions.gd가 resources/survey.tres에서 뽑아 적는다. 여기를 직접 고치지 않는다) ---
// 문항 시작
var QUESTIONS = [
  {"id":"시작 1","who":"","q":"평소 퍼즐 게임을 얼마나 하나요?","o":["거의 매일","일주일에 몇 번","가끔","거의 안 해요"]},
  {"id":"시작 2","who":"","q":"이 게임을 해 본 적이 있나요?","o":["처음이에요","예전 버전을 해 봤어요"]},
  {"id":"첫인상 1","who":"","q":"게임하는 동안 눈이 가장 많이 간 곳은 어디인가요?","o":["코인","점수","시간","족보","캐릭터 줄","판"]},
  {"id":"첫인상 1-1","who":"시간을 누른 사람","q":"시간을 보면서 얼마나 쫓기는 느낌이었나요?","o":[]},
  {"id":"첫인상 2","who":"","q":"이 족보에서 이제 어떤 블록을 매치하면 될까요?","o":["노랑","빨강","파랑","초록","잘 모르겠어요"]},
  {"id":"첫인상 2-1","who":"틀리거나 모르는 사람","q":"무슨 뜻인지 모르겠는 곳을 눌러 보세요","o":["흐린 칸","테두리 친 칸","남은 칸","아래 숫자","전부 모르겠어요"]},
  {"id":"첫인상 3","who":"","q":"시간이 다 됐을 때 바로 한 판 더 하고 싶었나요?","o":[]},
  {"id":"첫인상 3-1","who":"1점이나 2점","q":"판이 끝나고 어떤 마음이었나요?","o":["정신없어서 지쳤어요","갑자기 끝나서 김이 샜어요","뭘 해야 할지 모르겠어요","이만하면 충분했어요","기타"]},
  {"id":"첫인상 4","who":"바로 되돌아간 이동이 많은 사람에게만","q":"움직였다가 바로 되돌아간 적이 {되돌린 수}번 있었어요. 무슨 일이 있었나요?","o":["민 쪽과 다르게 움직였어요","가다 보니 더 좋은 길이 보였어요","손가락에 가려 잘 안 보였어요","기타"]},
  {"id":"첫인상 4-1","who":"다르게 움직인 사람","q":"어느 쪽으로 밀 때 가장 그랬나요?","o":["위","아래","왼쪽","오른쪽","골고루 그랬어요"]},
  {"id":"첫인상 4-2","who":"손가락에 가린 사람","q":"판의 어디에서 잘 안 보였나요?","o":["위쪽","가운데","아래쪽"]},
  {"id":"첫인상 5가","who":"튜토리얼을 끝까지 한 사람","q":"튜토리얼을 {튜토리얼 시간} 했어요. 따라 하기 쉬웠나요?","o":[]},
  {"id":"첫인상 5가-1","who":"튜토리얼을 끝까지 한 사람, 1점부터 3점","q":"어디에서 막혔나요?","o":["블록 옮기기","매치하기","씨앗 기다리기","시간 늘리기","족보 완성하기","코인 얻기","기억나지 않아요","기타"]},
  {"id":"첫인상 5가-2","who":"튜토리얼을 끝까지 한 사람, 4점이나 5점","q":"빨리 넘어가고 싶었던 부분이 있나요?","o":["블록 옮기기","매치하기","씨앗 기다리기","시간 늘리기","족보 완성하기","코인 얻기","없었어요","기타"]},
  {"id":"첫인상 5나","who":"튜토리얼을 건너뛴 사람","q":"튜토리얼을 건너뛰고 시작했어요. 막상 해 보니 할 만했나요?","o":[]},
  {"id":"첫인상 5나-1","who":"튜토리얼을 건너뛴 사람, 1점부터 3점","q":"무엇이 가장 막막했나요?","o":["블록 옮기기","매치하기","씨앗 기다리기","시간 늘리기","족보 완성하기","코인 얻기","전부 막막했어요","기타"]},
  {"id":"첫인상 6","who":"","q":"앱을 고르다가 이 그림을 봤다면 눌러 봤을까요?","o":[]},
  {"id":"첫인상 6-1","who":"1점이나 2점","q":"이 그림을 보고 어떤 생각이 드나요?","o":["무슨 게임인지 모르겠어요","어린이 게임 같아요","어디서 본 것 같아요","눈에 잘 안 띄어요","기타"]},
  {"id":"중간 1","who":"","q":"오늘 게임을 켤 때 무슨 생각이었나요?","o":["기록을 깨 볼까","코인 모아서 뽑자","새 캐릭터 써 봐야지","퍼즐 이어서 풀자","시간이 남아서 그냥 켰어요","테스트 부탁이 생각났어요","기타"]},
  {"id":"중간 1-1","who":"새 캐릭터를 고른 사람","q":"누구를 써 보고 싶었나요?","o":[]},
  {"id":"중간 1-2","who":"부탁이 생각난 사람","q":"부탁이 없었어도 오늘 켰을까요?","o":[]},
  {"id":"중간 2","who":"","q":"가장 높은 점수가 나온 판이에요. 무엇이 잘 풀렸나요?","o":["능력이 잘 나왔어요","쉬운 족보가 나왔어요","갈 길이 미리 보였어요","손이 빨랐어요","왜 잘됐는지 모르겠어요","기타"]},
  {"id":"중간 2-1","who":"능력을 고른 사람","q":"능력이 나왔을 때 어떻게 했나요?","o":["능력에 맞춰 다르게 움직였어요","하던 대로 했어요","언제 나왔는지 몰랐어요"]},
  {"id":"중간 2-2","who":"족보를 고른 사람","q":"어떤 족보가 나오면 반가운가요?","o":["짧은 족보","같은 색이 이어진 족보","점수가 큰 족보"]},
  {"id":"중간 2-3","who":"길이 보인 사람","q":"몇 수 앞까지 보고 움직였나요?","o":["한두 수 앞","서너 수 앞","다섯 수보다 더 앞"]},
  {"id":"중간 2-4","who":"손이 빨랐던 사람","q":"움직이면서 생각할 틈이 있었나요?","o":[]},
  {"id":"중간 3","who":"","q":"요즘 이 캐릭터를 자주 데려갔네요. 왜 계속 데려갔나요?","o":["능력 쓰는 맛이 있어서","점수가 잘 나와서","보고 있으면 귀여워서","바꿀 생각을 안 해서","기타"]},
  {"id":"중간 3-1","who":"능력을 고른 사람","q":"언제가 가장 신났나요?","o":["능력이 나오는 순간","능력을 부르려고 색을 맞출 때","능력으로 점수가 오를 때","기타"]},
  {"id":"중간 3-2","who":"바꿀 생각을 안 한 사람","q":"가진 캐릭터 중에 써 보고 싶은 캐릭터가 있나요?","o":["딱히 없어요"]},
  {"id":"중간 4","who":"한 판만 쓴 캐릭터가 있는 사람에게만","q":"한 판만 하고 쉬고 있는 캐릭터예요. 그 판은 재미있었나요?","o":[]},
  {"id":"중간 4-1","who":"1점부터 3점","q":"무엇이 아쉬웠나요?","o":["능력이 언제 나오는지 모르겠어요","능력이 나와도 달라진 걸 모르겠어요","생각보다 점수가 안 나왔어요","움직이기 불편했어요","기타"]},
  {"id":"중간 4-2","who":"4점이나 5점","q":"그런데 왜 쉬고 있나요?","o":["점수가 더 잘 나오는 캐릭터가 있어서","나중에 쓰려고 아껴 뒀어요","바꾸는 걸 잊었어요","기타"]},
  {"id":"중간 5","who":"","q":"다음 상자가 얼마나 기다려지나요?","o":[]},
  {"id":"중간 5-1","who":"1점이나 2점","q":"상자를 떠올리면 어떤 생각이 드나요?","o":["아직 한참 남았어요","나와도 잘 안 쓰게 돼요","지금 캐릭터로 충분해요","또 같은 게 나올 것 같아요","기타"]},
  {"id":"중간 6","who":"","q":"다음 상자에서 누가 나오면 좋겠나요?","o":["누가 나와도 좋아요"]},
  {"id":"중간 6-1","who":"캐릭터를 고른 사람","q":"어디에 끌렸나요?","o":["생김새가 마음에 들어서","능력이 궁금해서","등급이 높아서","좋아하는 음식이라서","기타"]},
  {"id":"중간 7가","who":"퍼즐을 해 본 사람","q":"이 퍼즐을 {퍼즐 수}번 해 봤어요. 하는 동안 재미있었나요?","o":[]},
  {"id":"중간 7가-1","who":"퍼즐을 해 본 사람, 1점이나 2점","q":"어떤 점이 답답했나요?","o":["막히면 방법이 안 떠올랐어요","같은 걸 계속 다시 해야 했어요","왜 푸는지 모르겠어요","기타"]},
  {"id":"중간 7가-2","who":"퍼즐을 해 본 사람, 4점이나 5점","q":"퍼즐이 더 생긴다면 어떤 게 좋나요?","o":["더 어려운 퍼즐","짧고 가벼운 퍼즐","매일 하나씩 새로운 퍼즐","기타"]},
  {"id":"중간 7나","who":"퍼즐을 안 한 사람","q":"이런 퍼즐도 있어요. 본 적 있나요?","o":["처음 봤어요","봤는데 나중에 하려고 했어요","판이 더 재미있어서 안 했어요"]},
  {"id":"마무리 1","who":"","q":"무엇 때문에 여기까지 했나요?","o":["최고 기록 깨기","캐릭터 모으기","업적 채우기","퍼즐 별 모으기","그냥 손이 가서","부탁을 받아서","기타"]},
  {"id":"마무리 1-1","who":"최고 기록을 고른 사람","q":"기록이 오를 때 무엇이 늘었다고 느꼈나요?","o":["손 빠르기","길을 보는 눈","족보를 고르는 법","내 실력보다 캐릭터 덕분","기타"]},
  {"id":"마무리 1-2","who":"캐릭터를 고른 사람","q":"모을 때 무엇이 가장 좋았나요?","o":["새 능력을 써 보는 것","귀여운 캐릭터가 늘어나는 것","높은 등급이 나오는 것","빈 곳을 채우는 것","기타"]},
  {"id":"마무리 1-3","who":"부탁을 고른 사람","q":"부탁이 없었다면 며칠쯤 했을까요?","o":["안 했을 거예요","하루쯤","이삼일쯤","지금만큼"]},
  {"id":"마무리 2가","who":"판 수가 줄어든 사람","q":"{뜸해진 날}부터 조금 뜸했네요. 그때 어땠나요?","o":["그냥 바빴어요","할 만큼 했다고 느꼈어요","점수가 더 안 올랐어요","다른 게임을 했어요","기타"]},
  {"id":"마무리 2가-1","who":"판 수가 줄어든 사람, 할 만큼 한 사람","q":"무엇이 있었다면 계속했을까요?","o":["새 캐릭터","친구와 점수 겨루기","매일 다른 목표","새로운 판","그래도 그만했을 거예요","기타"]},
  {"id":"마무리 2가-2","who":"판 수가 줄어든 사람, 점수가 막힌 사람","q":"어디에서 막힌 느낌이었나요?","o":["시간이 모자라요","긴 족보가 어려워요","능력을 잘 못 써요","기타"]},
  {"id":"마무리 2가-3","who":"판 수가 줄어든 사람, 다른 게임을 한 사람","q":"어떤 게임이었나요?","o":["다른 퍼즐","캐릭터를 모으는 게임","액션이나 대전","기타"]},
  {"id":"마무리 2나","who":"꾸준히 한 사람","q":"꾸준히 와 주셨네요. 주로 언제 했나요?","o":["이동하거나 기다릴 때","자기 전에","쉬는 시간에 한두 판","마음먹고 길게"]},
  {"id":"마무리 3","who":"","q":"하나씩 점수를 매겨 보세요","o":["판","캐릭터 생김새","캐릭터 능력","상자 열기","퍼즐"]},
  {"id":"마무리 3-1","who":"2점 아래를 준 것이 있는 사람","q":"가장 낮은 점수를 준 것은 어떤 느낌이었나요?","o":["금방 질렸어요","어려웠어요","왜 하는지 모르겠어요","내 취향이 아니에요","기타"]},
  {"id":"마무리 4","who":"","q":"이럴 때 딴생각이 들었나요?","o":["블록이 자라길 기다릴 때","판이 길어질 때","코인을 모을 때","비슷한 족보가 또 나올 때","그런 적 없어요","기타"]},
  {"id":"마무리 4-1","who":"판이 길 때를 고른 사람","q":"판을 시작하고 얼마쯤 지나서였나요?","o":["1분쯤","2분쯤","3분쯤","5분이 넘어서"]},
  {"id":"마무리 5가","who":"다이아를 쓴 사람","q":"다이아 100개가 또 생기면 어디에 쓸 건가요?","o":["캐릭터 데려오기","코인으로 바꾸기","판 이어서 하기","일단 모아 둘래요"]},
  {"id":"마무리 5가-1","who":"다이아를 쓴 사람, 캐릭터를 고른 사람","q":"누구를 데려오고 싶나요?","o":[]},
  {"id":"마무리 5나","who":"하나도 안 쓴 사람","q":"다이아가 그대로 있네요. 어떤 생각이었나요?","o":["갖고 싶은 캐릭터 값을 모으는 중이에요","어디에 쓰는지 몰랐어요","쓸 만한 것이 없었어요","기타"]},
  {"id":"마무리 5나-1","who":"하나도 안 쓴 사람, 모으는 사람","q":"누구를 기다리고 있나요?","o":[]},
  {"id":"마무리 6","who":"","q":"딱 한 명만 계속 데려갈 수 있다면 누구인가요?","o":[]},
  {"id":"마무리 6-1","who":"모두에게","q":"왜 이 캐릭터인가요?","o":["능력이 재미있어서","점수가 잘 나와서","생김새가 좋아서","함께한 판이 많아서","기타"]},
  {"id":"마무리 7","who":"","q":"내일부터 이 게임이 열리지 않는다면 어떨 것 같나요?","o":["많이 아쉬워요","조금 아쉬워요","별로 안 아쉬워요"]},
  {"id":"마무리 7-1","who":"많이 아쉬운 사람","q":"무엇이 가장 생각날까요?","o":["판을 하는 것","내 캐릭터들","상자를 여는 것","퍼즐","기타"]},
  {"id":"마무리 7-2","who":"안 아쉬운 사람","q":"무엇이 있었다면 달랐을까요?","o":["새 캐릭터","친구와 점수 겨루기","매일 다른 목표","새로운 판","잘 모르겠어요","기타"]},
  {"id":"마무리 8","who":"","q":"내가 이 게임을 만든다면 무엇부터 바꿀까요?","o":[]},
];
// 문항 끝
