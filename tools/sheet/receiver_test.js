// 받는 스크립트를 가짜 구글 시트 위에서 돌려 보는 검사. 실행: node tools/sheet/receiver_test.js
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert');

class Sheet {
  constructor(name) { this.name = name; this.cells = []; this.rows = 1000; this.columns = 26; }
  setFrozenRows() {}
  getLastRow() { return this.cells.length; }
  getLastColumn() { return this.cells.reduce((w, r) => Math.max(w, r.length), 0); }
  getMaxRows() { return this.rows; }
  getMaxColumns() { return this.columns; }
  insertRowsAfter(_at, n) { this.rows += n; }
  insertColumnsAfter(_at, n) { this.columns += n; }
  getRange(row, column, height, width) {
    assert(row + height - 1 <= this.rows && column + width - 1 <= this.columns, 'outside the grid');
    const sheet = this;
    return {
      getValues: () => Array.from({ length: height }, (_, y) => Array.from({ length: width }, (_, x) => (sheet.cells[row - 1 + y] || [])[column - 1 + x] ?? '')),
      setNumberFormat() { return this; },
      setFontWeight() { return this; },
      setValues(values) {
        assert.strictEqual(values.length, height);
        values.forEach((line, y) => {
          assert.strictEqual(line.length, width);
          const target = (sheet.cells[row - 1 + y] = sheet.cells[row - 1 + y] || []);
          while (target.length < column - 1) target.push('');
          line.forEach((v, x) => { target[column - 1 + x] = typeof v === 'string' && v.startsWith("'") ? v.slice(1) : v; });
        });
        return this;
      },
    };
  }
}

const sheets = [];
const properties = {};
let locked = false;
const context = vm.createContext({
  SpreadsheetApp: {
    getActiveSpreadsheet: () => ({
      getSheetByName: (name) => sheets.find((s) => s.name === name) || null,
      insertSheet: (name) => { const s = new Sheet(name); sheets.push(s); return s; },
      getNumSheets: () => sheets.length,
    }),
    flush() {},
  },
  PropertiesService: { getScriptProperties: () => ({ getProperty: (k) => properties[k] ?? null, setProperty: (k, v) => { properties[k] = v; } }) },
  LockService: { getScriptLock: () => ({ tryLock: () => !locked, releaseLock() {} }) },
  ContentService: { MimeType: { JSON: 'json' }, createTextOutput: (text) => ({ setMimeType: () => JSON.parse(text) }) },
});
vm.runInContext(fs.readFileSync(path.join(__dirname, 'receiver.gs'), 'utf8'), context);

const post = (rows) => JSON.parse(JSON.stringify(context.doPost({ postData: { contents: JSON.stringify({ rows }) } })));
const row = (n, more, tester = 'T-ABCDE') => ({ 테스터: tester, 줄: n, ...more });
const tab = (name) => sheets.find((s) => s.name === name);

// 처음 보는 탭과 칸을 만들고, 글은 글 그대로 둔다
assert.deepStrictEqual(post([
  { tab: '판', row: row(1, { 시각: '2027-01-01 10:00:00', 점수: 1200, '1~4수 매치': 3 }) },
  { tab: '사건', row: row(2, { 대상: '=1+1' }) },
]), { ok: true });
assert.deepStrictEqual(tab('판').cells, [['테스터', '줄', '시각', '점수', '1~4수 매치'], ['T-ABCDE', 1, '2027-01-01 10:00:00', 1200, 3]]);
assert.strictEqual(tab('사건').cells[1][2], '=1+1');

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
assert.deepStrictEqual(post(Array.from({ length: 400 }, (_, i) => ({ tab: '장부', row: row(100 + i, wide) }))), { ok: true });
assert.deepStrictEqual(post(Array.from({ length: 400 }, (_, i) => ({ tab: '장부', row: row(500 + i, wide) }))), { ok: true });
assert.deepStrictEqual(post(Array.from({ length: 400 }, (_, i) => ({ tab: '장부', row: row(900 + i, wide) }))), { ok: true });
assert.strictEqual(tab('장부').cells.length, 1201);

// 쓸 수 없는 것
assert.deepStrictEqual(post([{ tab: '모르는 탭', row: row(9999, {}) }]), { ok: false, bad: true });
assert.deepStrictEqual(post([{ tab: '판', row: { 줄: 1 } }]), { ok: false, bad: true });
assert.deepStrictEqual(post([{ tab: '판', row: row(9999, { 글: 'x'.repeat(50000) }) }]), { ok: false, bad: true });
assert.deepStrictEqual(JSON.parse(JSON.stringify(context.doPost({ postData: { contents: '그냥 글' } }))), { ok: false, bad: true });
locked = true;
assert.deepStrictEqual(post([{ tab: '판', row: row(10000, {}) }]), { ok: false });
console.log('receiver ok');
