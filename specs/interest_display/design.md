# Design — `interest_display`

> Requirements: [requirements.md](requirements.md)

- `AppSettings.showInterestDecimals` (`@Default(false)`, khoá `show_interest_decimals`, chữ `'true'` mới là
  bật — đóng khi hỏng như `remindersEnabled`). Bảng `settings` là key/value nên **không cần migration**.
- `showInterestDecimalsProvider = Provider<bool>` đọc `settingsProvider`, cùng lý do `currencySymbolProvider`:
  widget chỉ cần một cờ không rebuild khi đổi theme; test override đúng một provider. Chưa nạp → `false`.
- `interestRoundedProvider` (chip) đổi giá trị khởi tạo thành `!showInterestDecimals`; vẫn `autoDispose`,
  nên đổi công tắc thì chip về đúng theo công tắc mới.
- `formatVanShown(van, decimals:, currencySymbol:)` ở `number_format.dart` — một hàm cho mọi chuỗi thường
  (dòng sổ, phiếu). `MoneyText.van(rounded:)` đổi thành `bool?`: `null` = theo công tắc; truyền rõ = giữ.
- `ReminderSlipCard` nhận `showInterestDecimals` như tham số (widget vẽ ra ảnh ngoài màn hình, cùng lý do
  `currencySymbol`); màn phiếu đọc provider rồi truyền xuống.
- Cài đặt: `InterestDisplaySection` (một `SwitchListTile`) trong nhóm *Hiển thị lãi*, ngay dưới *Đơn vị tiền*.
  Lỗi lưu → `AppToast` (Rule 9), công tắc không nhảy.
- Sao lưu: khoá `showInterestDecimals` chỉ ghi khi `true`; đọc: chỉ `true` thật mới bật.

## Error Handling

| Lỗi | Xử lý |
|---|---|
| Lưu cài đặt hỏng | `AppToast.error`; công tắc giữ giá trị cũ |
| Khoá lạ trong bảng / file sao lưu | đọc ra tắt |
