// 받는 스크립트를 가짜 구글 시트 위에서 돌려 보는 검사. 실행: node tools/sheet/receiver_test.js [기록.jsonl]
// 기록.jsonl(한 줄 = {"tab", "row"})을 주면 그 기록을 받아 요약 탭까지 만들고 화면에 보여 준다 (가상 테스터의 일주일을 볼 때).
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert');

const plain = (v) => typeof v === 'string' && v.startsWith("'") ? v.slice(1) : v;

class Sheet {
  constructor(name) { this.name = name; this.rows = 1000; this.columns = 26; this.clear(); this.images = []; }
  clear() { this.cells = []; this.backs = []; return this; }
  setFrozenRows() {}
  setRowHeight(row, height) { this.tall = [row, height]; }
  setColumnWidth(column, width) { this.wide = [column, width]; }
  getLastRow() { return this.cells.length; }
  getLastColumn() { return this.cells.reduce((w, r) => Math.max(w, r.length), 0); }
  getMaxRows() { return this.rows; }
  getMaxColumns() { return this.columns; }
  insertRowsAfter(_at, n) { this.rows += n; }
  insertColumnsAfter(_at, n) { this.columns += n; }
  insertImage(blob, column, row) {
    if (broken.overCell) throw new Error('no image');
    this.images.push({ blob, column, row });
    return { getWidth: () => 200, getHeight: () => 400, setWidth() { return this; }, setHeight() { return this; } };
  }
  getRange(row, column, height, width) {
    assert(row + height - 1 <= this.rows && column + width - 1 <= this.columns, 'outside the grid');
    const sheet = this;
    const put = (y, x, v) => {
      const target = (sheet.cells[y] = sheet.cells[y] || []);
      while (target.length < x) target.push('');
      target[x] = plain(v);
    };
    const check = (values) => {
      assert.strictEqual(values.length, height);
      values.forEach((line) => assert.strictEqual(line.length, width));
    };
    return {
      getValues: () => Array.from({ length: height }, (_, y) => Array.from({ length: width }, (_, x) => (sheet.cells[row - 1 + y] || [])[column - 1 + x] ?? '')),
      setNumberFormat() { return this; },
      setFontWeight() { return this; },
      setBackgrounds(colors) { check(colors); sheet.backs = colors; return this; },
      setValue(v) { put(row - 1, column - 1, v); return this; },
      setValues(values) {
        check(values);
        values.forEach((line, y) => line.forEach((v, x) => put(row - 1 + y, column - 1 + x, v)));
        return this;
      },
    };
  }
}

const sheets = [];
const properties = {};
const broken = { inCell: false, overCell: false };
let locked = false;
const menu = [];
const book = {
  getSheetByName: (name) => sheets.find((s) => s.name === name) || null,
  insertSheet: (name) => { const s = new Sheet(name); sheets.push(s); return s; },
  getNumSheets: () => sheets.length,
  getSpreadsheetTimeZone: () => 'Asia/Seoul',
  toast: () => {},
};
const context = vm.createContext({
  SpreadsheetApp: {
    getActiveSpreadsheet: () => book,
    flush() {},
    newCellImage: () => ({ setSourceUrl(url) { this.url = url; return this; }, build() { if (broken.inCell) throw new Error('no cell image'); return { picture: this.url }; } }),
    getUi: () => ({ createMenu: () => ({ addItem(title, name) { menu.push(name); return this; }, addToUi() {} }) }),
  },
  PropertiesService: { getScriptProperties: () => ({ getProperty: (k) => properties[k] ?? null, setProperty: (k, v) => { properties[k] = v; } }) },
  LockService: { getScriptLock: () => ({ tryLock: () => !locked, waitLock() {}, releaseLock() {} }) },
  ContentService: { MimeType: { JSON: 'json' }, createTextOutput: (text) => ({ setMimeType: () => JSON.parse(text) }) },
  HtmlService: { createHtmlOutput: (html) => ({ html, setTitle() { return this; }, addMetaTag() { return this; } }) },
  Utilities: { formatDate: (d) => d.toISOString().slice(0, 19).replace('T', ' '), base64Decode: (t) => t, newBlob: (bytes) => ({ bytes }) },
});
vm.runInContext(fs.readFileSync(path.join(__dirname, 'receiver.gs'), 'utf8'), context);

const same = (value) => JSON.parse(JSON.stringify(value));
const post = (rows) => same(context.doPost({ postData: { contents: JSON.stringify({ rows }) } }));
const row = (n, more, tester = 'T-ABCDE') => ({ 테스터: tester, 줄: n, ...more });
const tab = (name) => sheets.find((s) => s.name === name);
const column = (name, title) => tab(name).cells[0].indexOf(title);
const cellWith = (name, text) => tab(name).cells.find((line) => line[0] === text);

if (process.argv[2]) {
  showReports(process.argv[2]);
} else {
  checkReceiving();
  checkPictures();
  checkNotes();
  checkLeft();
  checkReports();
  console.log('receiver ok');
}

function checkReceiving() {
  // 처음 보는 탭과 칸을 만들고, 글은 글 그대로 둔다
  assert.deepStrictEqual(post([
    { tab: '판', row: row(1, { 시각: '2027-01-01 10:00:00', 점수: 1200, '1~4수 매치': 3 }) },
    { tab: '사건', row: row(2, { 대상: '=1+1' }) },
  ]), { ok: true });
  assert.deepStrictEqual(tab('판').cells, [['테스터', '줄', '시각', '점수', '1~4수 매치'], ['T-ABCDE', 1, '2027-01-01 10:00:00', 1200, 3]]);
  assert.strictEqual(tab('사건').cells[1][2], '=1+1');
  assert(tab('설정') && tab('질문'), 'the team tabs come with the first row');

  // 새 칸은 오른쪽 끝에, 같은 줄이 다시 오면 한 번만
  assert.deepStrictEqual(post([
    { tab: '판', row: row(1, { 점수: 1200 }) },
    { tab: '판', row: row(3, { 점수: 50, '새 값': 7 }) },
  ]), { ok: true });
  assert.strictEqual(tab('판').cells.length, 3);
  assert.deepStrictEqual(tab('판').cells[2], ['T-ABCDE', 3, '', 50, '', 7]);

  // 다른 테스터의 줄 번호는 따로 센다
  post([{ tab: '판', row: row(1, { 점수: 9 }, 'T-ZZZZ9') }]);
  assert.strictEqual(tab('판').cells.length, 4);

  // 칸과 줄이 시트보다 많아도 늘려서 적는다
  const wide = {};
  for (let i = 0; i < 130; i++) wide['값 ' + i] = i;
  for (const from of [100, 500, 900]) {
    assert.deepStrictEqual(post(Array.from({ length: 400 }, (_, i) => ({ tab: '장부', row: row(from + i, wide) }))), { ok: true });
  }
  assert.strictEqual(tab('장부').cells.length, 1201);

  // 쓸 수 없는 것
  const bad = { ok: false, bad: true };
  assert.deepStrictEqual(post([{ tab: '모르는 탭', row: row(9999, {}) }]), bad);
  assert.deepStrictEqual(post([{ tab: '설정', row: row(9999, {}) }]), bad);
  assert.deepStrictEqual(post([{ tab: '판', row: { 줄: 1 } }]), bad);
  assert.deepStrictEqual(post([{ tab: '판', row: row(9999, { 글: 'x'.repeat(50000) }) }]), bad);
  assert.deepStrictEqual(same(context.doPost({ postData: { contents: '그냥 글' } })), bad);
  locked = true;
  assert.deepStrictEqual(post([{ tab: '판', row: row(10000, {}) }]), { ok: false });
  locked = false;
  assert.deepStrictEqual(same(context.doGet()), { ok: true, name: 'Appetiles 기록' });
  context.onOpen();
  menu.forEach((name) => assert.strictEqual(typeof context[name], 'function'));
}

// 의견의 화면 그림: 칸 안에 → 안 되면 칸 위에 → 그것도 안 되면 글로. 그림이 안 들어가도 줄은 남는다
function checkPictures() {
  const picture = 'A'.repeat(90000);
  const send = (n) => assert.deepStrictEqual(post([{ tab: '의견', row: row(n, { 종류: '버그', 글: '안 눌려요', 그림: picture }, 'T-PICAA') }]), { ok: true });
  send(1);
  const at = column('의견', '그림');
  assert.strictEqual(tab('의견').cells[1][at].picture, 'data:image/jpeg;base64,' + picture);
  broken.inCell = true;
  send(2);
  assert.strictEqual(tab('의견').cells[2][at], '');
  assert.deepStrictEqual([tab('의견').images.length, tab('의견').images[0].row, tab('의견').images[0].column], [1, 3, at + 1]);
  broken.overCell = true;
  send(3);
  assert(tab('의견').cells[3][at].startsWith('그림을 넣지 못함'));
  broken.inCell = broken.overCell = false;
}

// 팀이 고친 설정과 문항만 게임에 알려 준다
function checkNotes() {
  const ask = () => same(context.doGet({ parameter: { p: 'game' } }));
  assert.deepStrictEqual(ask(), { ok: true, settings: { '마지막 날': '', 설문: '켬', '요약에 넣을 묶음': '테스터' }, questions: {} });
  cellWith('설정', '마지막 날')[1] = '2027-01-15';
  const line = cellWith('질문', '첫인상 3');
  const first = column('질문', '보기 1');
  line[column('질문', '질문')] = '한 판 더 하고 싶었나요?';
  cellWith('질문', '시작 1')[first] = '날마다';
  cellWith('질문', '중간 5')[column('질문', '끄기')] = 'o';
  context.prepare(); // 다시 만들어도 팀이 고친 글은 그대로
  const notes = ask();
  assert.strictEqual(notes.settings['마지막 날'], '2027-01-15');
  assert.deepStrictEqual(notes.questions['첫인상 3'], { q: '한 판 더 하고 싶었나요?' });
  assert.deepStrictEqual(notes.questions['시작 1'], { o: ['날마다', '일주일에 몇 번', '가끔', '거의 안 해요'] });
  assert.deepStrictEqual(notes.questions['중간 5'], { off: true });
  assert.strictEqual(Object.keys(notes.questions).length, 3);
}

function checkLeft() {
  const page = context.doGet({ parameter: { p: 'left' } }).html;
  new vm.Script(page.match(/<script>([\s\S]*)<\/script>/)[1]);
  context.saveLeft([['바빠서 잊고 있었어요', ''], ['이상한 값', '새 음식이 나오면']]);
  const lines = tab('설문').cells.slice(-2);
  assert.deepStrictEqual(lines.map((l) => [l[column('설문', '테스터')], l[column('설문', '답')], l[column('설문', '쓴 글')]]), [['떠난 사람', '바빠서 잊고 있었어요', ''], ['떠난 사람', '', '새 음식이 나오면']]);
}

// 요약: 손으로 셀 수 있는 작은 기록으로 값이 맞는지
function checkReports() {
  let n = 0;
  const who = 'T-SUMAA';
  const common = (day, more) => row(++n, { 묶음: '테스터', 기기: 'Pixel', 시각: day + ' 10:00:00', 접속: 1, 레벨: 3, ...more }, who);
  const run = (day, number, more) => ({ tab: '판', row: common(day, { '판 번호': number, 종류: '실전', 끝: '결과', 캐릭터: '밥솥', 점수: 1000, '판 길이 초': 100, 이동: 200, '바로 되돌린 이동': 60,
    매치: 10, '족보를 못 채운 매치': 2, '1~4수 매치': 5, '5~7수 매치': 3, '8수 넘는 매치': 2, '마지막 매치 뒤 초': 3, '첫 족보 초': 40, '보드 단계': 3, '4칸 족보': 1, ...more }) });
  assert.deepStrictEqual(post([
    run('2027-01-01', 1, {}), run('2027-01-01', 2, { 점수: 3000, 캐릭터: '토스터' }), run('2027-01-02', 3, { 점수: 2000, 끝: '다시 시작' }),
    { tab: '사건', row: common('2027-01-01', { 사건: '튜토리얼 끝', 대상: '규칙', '걸린 초': 180 }) },
    { tab: '사건', row: common('2027-01-02', { 사건: '퍼즐', 대상: '01 첫 퍼즐', '걸린 초': 30, 수: 4, 자세히: '끝=풀었음, 별=3, 최소=3' }) },
    { tab: '장부', row: common('2027-01-02', { '판 번호': 3, 재화: '다이아', 얼마: -20, 이유: '부활', '남은 양': 80 }) },
    { tab: '설문', row: common('2027-01-02', { 설문: '첫인상', 문항: '첫인상 3', 질문: '?', 답: '4', 점수: 4 }) },
    { tab: '레벨', row: common('2027-01-02', { '오른 레벨': 5, '판 수': 3, '판 시간 초': 360, '캐릭터 수': 2, '가장 높은 등급': '희귀' }) },
    { tab: '판', row: row(1, { 묶음: '개발', 종류: '실전', 끝: '결과', 점수: 999999 }, 'T-DEVAA') },
  ]), { ok: true });
  context.buildReports();
  const value = (name, text) => cellWith(name, text)[1];
  assert.strictEqual(value('요약', '테스터'), 1);
  assert.strictEqual(value('요약', '끝까지 한 판'), 2);
  assert.strictEqual(value('요약', '바로 되돌린 이동'), '30%');
  assert.strictEqual(cellWith('요약', '바로 되돌린 이동')[2], '봐 주세요');
  assert.strictEqual(value('요약', '족보를 못 채운 매치'), '20%');
  assert.strictEqual(cellWith('요약', '족보를 못 채운 매치')[2], '');
  assert.strictEqual(value('요약', '다이아를 처음 쓴 곳'), '부활 1');
  assert.strictEqual(value('요약', '첫날 뒤로 다시 온 사람'), '1 / 1');
  assert.strictEqual(value('요약', '첫 판의 첫 족보까지 초 (가운데)'), 40);
  const person = cellWith('사람', who);
  const at = (title) => tab('사람').cells.find((l) => l[0] === '테스터').indexOf(title);
  assert.deepStrictEqual(['첫날', '온 날 수', '판', '최고 점수', '튜토리얼', '첫인상 답'].map((t) => person[at(t)]), ['2027-01-01', 2, 3, 3000, '끝냄 180초', 1]);
  assert.deepStrictEqual(cellWith('캐릭터 흐름', who).slice(0, 6), [who, 3, 2, '밥솥 1000', '토스터 3000', '밥솥 2000 (다시 시작)']);
  assert.deepStrictEqual(cellWith('표', '01 첫 퍼즐').slice(0, 8), ['01 첫 퍼즐', 1, 1, 1, 1, 30, 1, 0]);
  assert.deepStrictEqual(cellWith('설문 결과', '첫인상 3').slice(0, 7), ['첫인상 3', '모두', '?', 1, 0, 4, '4점 1명']);
  assert.deepStrictEqual(cellWith('지표', '점수').slice(0, 6), ['점수', 2, 1000, 3000, 3000, 3000]);
  const before = JSON.stringify(tab('요약').cells);
  context.buildReports(); // 두 번 만들어도 같다
  assert.strictEqual(JSON.stringify(tab('요약').cells), before);
}

function showReports(file) {
  const rows = fs.readFileSync(file, 'utf8').trim().split('\n').map((line) => JSON.parse(line));
  for (let i = 0; i < rows.length; i += 200) assert.deepStrictEqual(post(rows.slice(i, i + 200)), { ok: true }, 'batch ' + i);
  if (!rows.some((r) => r.row['묶음'] === '테스터')) cellWith('설정', '요약에 넣을 묶음')[1] = '';
  context.buildReports();
  for (const name of ['요약', '사람', '캐릭터 흐름', '표', '설문 결과', '지표']) {
    console.log('\n######## ' + name);
    tab(name).cells.forEach((line) => console.log(line.map((v) => String(v)).join(' | ').replace(/( \| )+$/, '').slice(0, 400)));
  }
}
