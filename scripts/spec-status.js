#!/usr/bin/env node
/**
 * Đếm trạng thái task từ `specs/<feature>/tasks.md`.
 *
 * ## Vì sao cần script khi đã có `/spec-status`
 *
 * `/spec-status` là một **prompt**: nó nhờ Claude đọc n file rồi tự đếm. Kết quả
 * phụ thuộc việc đọc đúng. Script thì **đếm**, không **đọc hiểu** — nó không
 * thay `/spec-status` (cái đó còn suy ra phase, task kế tiếp, độ khớp với
 * `lib/features/`), nó chỉ làm chính xác hơn đúng phần mà máy làm tốt hơn người.
 *
 * Đây là lý do file này tồn tại thay vì một bảng tiến độ chép tay trong
 * `specs/README.md`: bảng chép tay lệch ngay lần đầu ai đó tick một checkbox mà
 * quên sửa bảng, và không có gì phát hiện được.
 *
 * ## Chạy
 *
 * ```bash
 * node scripts/spec-status.js
 * node scripts/spec-status.js --json     # cho tooling khác
 * ```
 *
 * Thoát khác 0 khi không tìm thấy folder `specs/` — để CI phát hiện việc chạy
 * sai thư mục, thay vì báo "0 spec" một cách vô hại.
 */

const fs = require("fs");
const path = require("path");

const SPECS = "specs";

/**
 * Một dòng task. Chỉ khớp ở **đầu dòng**: một dòng `- [ ]` thụt lề là task con
 * của phần mô tả, không phải task của spec, và đếm nó sẽ làm tổng lệch.
 *
 * Nhận cả `- [x] T1: ...` và `- [x] **T1**: ...`.
 */
const TASK = /^- \[([ x])\]\s*\*{0,2}([A-Za-z]+[\d.]*)\*{0,2}\s*[:.]?\s*(.*)$/;

/** Cắt gọn mô tả task cho vừa một dòng terminal. */
function short(text, max = 58) {
  const clean = text.replace(/\s*\|.*$/, "").replace(/`/g, "").trim();
  return clean.length <= max ? clean : `${clean.slice(0, max - 1)}…`;
}

function phaseOf(dir, tasks) {
  const has = (f) => fs.existsSync(path.join(dir, f));
  if (!has("requirements.md")) return "?? thiếu requirements.md";
  if (!has("design.md")) return "requirements";
  if (!has("tasks.md")) return "design";
  if (tasks.total === 0) return "tasks (rỗng)";
  if (tasks.done === 0) return "tasks generated";
  return tasks.done === tasks.total ? "done" : "implementing";
}

if (!fs.existsSync(SPECS)) {
  console.error(
    `Không thấy folder "${SPECS}/". Chạy script này từ gốc repo:\n` +
      `  node scripts/spec-status.js`,
  );
  process.exit(1);
}

const features = [];

for (const name of fs.readdirSync(SPECS).sort()) {
  const dir = path.join(SPECS, name);
  if (name.startsWith("_") || !fs.statSync(dir).isDirectory()) continue;

  const tasksFile = path.join(dir, "tasks.md");
  const tasks = { total: 0, done: 0, next: null };

  if (fs.existsSync(tasksFile)) {
    // Phần "Ví dụ đã điền" ở cuối template cũng chứa dòng `- [ ]`. Cắt tại
    // separator `---` cuối cùng để không đếm ví dụ thành task thật — nếu không,
    // một spec vừa tạo đã báo có 6 task chưa làm mà không ai viết task nào.
    const raw = fs.readFileSync(tasksFile, "utf8");
    const cut = raw.lastIndexOf("\n---\n");
    const body = cut > raw.length / 2 ? raw.slice(0, cut) : raw;

    for (const line of body.split(/\r?\n/)) {
      const m = TASK.exec(line);
      if (!m) continue;
      const [, mark, id, rest] = m;
      tasks.total += 1;
      if (mark === "x") tasks.done += 1;
      else if (!tasks.next) tasks.next = `${id}: ${short(rest)}`;
    }
  }

  features.push({ name, phase: phaseOf(dir, tasks), ...tasks });
}

if (process.argv.includes("--json")) {
  console.log(JSON.stringify(features, null, 2));
  process.exit(0);
}

if (features.length === 0) {
  console.log("Chưa có spec nào trong specs/. Bắt đầu bằng /spec-new <feature>.");
  process.exit(0);
}

const w = (key, min) =>
  Math.max(min, ...features.map((f) => String(f[key]).length));
const wName = w("name", 7);
const wPhase = w("phase", 5);

const pad = (s, n) => String(s).padEnd(n);
console.log(
  `${pad("feature", wName)}  ${pad("phase", wPhase)}  tasks  task kế tiếp`,
);
console.log("-".repeat(wName + wPhase + 32));

for (const f of features) {
  const count = f.total === 0 ? "  -  " : `${f.done}/${f.total}`.padStart(5);
  console.log(
    `${pad(f.name, wName)}  ${pad(f.phase, wPhase)}  ${count}  ${f.next ?? ""}`,
  );
}

const totals = features.reduce(
  (acc, f) => ({ done: acc.done + f.done, total: acc.total + f.total }),
  { done: 0, total: 0 },
);
const doneCount = features.filter((f) => f.phase === "done").length;
console.log(
  `\n${features.length} spec · ${doneCount} done · ` +
    `${totals.done}/${totals.total} task`,
);
