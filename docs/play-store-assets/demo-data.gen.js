const ms = (d) => new Date(d + 'T09:00:00Z').getTime();

const contacts = [
  { id: 1, name: 'Nguyễn Minh Anh',  phone: '0901234567', note: null,              colorIndex: 0, createdAt: ms('2026-06-01') },
  { id: 2, name: 'Trần Quốc Bảo',    phone: '0912345678', note: 'Bạn cùng lớp',    colorIndex: 1, createdAt: ms('2026-06-05') },
  { id: 3, name: 'Lê Thị Cẩm',       phone: null,         note: null,              colorIndex: 2, createdAt: ms('2026-06-20') },
  { id: 4, name: 'Phạm Hoàng Duy',   phone: '0987654321', note: null,              colorIndex: 3, createdAt: ms('2026-07-02') },
  { id: 5, name: 'Võ Thanh Hà',      phone: '0938111222', note: 'Hàng xóm',        colorIndex: 4, createdAt: ms('2026-07-11') },
  { id: 6, name: 'Đặng Gia Khánh',   phone: '0977333444', note: null,              colorIndex: 5, createdAt: ms('2026-07-19') },
  { id: 7, name: 'Bùi Ngọc Lan',     phone: '0966555777', note: null,              colorIndex: 6, createdAt: ms('2026-08-02') },
];

const debts = [
  // sắp tới hạn (due trong 7 ngày), chưa trả
  { id: 1, contactId: 1, direction: 'lend',   principal: 5000000,  date: '2026-08-10', dueDate: '2026-09-01', note: 'Ứng trước tiền hàng', createdAt: ms('2026-08-10') },
  // quá hạn + trả một phần
  { id: 2, contactId: 2, direction: 'lend',   principal: 12000000, date: '2026-06-15', dueDate: '2026-08-20', note: 'Sửa xe',             createdAt: ms('2026-06-15') },
  // đã tất toán (trả muộn vẫn thoát cảnh báo hạn — BR-20)
  { id: 3, contactId: 3, direction: 'lend',   principal: 2000000,  date: '2026-07-01', dueDate: '2026-07-30', note: null,                 createdAt: ms('2026-07-01') },
  // chưa trả, không hạn
  { id: 4, contactId: 4, direction: 'lend',   principal: 800000,   date: '2026-08-25', dueDate: null,         note: 'Tiền chợ',           createdAt: ms('2026-08-25') },
  // mình đi vay, trả một phần, sắp tới hạn
  { id: 5, contactId: 5, direction: 'borrow', principal: 3000000,  date: '2026-08-05', dueDate: '2026-09-04', note: null,                 createdAt: ms('2026-08-05') },
  // mình đi vay, chưa trả, hạn xa
  { id: 6, contactId: 6, direction: 'borrow', principal: 6000000,  date: '2026-05-20', dueDate: '2026-11-30', note: 'Góp vốn quán',       createdAt: ms('2026-05-20') },
  // chưa trả, hạn xa
  { id: 7, contactId: 7, direction: 'lend',   principal: 1500000,  date: '2026-08-18', dueDate: '2026-09-10', note: null,                 createdAt: ms('2026-08-18') },
  // khoản thứ hai của cùng một đối tác
  { id: 8, contactId: 1, direction: 'lend',   principal: 600000,   date: '2026-08-28', dueDate: null,         note: null,                 createdAt: ms('2026-08-28') },
  // quá hạn, chưa trả đồng nào
  { id: 9, contactId: 2, direction: 'lend',   principal: 3500000,  date: '2026-07-05', dueDate: '2026-08-05', note: null,                 createdAt: ms('2026-07-05') },
];

const payments = [
  { id: 1, debtId: 2, amount: 4000000, date: '2026-07-20', note: null,        createdAt: ms('2026-07-20') },
  { id: 2, debtId: 2, amount: 1500000, date: '2026-08-10', note: 'Trả thêm',  createdAt: ms('2026-08-10') },
  { id: 3, debtId: 3, amount: 2000000, date: '2026-08-02', note: null,        createdAt: ms('2026-08-02') },
  { id: 4, debtId: 5, amount: 1000000, date: '2026-08-20', note: null,        createdAt: ms('2026-08-20') },
];

const out = {
  app: 'so_ghi_no',
  format: 1,
  exportedAt: ms('2026-08-29'),
  contacts, debts, payments,
  settings: {
    themeMode: 'light',
    currencyCode: 'VND',
    payee: { bankBin: '970436', accountNumber: '0011001234567', holderName: 'NGUYEN VAN AN' },
  },
};
console.log(JSON.stringify(out, null, 2));
