// Dữ liệu demo cho ảnh Store Listing. Tên người là tên BỊA — ảnh store công khai
// vĩnh viễn, đừng thay bằng tên thật của người quen.
//
//   node docs/play-store-assets/demo-data.gen.js [YYYY-MM-DD] > demo.json
//
// Mọi ngày tính TƯƠNG ĐỐI theo mốc "hôm nay" (tham số, mặc định 2026-09-21) — bản
// cũ ghi ngày tuyệt đối nên "quá hạn 9 ngày" thành số khác mỗi lần chụp lại.
// Chạy với ngày của chính máy ảo lúc chụp để mọi trạng thái đúng: quá hạn, sắp tới
// hạn, tất toán, trả một phần, và (từ v1.4.0) khoản có lãi.
//
// `format` 2 vì có khoá `interest`. Lãi suất cố ý ≤ 20%/năm để ảnh không có
// cảnh báo vượt trần (BR-58) — cảnh báo đó đúng, nhưng không nên là thứ đầu tiên
// người xem store thấy.

const arg = process.argv[2] || '2026-09-21';
const TODAY = new Date(arg + 'T00:00:00Z');

const iso = (d) => d.toISOString().slice(0, 10);
const days = (n) => {
  const d = new Date(TODAY);
  d.setUTCDate(d.getUTCDate() + n);
  return iso(d);
};
const months = (n) => {
  const d = new Date(TODAY);
  d.setUTCMonth(d.getUTCMonth() + n);
  return iso(d);
};
const ms = (dateStr) => new Date(dateStr + 'T09:00:00Z').getTime();

const contacts = [
  { id: 1, name: 'Nguyễn Minh Anh',  phone: '0901234567', note: null,              colorIndex: 0, createdAt: ms(days(-100)) },
  { id: 2, name: 'Trần Quốc Bảo',    phone: '0912345678', note: 'Bạn cùng lớp',    colorIndex: 1, createdAt: ms(days(-95)) },
  { id: 3, name: 'Lê Thị Cẩm',       phone: null,         note: null,              colorIndex: 2, createdAt: ms(days(-80)) },
  { id: 4, name: 'Phạm Hoàng Duy',   phone: '0987654321', note: null,              colorIndex: 3, createdAt: ms(days(-90)) },
  { id: 5, name: 'Võ Thanh Hà',      phone: '0938111222', note: 'Hàng xóm',        colorIndex: 4, createdAt: ms(days(-70)) },
  { id: 6, name: 'Đặng Gia Khánh',   phone: '0977333444', note: null,              colorIndex: 5, createdAt: ms(days(-60)) },
  { id: 7, name: 'Bùi Ngọc Lan',     phone: '0966555777', note: null,              colorIndex: 6, createdAt: ms(days(-50)) },
];

// 1,5%/tháng = 18%/năm, dưới trần 20%/năm.
const terms12 = { ratePpm: 15000, rateUnit: 'month', method: 'declining', termMonths: 12 };
const terms6 = { ratePpm: 10000, rateUnit: 'month', method: 'declining', termMonths: 6 };

const debts = [
  // sắp tới hạn (trong 7 ngày), chưa trả
  { id: 1, contactId: 1, direction: 'lend',   principal: 5000000,  date: days(-20), dueDate: days(3),   note: 'Ứng trước tiền hàng', createdAt: ms(days(-20)) },
  // quá hạn + trả một phần
  { id: 2, contactId: 2, direction: 'lend',   principal: 12000000, date: days(-75), dueDate: days(-9),  note: 'Sửa xe',             createdAt: ms(days(-75)) },
  // đã tất toán (trả muộn vẫn thoát cảnh báo hạn — BR-20)
  { id: 3, contactId: 3, direction: 'lend',   principal: 2000000,  date: days(-60), dueDate: days(-31), note: null,                 createdAt: ms(days(-60)) },
  // chưa trả, không hạn
  { id: 4, contactId: 4, direction: 'lend',   principal: 800000,   date: days(-5),  dueDate: null,      note: 'Tiền chợ',           createdAt: ms(days(-5)) },
  // mình đi vay, trả một phần, sắp tới hạn
  { id: 5, contactId: 5, direction: 'borrow', principal: 3000000,  date: days(-25), dueDate: days(6),   note: null,                 createdAt: ms(days(-25)) },
  // mình đi vay, chưa trả, hạn xa
  { id: 6, contactId: 6, direction: 'borrow', principal: 6000000,  date: days(-120), dueDate: days(70), note: 'Góp vốn quán',       createdAt: ms(days(-120)) },
  // chưa trả, hạn xa hơn một chút
  { id: 7, contactId: 7, direction: 'lend',   principal: 1500000,  date: days(-12), dueDate: days(12),  note: null,                 createdAt: ms(days(-12)) },
  // khoản thứ hai của cùng một đối tác
  { id: 8, contactId: 1, direction: 'lend',   principal: 600000,   date: days(-2),  dueDate: null,      note: null,                 createdAt: ms(days(-2)) },
  // quá hạn, chưa trả đồng nào
  { id: 9, contactId: 2, direction: 'lend',   principal: 3500000,  date: days(-55), dueDate: days(-24), note: null,                 createdAt: ms(days(-55)) },

  // v1.4.0 — có lãi. Cho vay 20 triệu 1,5%/tháng 12 tháng, 3 tháng trước, đã trả một
  // phần: lãi 2 tháng đầu (600.000) trả trước, phần còn lại xuống gốc.
  { id: 10, contactId: 4, direction: 'lend',  principal: 20000000, date: months(-3), dueDate: months(9), note: 'Cho vay vốn buôn', createdAt: ms(months(-3)), interest: terms12 },
  // mình đi vay có lãi, chưa trả: 1%/tháng 6 tháng
  { id: 11, contactId: 6, direction: 'borrow', principal: 10000000, date: months(-1), dueDate: months(5), note: null,               createdAt: ms(months(-1)), interest: terms6 },
];

const payments = [
  { id: 1, debtId: 2, amount: 4000000, date: days(-63), note: null,        createdAt: ms(days(-63)) },
  { id: 2, debtId: 2, amount: 1500000, date: days(-42), note: 'Trả thêm',  createdAt: ms(days(-42)) },
  { id: 3, debtId: 3, amount: 2000000, date: days(-27), note: null,        createdAt: ms(days(-27)) },
  { id: 4, debtId: 5, amount: 1000000, date: days(-9),  note: null,        createdAt: ms(days(-9)) },
  // khoản có lãi: trả 5.000.000 sau đúng 2 tháng
  { id: 5, debtId: 10, amount: 5000000, date: months(-1), note: 'Trả đợt 1', createdAt: ms(months(-1)) },
];

const out = {
  app: 'so_ghi_no',
  format: 2,
  exportedAt: ms(days(0)),
  contacts, debts, payments,
  settings: {
    themeMode: 'light',
    currencyCode: 'VND',
    payee: { bankBin: '970436', accountNumber: '0011001234567', holderName: 'NGUYEN VAN AN' },
  },
};
console.log(JSON.stringify(out, null, 2));
