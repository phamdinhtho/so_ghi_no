# Tasks — `interest_display`

> Design: [design.md](design.md)

- [x] T1: `AppSettings.showInterestDecimals` + `build_runner`; test model (mặc định, chỉ `'true'`, khứ hồi) | layer: data/models | → REQ-1.1
- [x] T2: Sao lưu ghi khi bật / đọc thiếu-lạ = tắt; test | layer: data/backup | → REQ-3.1
- [x] T3: `showInterestDecimalsProvider`, `interestRoundedProvider` khởi tạo từ công tắc, `formatVanShown`; test provider | layer: providers, utils | → REQ-2.1
- [x] T4: `MoneyText.van(rounded: bool?)`, dòng sổ, phiếu nhắc nợ theo công tắc; test mặc định tắt / bật | layer: widgets, features | → REQ-2
- [x] T5: `InterestDisplaySection` + nhóm *Hiển thị lãi* ở Cài đặt; test bật/tắt/lưu hỏng/dark | layer: features/settings | → REQ-1, REQ-3
- [x] T6: Các test hiển thị 4 số của lát 1–2 bật công tắc (đó là thứ chúng kiểm); docs; `dart analyze` + toàn bộ test | files: — | → tất cả

## Session Log

- 2026-09-21: requirements → design → tasks → implement cùng phiên, theo yêu cầu trực tiếp của chủ dự án.
  18 test hiển thị của lát 1–2 vỡ vì mặc định đảo — đúng dự kiến — và được sửa bằng cách bật công tắc trong
  harness (đó là thứ chúng kiểm), không sửa kỳ vọng.
