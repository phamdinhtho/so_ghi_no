# Design — `interest_advanced`

> Requirements: [requirements.md](requirements.md) · Nghiệp vụ:
> [`BF-DEBT-04`](../../docs/business_specs/BF-DEBT-04-lai-suat.md) · Lát trước:
> [`interest_core`](../interest_core/design.md) · Thiết kế dữ liệu:
> [ADR-0005](../../docs/adr/0005-interest-model.md)

Lát này **mở rộng** lát 1, không thay nó. Ba nguyên tắc giữ nguyên: khoản dùng mặc định đi đường
lát 1 **từng số** (`REQ-4`); một nơi tính tiền là `debt_calc.dart` (rule 2); sai thì kêu (invariant ở
model, `StateError` khi thiếu `today`).

## data/models

`InterestTerms` thêm bốn trường, **mặc định = lát 1**:

| Trường | Kiểu | Mặc định | Nghĩa |
|---|---|---|---|
| `compound` | `bool` | `false` | lãi kép — nhập lãi vào gốc mỗi tháng tròn (`BR-65`) |
| `startsFrom` | `InterestStart { date, dueDate }` | `date` | mốc bắt đầu tính (`BR-59`) |
| `overdueRatePpm` | `int?` | `null` | lãi quá hạn riêng (`BR-66`), cùng thang ppm |
| `overdueRateUnit` | `InterestRateUnit?` | `null` | đơn vị của lãi quá hạn |

Bất biến bằng `@Assert` của freezed — **không** để cho mã gọi nhớ:

- `compound` ⇒ `method == declining` (`REQ-1.2`);
- `overdueRatePpm != null` ⇔ `overdueRateUnit != null`, và `overdueRatePpm > 0`;
- `overdueRatePpm != null` ⇒ `startsFrom == date` (`REQ-3.1`).

`InterestStart` có `storageValue` `date` / `due_date` như các enum khác. `toMap`/`fromMap` thêm 4 khoá;
`fromMap` đọc thiếu khoá = mặc định.

## data/db — `_version = 3`

`_onUpgrade`: `if (oldVersion < 3)` chạy `_addAdvancedInterest(db)`. `_onCreate` gọi
`_createInterestTerms` **rồi cùng** `_addAdvancedInterest`, nên cài mới và bản nâng cấp **không thể**
lệch nhau (cùng hai hàm). Bốn `ALTER TABLE … ADD COLUMN` với `DEFAULT` = mặc định lát 1 và `CHECK`
theo từng cột (`compound IN (0,1)`, `starts_from IN ('date','due_date')`, `overdue_rate_ppm IS NULL OR > 0`,
`overdue_rate_unit IS NULL OR IN ('month','year')`). Không dựng lại bảng — dòng lát 1 đang có tự nhận
mặc định. Ràng buộc chéo cột (kép ⇒ giảm dần…) nằm ở model, không ở `CHECK`, vì `ADD COLUMN` không
thêm được `CHECK` chéo cột.

## utils/debt_calc.dart — một vòng lặp sự kiện

`interestBalance` viết lại thành **vòng lặp theo sự kiện**, thay cho "cộng đoạn giữa hai lần trả":

```
trạng thái:  P (gốc còn lại)   C (lãi ĐÃ nhập gốc, chưa trả)   U (lãi chưa nhập)   cursor   nextCap
mốc:         startOrd = ord360(startsFrom == dueDate ? dueDate : date)      // StateError nếu thiếu hạn
advance(đến):
  trong khi cursor < đến:
    segEnd = min(đến, nextCap nếu kép, dueOrd nếu có lãi quá hạn & cursor < dueOrd)
    suất   = (có lãi quá hạn && cursor >= dueOrd) ? lãi quá hạn : lãi trong hạn
    cơ sở  = cố định ? gốc ban đầu : (kép ? P + C : P)
    U     += _segment(cơ sở, suất, segEnd − cursor)      // MỘT phép chia nguyên mỗi đoạn
    nếu kép && segEnd == nextCap:  C += U;  U = 0;  nextCap += 30
    cursor = segEnd
lần trả X (đã advance tới ngày trả):  trừ C, rồi U, rồi P;  P ≤ 0 → dừng (lãi không chạy nữa)
```

- **Cộng được**: mọi ranh giới (tháng tròn `+30` của 30/360, ngày hạn trả, ngày trả, hôm nay) đều là
  điểm cắt của một hiệu `ord360`, nên tổng các đoạn bằng đoạn gộp — cùng chứng minh với lát 1.
- **Không kép, không lãi quá hạn, mốc từ ngày phát sinh** → không có ranh giới nào ngoài ngày trả → **đúng
  từng đoạn của lát 1**, nên các test lát 1 là bằng chứng hồi quy (`REQ-4`).
- Trả **C trước U** (Open Questions #1): `C` là lãi cũ nhất, và trả nó làm cơ sở `P + C` giảm sớm nhất.
- `InterestBalance`: `principal = P`, `interest = C + U` (gốc và lãi vẫn **hai số**, `BR-57`),
  `interestPaid` cộng cả hai phần, `dueRounded` như cũ.
- `startsFrom == dueDate` mà khoản **không có** hạn trả → `StateError` (bất khả với dữ liệu hợp lệ vì
  `REQ-3.1` chặn ở form; nhưng file sao lưu hỏng hay sửa tay phải kêu, không tính bừa).
- `interestBetween` (lát 1) **giữ nguyên** cho test và cho lãi đơn không lần trả. Thêm
  `projectedInterest({principal, terms, date, dueDate, to})`: dựng một `Debt` tạm không lần trả và gọi
  chính `interestBalance` — nên **xem trước và số thật không thể lệch nhau** dù có kép/lãi quá hạn.
- Không thêm hằng mới cho trần: `exceedsCivilRateCap(overdueRatePpm, overdueRateUnit)` dùng lại.

## features/interest_core/

```
interest_draft.dart      + compound · compoundAgreed · startsFrom · overdueRateText · overdueUnit
                           · advancedCount · advancedError(dueDate) · summaryChips()
interest_advanced_screen.dart   MÀN RIÊNG: nhóm "Lãi nâng cao" (sau này thêm Phí, Lịch trả)
interest_section.dart    + nút "Tuỳ chọn nâng cao" + badge + chip tóm tắt; "Cố định" mờ khi kép;
                           xem trước theo tuỳ chọn; cảnh báo lãi quá hạn
```

- **`InterestDraft`** giữ chuỗi người dùng gõ như lát 1 (`overdueRateText` cùng `isTypable`, cùng 4 số
  thập phân). `toTerms()` trả `null` nếu **bất cứ** điều kiện nào sai (kép chưa xác nhận, kép + cố định,
  lãi quá hạn không hợp lệ); `advancedError(dueDate)` cho **câu** nói vì sao (kể cả *từ hạn trả* mà
  `dueDate == null`). `fromTerms` đặt `compoundAgreed = compound` — điều khoản đã lưu nghĩa là đã xác nhận.
- **`InterestAdvancedScreen`** (`Navigator.push<InterestDraft>`): nhận `draft` + `dueDate`, trả `draft` mới
  bằng `pop`. Không giữ trạng thái nghiệp vụ; nút *Xong* trả, nút back **cũng trả** bản đang sửa (đã bật gì
  thì giữ — không có "hủy" âm thầm làm mất tuỳ chọn). Bố cục theo mock ③ của
  [interest-form.html](../../docs/ui-mockups/interest-form.html).
- Trong nhóm: (1) `SwitchListTile` lãi kép — **mờ kèm lý do** khi cách tính là cố định; bật lên thì hiện
  `CheckboxListTile` xác nhận + khối cảnh báo `scheme.error` (không phải màu tiền); (2) ô lãi quá hạn + Tháng|Năm,
  **ẩn** khi mốc *từ hạn trả* (kèm câu giải thích); (3) `SegmentedButton` mốc.
- **`InterestSection`**: nút `OutlinedButton` "Tuỳ chọn nâng cao" **chỉ khi `isOn`**; badge = `advancedCount`;
  dưới nút là `Wrap` chip từng mục đang bật (chạm mở lại màn). Cách tính *Cố định* `enabled: !compound`, kèm
  dòng lý do. Xem trước: kép → lãi cả kỳ từ `projectedInterest`; *từ hạn trả* → "Chưa có lãi trước hạn" + lãi một tháng
  sau hạn; có lãi quá hạn → thêm dòng "Lãi một tháng sau hạn". Lỗi *từ hạn trả mà không có hạn trả* hiện tại thẻ.
- `describeInterestTerms` nối thêm `· lãi kép`, `· quá hạn x%/tháng`, `· tính từ hạn trả`. `locked` dùng nó — nên
  chế độ chỉ đọc (`REQ-8`) tự hiện đủ.
- `syncDueDate`: không đổi. Nhưng `debt_entry`/`debt_edit` thêm kiểm `advancedError(_dueDate)` trước khi lưu
  (`REQ-3.1`, `REQ-5.1`), cùng cách `termMissing` đã làm.

## Sao lưu

`backup_codec`: khoá `interest` thêm `compound` (`true`), `startsFrom` (`due_date`), `overdueRatePpm`,
`overdueRateUnit` — **chỉ ghi khi khác mặc định**, nên khoản lát 1 ra **đúng byte cũ**. Decode: thiếu = mặc
định; sai kiểu/giá trị → `BackupError`; **vi phạm bất biến** (kép + cố định, lãi quá hạn + từ hạn trả) →
`BackupError` chứ không để `@Assert` ném `AssertionError` ra ngoài. `backupFormatVersion` giữ 2.

## Chiều nợ, trả một phần, trả dư, quá hạn

- **Chiều nợ**: engine không đọc `direction`. Test có hai chiều cho từng tuỳ chọn.
- **Trả một phần**: `REQ-1.1` — thứ tự C → U → P, test riêng.
- **Trả dư**: gốc âm, `C = U = 0`, lãi dừng (như lát 1); test với lãi kép.
- **Quá hạn**: đây là lát *tạo ra* ý nghĩa mới cho ngày hạn trả — ranh giới "hạn hôm nay chưa quá hạn"
  được test: lãi quá hạn bắt đầu **ngày sau** hạn.

## Error Handling

| Lỗi | Xử lý |
|---|---|
| Kép chưa xác nhận / kép + cố định / lãi quá hạn sai | `toTerms() == null`; form không lưu, hiện câu từ `advancedError` |
| *Từ hạn trả* mà không có hạn trả | như trên (`AC-57`) |
| Dữ liệu sao lưu vi phạm bất biến | `BackupError` — từ chối cả file |
| Khoản *từ hạn trả* mà `dueDate == null` tới `interestBalance` | `StateError` (lỗi dữ liệu, không phải luồng thường) |

## Requirements Traceability

| REQ | Nơi thực hiện |
|---|---|
| REQ-1, 1.1, 2, 3, 4 | `DebtCalc.interestBalance` (vòng lặp sự kiện), `projectedInterest` |
| REQ-1.2, 3.1 | `@Assert` ở `InterestTerms`; `InterestDraft.advancedError`; UI mờ kèm lý do |
| REQ-5, 5.1, 5.2, 5.3, 6 | `interest_advanced_screen.dart`, `interest_section.dart` |
| REQ-7 | `_Preview` → `DebtCalc.projectedInterest` |
| REQ-8 | `describeInterestTerms`, `InterestSection.locked` (đã có từ lát 1) |
| REQ-9, 9.1 | `AppDatabase._addAdvancedInterest`, `DebtRepository`, `backup_codec.dart` |
