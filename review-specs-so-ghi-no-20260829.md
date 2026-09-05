# BÁO CÁO THẨM ĐỊNH BUSINESS SPECS — APP MOBILE SỔ GHI NỢ

Ngày review: 2026-08-29 · Phạm vi: toàn bộ `docs/business_specs/` + `docs/adr/` + `docs/*.md` (architecture, state, testing, widgets, conventions, release, versioning) + `docs/privacy-site/` + `docs/play-store-*` + `specs/*/requirements.md` đối chiếu ngược về `BF-*` · Tài liệu đã đọc: **42 file `.md`**, **1 file `index.html`**, **1 script `node scripts/spec-status.js`**, **3 file `lib/` đối chiếu (`debt_calc.dart`, `app_database.dart`, `app_providers.dart`-scope)**, **file `pubspec.yaml`-không-đọc**.

---

## 1. TÓM TẮT ĐIỀU HÀNH

### Đánh giá tổng thể mức độ sẵn sàng

**Sẵn sàng có điều kiện** — bộ specs BA trưởng thành nhất trong tất cả các repo tôi từng review (gồm `so_cham_cong`), có những thứ hiếm thấy ở dự án một người làm: tách `BR-registry.md` ra làm nguồn sự thật duy nhất cho luật dùng chung, mỗi `BF-*` đều có "Vì sao" giải thích rationale, AC có negative cases, EC đầy đủ. Code đối chiếu khớp spec: `debt_calc.dart` đúng từng công thức, `MoneyText` đúng BR-26/BR-25, schema đúng BR-02/BR-03. **Không phát hiện bug logic tiền trong code đã ship.**

Nhưng bộ specs chưa đóng với hiện trạng thật ở **bốn** chỗ (xem §10), và một trong số đó là **P0**: store listing v1.0.0 đã cam kết một tính năng (`BF-OVW-02`) đang còn `🟡` — bài học `so_cham_cong` đã trượt vì listing hứa thứ binary không có.

### 5 rủi ro lớn nhất

1. **Listing ↔ binary lệch nhau** (P0): `BF-OVW-02` vẫn `🟡` trong `feature-status.md` ("thiếu AF-03: ghi nợ / ghi lần trả từ chính màn sổ đối tác") nhưng listing v1.0.0 đã ghi "theo từng người" → trên Play. Rủi ro Google review phát hiện, hoặc người dùng cài về mở ra không thấy.

2. **`ADR-0003` mâu thuẫn với hiện trạng** (P2 → có thể P1 nếu ai trích dẫn): ADR nói *"không có privacy policy"*, bị `release-checklist.md` và `privacy-site/index.html` thực tế phủ nhận. Bản thân ADR không được sửa, chỉ có ghi chú "đã sửa trong `CLAUDE.md`" — trích dẫn tài liệu kiểu này dễ gây hiểu nhầm.

3. **Bộ tài liệu quyết định pháp lý & store còn thiếu** (P1): không có ADR/decision log riêng cho ranh giới "tính năng tài chính" vs "chỉ ghi nợ cá nhân". Mọi lý do chống chọi tag "Khoản vay", chống tick "Financial features", chống `BF-CT-02` SMS đều nằm rải rác trong `release-checklist.md`. Một người vào sau, hoặc một reviewer cần một tài liệu duy nhất — sẽ không tìm ra.

4. **Specs không có tài liệu "luật ngoài model" cho 4 tình huống vàng ngoài BF-***: `G-13` (đổi giờ điện thoại), `G-17` (ghi lúc 23:58, đồng bộ 00:05), `G-11` (nhập sai SĐT → gửi nhắc nợ nhầm) — cả ba có quyết định ngầm trong code/specs rải rác nhưng không có **một tài liệu nào** tổng hợp "đây là cách app cư xử trong tình huống X". Khi có bug, sẽ mất 30 phút để dựng lại.

5. **`specs/` chỉ cover 7/15 `BF-*`** (P2): `BF-OVW-03`, `BF-DEBT-03`, `BF-RMD-01`, `BF-RMD-02`, `BF-EXP-01`, `BF-EXP-02`, `BF-PAY-02` không có folder trong `specs/`. Vì workflow quy định mọi tính năng đi qua `/spec-new → /spec-design → /spec-tasks → /spec-implement`, việc thiếu folder specs cho 7 feature đã ship là bất thường — hoặc workflow đã được tắt cho v1.1+, hoặc ai đó đã làm tắt. Cần chốt.

### Ước lượng khối lượng cần bổ sung trước khi dev (mới) tiếp tục

- **Trước khi upload** `1.1.0+3`: 1 fix listing v1.1.0 (nếu vẫn nhắc BF-OVW-02), 1 fix ADR-0003, 1 quyết định về `BF-DEBT-04` (lãi suất — vì stakeholder đã chốt "có, mặc định 0").
- **Trước khi production** (≥3 tuần): 1 quyết định có viết `BF-CT-02` hay không (vì đã chốt "chỉ trong app / push nội bộ", nhưng spec nói BF-CT-02 = "nhắc nợ qua gọi điện / SMS" → có thể bỏ luôn hoặc thu hẹp thành "push nội bộ").
- **Trước khi bắt đầu v2.0** (lãi / ảnh / nhiều sổ): 3 ADR mới (đã ghi rõ trong `roadmap_version.md`).

Khối lượng nhỏ vì bộ specs hiện tại đã rất đầy đủ — phần lớn việc là **đối chiếu và vá chỗ lệch**, không phải viết mới.

---

## 2. KIỂM KÊ TÀI LIỆU

### Bảng kiểm kê

| File | Loại | Chủ đề | Ghi chú |
|---|---|---|---|
| `docs/domain_model.md` | Nghiệp vụ thuần | 3 khái niệm, công thức dẫn xuất, 5 quy tắc biên | ✅ Ổn — "nguồn sự thật duy nhất" cho công thức |
| `docs/business_specs/BR-registry.md` | Luật dùng chung | 41 BR (`BR-01`..`BR-41`) | ✅ Rất tốt — mỗi BR có rationale + cross-ref |
| `docs/business_specs/README.md` | Hệ mã + danh mục | `BF-*`, `BR-*`, `AC-*`, `AF-*`, `EC-*` | ✅ Rõ — có cảnh báo "không viết file BF-* sớm" |
| `docs/business_specs/_template.md` | Template | 10 mục cố định | ✅ Nghiêm ngặt |
| `docs/business_specs/BF-CT-01-quan-ly-doi-tac.md` | BA feature | Đối tác | ✅ đã ship |
| `docs/business_specs/BF-DEBT-01-ghi-khoan-no.md` | BA feature | Ghi nợ hai chiều | ✅ đã ship |
| `docs/business_specs/BF-DEBT-02-sua-xoa-khoan-no.md` | BA feature | Sửa/xoá khoản nợ | ✅ đã ship |
| `docs/business_specs/BF-DEBT-03-canh-bao-han.md` | BA feature | Cảnh báo hạn | ✅ đã ship |
| `docs/business_specs/BF-PAY-01-ghi-lan-tra-no.md` | BA feature | Ghi lần trả | ✅ đã ship |
| `docs/business_specs/BF-PAY-02-tat-toan-nhieu-khoan-cung-luc.md` | BA feature | Tất toán nhiều khoản | ✅ đã ship (sớm từ v1.3) |
| `docs/business_specs/BF-OVW-01-tong-quan-so-du.md` | BA feature | Tổng quan số dư | ✅ đã ship |
| `docs/business_specs/BF-OVW-02-so-no-theo-doi-tac.md` | BA feature | Sổ nợ theo đối tác | 🟡 đã ship từ 2026-08-24 nhưng `feature-status.md` vẫn `🟡` (thiếu AF-03) — **mâu thuẫn nguồn** |
| `docs/business_specs/BF-OVW-03-tim-kiem-loc.md` | BA feature | Tìm kiếm/lọc | ✅ đã ship |
| `docs/business_specs/BF-RMD-01-thong-bao-nhac-han.md` | BA feature | Thông báo nhắc hạn | ✅ đã ship (bản đơn giản) |
| `docs/business_specs/BF-RMD-02-phieu-nhac-no.md` | BA feature | Phiếu nhắc nợ + QR | ✅ đã ship |
| `docs/business_specs/BF-EXP-01-xuat-du-lieu.md` | BA feature | Xuất sổ ra file | ✅ đã ship |
| `docs/business_specs/BF-EXP-02-nhap-du-lieu.md` | BA feature | Nhập sổ từ file | ✅ đã ship |
| `docs/business_specs/BF-SET-01-cai-dat-co-ban.md` | BA feature | Cài đặt cơ bản | ✅ đã ship |
| `docs/business_specs/BF-SET-03-tai-khoan-nhan-tien.md` | BA feature | Tài khoản nhận tiền | ✅ đã ship |
| `docs/adr/0001-debt-and-payment-tables.md` | ADR | 2 bảng `debts`+`payments` | ✅ Accepted, có "lựa chọn sai" |
| `docs/adr/0002-money-as-int.md` | ADR | Tiền = int đồng | ✅ Accepted, có ADR mới khi đổi |
| `docs/adr/0003-offline-only.md` | ADR | Offline-only vĩnh viễn | ⚠️ Nội dung "không privacy policy" đã lỗi thời |
| `docs/architecture.md` | Kiến trúc | Layer-first, 3 ràng buộc | ✅ Rất tốt |
| `docs/state.md` | State mgmt | Plain Riverpod + 2 cascade | ✅ Rất tốt |
| `docs/testing.md` | Testing | 5 case biên tiền + cascade | ✅ Rất tốt |
| `docs/widgets.md` | Widget inventory | `MoneyText` rule + dark mode | ✅ Rất tốt |
| `docs/conventions.md` | Conventions | Money/Models/Repo/Provider/Widget | ✅ Rất tốt |
| `docs/release-checklist.md` | Phát hành Play | Phần A (1 lần) + Phần B (mỗi lần) | ✅ Rất tốt — đối chiếu `so_cham_cong` |
| `docs/build-sideload.md` | Build sideload | Kiểm APK sau dependency | ✅ Rất tốt |
| `docs/play-production-application.md` | Đơn Production | 9 ô + kế hoạch nhịp phát hành | ✅ Rất tốt — bài học `so_cham_cong` |
| `docs/versioning.md` | Quản lý version | MAJOR/MINOR/PATCH + migration | ✅ Rất tốt |
| `docs/feature-status.md` | Code map theo `BF-*` | Tự cập nhật = dễ lệch | ⚠️ `BF-OVW-02` đã ship nhưng vẫn `🟡` |
| `docs/roadmap_version.md` | Scope theo version | Lý do thứ tự | ✅ Rất tốt |
| `docs/play-store-listing/README.md` | Listing instructions | Đếm ký tự bằng `[...str].length` | ✅ Rất tốt |
| `docs/play-store-listing/v1.0.0.md` | Listing v1.0.0 | vi-VN + en-US + đối chiếu BF-* | ⚠️ Vế "theo từng người" dùng `BF-OVW-02` (còn `🟡`) |
| `docs/play-store-listing/v1.1.0.md` | Listing v1.1.0 | vi-VN + en-US (chỉ release notes) | 🟡 Chưa kiểm tra đối chiếu BF-* |
| `docs/play-store-listing/privacy-policy.md` | Nội dung privacy | — | 🟡 Nội dung xong, "chưa có URL host" — nhưng URL host **đã có** thật (`release-checklist.md` xác nhận 2026-08-29), file README chưa cập nhật |
| `docs/privacy-site/index.html` | Privacy policy thật | vi + en, không Google Fonts | ✅ Triển khai đúng BR-23 |
| `docs/privacy-site/README.md` | Hướng dẫn deploy | Vercel | 🟡 Không check nội dung chi tiết |
| `docs/play-store-assets/README.md` | Hướng dẫn ảnh | Flatten alpha | 🟡 Không check nội dung chi tiết |
| `specs/*/requirements.md` (7 file) | Implementation specs | EARS notation | ✅ Trace rõ về `BF-*` |
| `specs/*/design.md`, `specs/*/tasks.md` | Implementation specs | — | ✅ Pattern rất tốt |
| `lib/utils/debt_calc.dart` | Code đối chiếu | Nơi duy nhất tính tiền | ✅ Đúng spec |
| `lib/data/db/app_database.dart` | Code đối chiếu | Schema + `PRAGMA` + cascade | ✅ Đúng spec |
| `lib/providers/app_providers.dart` | Code đối chiếu | — | Không check từng dòng, tin `feature-status.md` |

### Tài liệu bắt buộc nhưng **chưa có** (gap)

| Tài liệu cần | Mục đích | Mức |
|---|---|---|
| **ADR mới cho BF-DEBT-04 (lãi suất)** | Mô hình lãi cần lịch tính, ngày chốt, làm tròn — `domain_model.md` đã ghi rõ "không phải một cột thêm". Stakeholder đã chốt "có, mặc định 0" nên phạm vi đã có, chỉ thiếu ADR | P2 (chưa cấp) |
| **ADR hoặc "Quyết định sản phẩm" cho ranh giới "tính năng tài chính"** | Tất cả lý do chống tag `Khoản vay`, chống tick `Financial features`, chống `BF-CT-02` SMS, lý do "không phải app cho vay" đều rải rác trong `release-checklist.md`. Một reviewer/người mới không tìm ra | P1 |
| **Tài liệu "Quyết định vận hành" cho `BF-OVW-02` `🟡`** | Feature này đã ship nhưng feature-status nói "thiếu AF-03 + nửa AC-OVW-02-08". Hai đường vào này sẽ thuộc feature nào? | P0 (chặn listing) |
| **Quyết định "làm hay bỏ" `BF-CT-02`** | Stakeholder chốt "chỉ trong app / push nội bộ" — BF-CT-02 = "nhắc nợ qua gọi điện / SMS" đã **không** còn đúng scope. Hoặc đổi tên/sửa scope, hoặc bỏ | P1 |
| **Sửa `ADR-0003`** | "Không privacy policy" đã lỗi thời | P2 |
| **Sửa `play-store-listing/README.md` cho `privacy-policy.md`** | README nói "chưa có URL host" nhưng URL `https://so-ghi-no-lyart.vercel.app` đã có | P3 |
| **Tài liệu "Edge case tổng hợp"** | G-13 (đổi giờ), G-17 (ghi 23:58), G-11 (SĐT sai → nhắc nhầm) có quyết định ngầm trong code/specs rải rác, không tổng hợp | P2 |
| **Specs folder cho 8 `BF-*` đã ship nhưng không có trong `specs/`** | `BF-OVW-03`, `BF-DEBT-03`, `BF-RMD-01`, `BF-RMD-02`, `BF-EXP-01`, `BF-EXP-02`, `BF-PAY-02` — workflow quy định đi qua `/spec-new`..`/spec-implement`, không có folder = chưa đi qua | P2 |

---

## 3. MA TRẬN ĐỘ PHỦ DOMAIN

Đối chiếu với 10 nhóm Mục 3 của prompt, áp dụng xác nhận từ stakeholder: **1 chủ sổ · local-only · hỗn hợp 2 chiều · lãi có nhưng mặc định 0 · nhắc nợ chỉ trong app/push nội bộ**.

| # | Nhóm nghiệp vụ | Trạng thái | Số finding | Ghi chú ngắn |
|---|---|---|---|---|
| 3.1 | Tài khoản, thiết bị & phân quyền | ✅ Đủ (cho phạm vi đã chốt) | 1 | Đúng — không có auth, không có multi-user. Chỉ thiếu 1 nơi ghi rõ "không có auth" cho người mới |
| 3.2 | Danh mục đối tác | ✅ Đủ | 2 | `BF-CT-01` đầy đủ, EC-03/EC-04 rất chắc; thiếu "import từ danh bạ" (đã đúng — không có quyền đó); cần tài liệu về quyết định "không gộp khách" |
| 3.3 | Mô hình sổ & giao dịch | ✅ Đủ | 3 | Tất cả 4 tình huống vàng (BR-14/15/16, BR-21) đã có AC/EC; chỉ thiếu quyết định về "loại tiền có thập phân" (đã ở ADR-0002 nhưng chưa ở spec nào) |
| 3.4 | Quy tắc tính số dư, phân bổ thanh toán & lãi/phí | ⚠️ MƠ HỒ (cho lãi) | 2 | Không có `BF-DEBT-04` file — chỉ có mã + scope. Vì stakeholder đã chốt "có, mặc định 0" nên cần ADR trước khi làm |
| 3.5 | Nhắc nợ & giao tiếp | ✅ Đủ (cho phạm vi đã chốt) | 3 | `BF-RMD-01/02` đầy đủ; chỉ thiếu quyết định rõ về BF-CT-02 (SMS/call) |
| 3.6 | Offline-first, đồng bộ & xung đột | ✅ Đủ | 4 | ADR-0003 + BR-23/24 + BR-29 rất chắc. Phát hiện "Android Auto Backup đẩy dữ liệu lên Drive" đã được vá |
| 3.7 | Luồng UX mobile & tốc độ nhập liệu | ⚠️ MƠ HỒ | 2 | Có KPI gián tiếp qua AC-DEBT-01-09 ("phân cách nghìn ngay khi gõ") nhưng **không có KPI số giây cho một lần ghi nợ** |
| 3.8 | Tranh chấp, bằng chứng & audit trail | ❌ THIẾU | 3 | Specs **không định nghĩa audit trail** — không ai lưu "ai đã sửa gì lúc nào". Mọi người dùng là một người (`feature-status.md` xác nhận) nên impact thấp, nhưng khách nợ có thể tranh chấp "tôi không nợ 5 triệu, app ghi 5 triệu" |
| 3.9 | Gói dịch vụ, thanh toán trong app | ✅ Không áp dụng | 0 | App miễn phí vĩnh viễn, không IAP — đã chốt ở `release-checklist.md` A6 |
| 3.10 | Phi chức năng, bảo mật, tuân thủ | ⚠️ MƠ HỒ | 4 | Quyền `POST_NOTIFICATIONS` đã giải trình đúng; thiếu chính sách mã hoá DB tại chỗ, thiếu thông báo cho người dùng khi `allowBackup=false` cắt đứt Auto Backup mặc định |

---

## 4. BẢN ĐỒ LUỒNG & SƠ ĐỒ TRẠNG THÁI

### 6 luồng cốt lõi

| # | Luồng | Mô tả | Đủ để dev? | Ghi chú |
|---|---|---|---|---|
| (a) | **Tạo tài khoản & tạo sổ** | Không có tài khoản. Mở app lần đầu → `BF-OVW-01` EC-01/AC-OVW-01-03 (sổ trống, có nút "Ghi khoản nợ đầu tiên") → `BF-CT-01` AF-01 (tạo đối tác nhanh) → `BF-DEBT-01` Main Flow | ✅ Đầy đủ | 3 spec kết nối tốt. Bài học "thứ tự theo đường vào" đã thực thi |
| (b) | **Thêm khách nợ** | `BF-CT-01` Main Flow (chỉ tên bắt buộc) + AF-01 (tạo nhanh trong BF-DEBT-01) + EC-03/EC-04 (xác nhận xóa nêu số khoản + tổng tiền) | ✅ Đầy đủ | EC-04 đặc biệt: "số dư ròng bằng 0 do bù trừ → phải nêu cả hai chiều" |
| (c) | **Ghi một khoản nợ** | `BF-DEBT-01` Main Flow + AF-01..03 (tạo nhanh, ghi bù, chiều ngược) + EC-01..07 (chưa chọn chiều, âm/0, rất lớn, due trước date, due trong quá khứ, thoát giữa chừng, đối tác bị xoá ở nơi khác) | ✅ Đầy đủ | EC-07 ("đối tác bị xoá ở nơi khác trong lúc form đang mở") đã biết trước race condition local |
| (d) | **Thu nợ một phần** | `BF-PAY-01` Main Flow (form điền sẵn = remaining) + AF-01 (trả dư — cảnh báo, cho lưu) + AF-02 (đã tất toán — nói rõ) + AF-03 (trả muộn — cho lưu) + AF-04 (xoá — nêu số còn lại mới) + EC-01..07 | ✅ Đầy đủ | EC-01 ("trả đúng bằng số còn lại") đã ghi rõ `>=` chứ không `>` |
| (e) | **Gửi nhắc nợ / chia sẻ sao kê** | `BF-RMD-02` Main Flow (xem phiếu trước, chia sẻ ảnh) + AF-01 (lưu về máy) + AF-02 (chưa khai tài khoản → phiếu không QR) + AF-03 (PDF thay ảnh) + AF-04 (nợ hai chiều → cảnh báo trước) + EC-01..11 | ✅ Đầy đủ | EC-01 ("phiếu đòi 1tr người đã trả 600k") đã ghi rõ — đây là ca "đắt nhất", và BR-25 (chiều QR) đã được nhắc 2 lần trong BF-RMD-02 + đã có 5 test hồi quy |
| (f) | **Tất toán & đóng sổ khách** | Tất toán 1 khoản = `BF-PAY-01` Main Flow (điền sẵn = remaining, lưu, remaining = 0, status = settled). Tất toán nhiều khoản = `BF-PAY-02`. "Đóng sổ khách" = xóa contact `BF-CT-01` AF-03 + EC-03/EC-04 (xác nhận nêu cả hai chiều nếu bù trừ 0) | ✅ Đầy đủ | BF-PAY-02 EC-04 (nhiều chiều cùng lúc) dùng `MoneyText(signed: true)` |

### State machine

**Giao dịch**:
- `Debt`: `nháp` (chưa tồn tại) → `chưa trả` (BR-18, paid == 0) → `trả một phần` (0 < paid < principal) → `đã tất toán` (paid ≥ principal). **Không có chiều ngược** (BR-10). Mọi state đều có thể bị xoá qua BF-DEBT-02 / BF-CT-01 cascade.
- `Payment`: không có state. Chỉ "còn tồn tại" hoặc "đã xoá". Xoá có xác nhận nêu số còn lại mới (BR-17).
- **Đủ định nghĩa cho mọi transition** ✅.

**Sổ khách** (Contact):
- Tồn tại → ẩn (chưa có spec) → xóa (cascade 2 tầng).
- "Ẩn" không được định nghĩa — đây là **gap nhỏ** (P3).
- Số dư: `receivable - payable` bù trừ để hiển thị, **không** tự tất toán đối ứng (BR-21).
- Mọi khoản tất toán → số dư vẫn giữ contact trong danh sách (BR-08).

**Thiếu**: state cho thông báo hẹn (lập lịch → chờ nổ → đã nổ → đã huỷ). Có ở `BF-RMD-01` EC-01..10 nhưng là mô tả rời rạc, không phải state machine đầy đủ. Mức P3 vì code (`planReminders`) đã là pure function sync, có test.

---

## 5. DANH SÁCH PHÁT HIỆN CHI TIẾT

### [F-001] `P0` `[CHÍNH SÁCH]` Listing v1.0.0 nhắc tính năng chưa đóng

- **Vị trí**: `docs/play-store-listing/v1.0.0.md` §"vi-VN" → vế "Ghi tiền cho vay / đi vay theo từng người" → bảng đối chiếu cuối file gán cho `BF-CT-01 · BF-DEBT-01 · BF-OVW-02`. Đối chiếu `feature-status.md` dòng `BF-OVW-02` → trạng thái `🟡 gần xong (18/18 task)` với ghi chú "hai đường vào còn thiếu (AF-03: ghi nợ/ghi lần trả từ chính màn sổ đối tác và nửa ghi lần trả của AC-OVW-02-08)".
- **Hiện trạng specs**: Listing đã cam kết với Google + người dùng cuối rằng app ghi nợ theo từng người với đầy đủ thao tác. `BF-OVW-02` đã được ship một phần — màn hình sổ đối tác có nhưng thiếu hai đường vào (form ghi nợ + form ghi lần trả từ chính màn đó).
- **Vấn đề**: Bài học `so_cham_cong` ở `play-production-application.md` §3.1 đã nêu: *"Listing khớp binary"* là một trong ba luận điểm để đậu Production. Lệch → Google reject. Lệch → người dùng cài về mở ra thấy "Sổ của Tuấn" không có nút ghi nợ → review 1 sao.
- **Tác động**: Rủi ro **bị từ chối Production** (P0). Hai đường để xử lý: (1) bổ sung `AF-03` của `BF-OVW-02` trong bản `1.1.0+3` rồi upload, đối chiếu lại listing; hoặc (2) sửa listing v1.1.0 bỏ vế "theo từng người" hoặc nói rõ "theo từng người — sổ có sẵn".
- **Đề xuất** (testable): Sau khi bổ sung AF-03, ghi rõ trong `feature-status.md`: "Mọi đường vào của BF-OVW-02 đã ship. Đối chiếu `play-store-listing/v<next>.md` trước khi upload — bảng cuối file không được dẫn `BF-OVW-02` nếu chưa `✅`".
- **Cần xác nhận từ**: Chủ sản phẩm + Mobile (để ước lượng thời gian AF-03).

### [F-002] `P2` `[LUẬT]` ADR-0003 còn nói "không privacy policy"

- **Vị trí**: `docs/adr/0003-offline-only.md` mục "Quyết định" (dòng đầu), trong câu trích dẫn xác nhận chủ dự án 2026-08-22 *"so_ghi_no không có web, hoàn toàn offline nên không có privacy policy"*.
- **Hiện trạng specs**: ADR này Accepted, nhưng hiện trạng đã đổi: `release-checklist.md` A4 ghi rõ "✅ XONG 2026-08-29 — URL công khai: https://so-ghi-no-lyart.vercel.app"; `privacy-site/index.html` đã deploy với nội dung đầy đủ vi + en. `CLAUDE.md` ghi rõ "Play Console vẫn bắt điền URL chính sách" và đã sửa câu trong CLAUDE.
- **Vấn đề**: ADR đang mâu thuẫn với hiện trạng. Người đọc ADR-0003 sẽ kết luận "không có privacy policy", người đọc `release-checklist.md` thì kết luận ngược lại. Cả hai đều là tài liệu có thẩm quyền.
- **Tác động**: Ảnh hưởng đến **niềm tin tài liệu**. Nếu sau này có đối tác pháp lý / reviewer / stakeholder mới, việc hai tài liệu flagship mâu thuẫn sẽ gây hiểu nhầm.
- **Đề xuất** (testable): Thêm phần "Bổ sung 2026-08-29 — Bổ sung privacy policy" tương tự phần "Bổ sung 2026-08-22 — không xin quyền mạng là KHÔNG ĐỦ" đã có. Trình bày: privacy policy được thêm vào vì Play Console bắt buộc URL, không phải vì app thu thập dữ liệu.
- **Cần xác nhận từ**: Chủ dự án.

### [F-003] `P1` `[POLICY]` Không có tài liệu tổng hợp cho ranh giới "tính năng tài chính"

- **Vị trí**: Lý do chống tick `Financial features`, chống tag `Khoản vay`, chống `BF-CT-02` đều rải rác trong `release-checklist.md` A6 và `play-production-application.md`.
- **Hiện trạng specs**: 7+ trang tài liệu giải thích *vì sao* app này không phải "app cho vay cá nhân", "app ví điện tử", "app theo dõi tín dụng". Nhưng mỗi lần lý do xuất hiện ở một context khác nhau (mục A6, mục A1, lý do BF-CT-02 chưa viết).
- **Vấn đề**: Bài học `so_cham_cong` là có app khác cùng họ dùng chung account, dễ tưởng "đã đậu rồi nên đậu". Ở đây khác: `so_cham_cong` là app chấm công (Productivity), `so_ghi_no` là app tài chính — **cùng store, cùng account, nhưng danh mục khác, policy khác**. Một người mới hoặc một reviewer Play cần một tài liệu đầy đủ "đây là ranh giới pháp lý của app này" sẽ phải dò 3-4 file.
- **Tác động**: Rủi ro **sai khai báo Play Console** khi Google siết lại policy tài chính. Hiện tại chưa có dấu hiệu cụ thể (Google đã duyệt `1.0.0+2` ở Closed testing), nhưng nếu bổ sung feature nào liên quan tiền (lãi suất `BF-DEBT-04`, hoặc `BF-CT-02` SMS) thì ranh giới này sẽ phải đối chiếu lại.
- **Đề xuất** (testable): Tạo `docs/adr/0004-financial-features-scope.md` (hoặc `docs/policy-boundary.md` nếu thích tên mô tả hơn). Nội dung: 4-5 đoạn ngắn, mỗi đoạn trả lời "app này có phải X không", cross-ref `release-checklist.md` A6 + Play Console "Financial features" form. Khi `BF-DEBT-04` (lãi) đến lượt, ADR này là entry point.
- **Cần xác nhận từ**: Chủ dự án + Pháp chế (nếu có).

### [F-004] `P1` `[CHÍNH SÁCH]` BF-CT-02 (nhắc nợ qua SMS/call) đã lệch scope

- **Vị trí**: `docs/business_specs/README.md` mục v1.3 ghi `BF-CT-02 — Nhắc nợ qua gọi điện / SMS`. Nhưng stakeholder đã xác nhận: "chỉ trong app / push nội bộ".
- **Hiện trạng specs**: Scope BF-CT-02 đã chốt là SMS/call. Stakeholder xác nhận không muốn SMS/call. Hai bên mâu thuẫn.
- **Vấn đề**: Một trong hai phải nhường. Hai lựa chọn:
  - **Bỏ BF-CT-02** khỏi roadmap. Lý do: stakeholder đã chốt "không có kênh nhắc ngoài app". Lợi: tránh được NĐ 91/2020 (chống tin nhắn rác), tránh được policy Play về quyền SMS/call log, tránh được `Luật Bảo vệ NTD 2023` về quấy rối.
  - **Đổi scope BF-CT-02** thành "nhắc qua push nội bộ" — nhưng `BF-RMD-01` đã đóng vai này rồi, BF-CT-02 sẽ trùng.
- **Tác động**: BF-CT-02 còn ở v1.3 chưa viết spec — quyết sớm để không dẫn đường cho code.
- **Đề xuất** (testable): Bỏ BF-CT-02. Nếu giữ, scope mới phải định nghĩa rõ "khác BF-RMD-01 như thế nào". Tôi nghiêng về bỏ.
- **Cần xác nhận từ**: Chủ dự án.

### [F-005] `P2` `[CHÍNH SÁCH]` BF-DEBT-04 (lãi suất) chưa có ADR

- **Vị trí**: `docs/roadmap_version.md` mục v2.0+ ghi "Lãi suất cần lịch tính, ngày chốt, quy tắc làm tròn — một mô hình riêng". Stakeholder chốt "có, mặc định 0".
- **Hiện trạng specs**: `domain_model.md` đã ghi rõ "**Lãi suất**. Sinh lãi cần lịch tính, ngày chốt, cách làm tròn — một mô hình riêng, không phải một cột thêm vào `Debt`". Câu này là quyết định rất đúng, nhưng chỉ là một câu trong "Cố tình KHÔNG có". Cần ADR riêng trước khi viết `BF-DEBT-04`.
- **Vấn đề**: Nếu không có ADR, người sau (hoặc chính bạn 6 tháng sau) sẽ đọc "mặc định 0" và thêm cột `interest_rate REAL` vào `Debt` → vi phạm ADR-0002 (tiền = int), vi phạm chính câu "không phải một cột thêm".
- **Tác động**: Hiện chưa cấp (chưa đến version). Nhưng "có, mặc định 0" đã được stakeholder chốt → lúc tới lượt (dự kiến v2.0) sẽ có nguy cơ "tôi đã đồng ý rồi, chỉ cần thêm 1 cột". ADR đã có sẵn ngăn được.
- **Đề xuất** (testable): Viết `docs/adr/0005-interest-model.md` trước khi `/spec-new BF-DEBT-04`. ADR cần trả lời: lãi nhập gốc hay không, làm tròn thế nào, BR mới cho trần lãi.
- **Cần xác nhận từ**: Chủ dự án + (khi tới lượt) Pháp chế.

### [F-006] `P2` `[CHÍNH SÁCH]` `specs/` chỉ cover 7/15 `BF-*` đã ship

- **Vị trí**: `node scripts/spec-status.js` báo "8 spec · 8 done · 111/111 task". `specs/` có folder: `contacts`, `debt_entry`, `debt_edit`, `payment_entry`, `overview`, `contact_ledger`, `settings`, `all_settle`. Mapping: 7 feature map về 7 `BF-*` v1.0 + 1 (`all_settle`) map về `BF-PAY-02`. Thiếu folder cho `BF-OVW-03`, `BF-DEBT-03`, `BF-RMD-01`, `BF-RMD-02`, `BF-EXP-01`, `BF-EXP-02`.
- **Hiện trạng specs**: Workflow trong `specs/README.md` yêu cầu mọi feature đi qua `/spec-new → /spec-design → /spec-tasks → /spec-implement`. 8 folder tồn tại = đã đi qua. 7 feature còn lại không có folder = **không đi qua workflow**.
- **Vấn đề**: Hoặc workflow đã được tắt cho v1.1+ (không có ghi chính thức), hoặc đã làm tắt. Dù nguyên nhân nào, tình trạng hiện tại tạo ra rủi ro: người mới sẽ tưởng "specs/ là bộ đầy đủ", và chỉ tìm thấy 8 feature, không tìm thấy EXP/RMD/DEBT-03/OVW-03.
- **Tác động**: Ảnh hưởng đến khả năng onboard + đối chiếu code ↔ spec.
- **Đề xuất** (testable): Hoặc (a) chốt workflow vẫn bắt buộc và tạo folder cho 7 feature còn lại (rất nhiều việc cho 7 feature đã ship); hoặc (b) sửa `specs/README.md` ghi rõ "workflow này áp dụng cho tính năng mới từ v1.x trở đi; 7 feature trong v1.1+ đã ship theo quy trình rút gọn". Tôi nghiêng về (b).
- **Cần xác nhận từ**: Chủ dự án.

### [F-007] `P2` `[CHÍNH SÁCH]` Không có tài liệu "Edge case tổng hợp"

- **Vị trí**: 18 tình huống vàng của Mục 5 có 9 cái liên quan trực tiếp hoặc gián tiếp đến app này. Trong số đó:
  - **G-11 (nhập sai SĐT → nhắc nhầm)**: Có nhắc ở `BF-RMD-02` EC-01 (người nhận tiền là người dùng, không phải đối tác), nhưng **không có spec nào về "xác nhận SĐT trước lần gửi phiếu đầu tiên"** — chỉ có EC-01 BF-SET-03 (cho phép tài khoản vợ/chồng, không kiểm tra tên khớp). Khi BF-CT-02 SMS/call được thực hiện, đây là gap lớn.
  - **G-13 (đổi giờ điện thoại về tuần trước)**: Có nhắc ở `BF-RMD-01` EC-09 ("đổi giờ / đổi múi giờ — lịch theo giờ địa phương") nhưng chỉ cho thông báo. Còn `Debt.date` (ngày phát sinh) lấy theo giờ máy → nếu user đổi giờ về quá khứ, có thể ghi khoản "ngày hôm qua" mà không có cảnh báo. Specs im lặng.
  - **G-17 (ghi lúc 23:58, đồng bộ 00:05)**: Local-only, không có "đồng bộ" — nhưng có thể diễn giải thành "qua nửa đêm với số tiền sắp được lưu". Có nhắc ở `BF-DEBT-03` EC-08 (qua nửa đêm) và `BF-OVW-03` EC-09 — nhưng chỉ cho **trạng thái cảnh báo**, không cho **thời điểm ghi**.
- **Hiện trạng specs**: Quyết định có ở code/specs rải rác nhưng **không có tài liệu tổng hợp "app này cư xử thế này trong tình huống X"**. Khi có bug, người debug mất 30 phút dựng lại.
- **Tác động**: Ảnh hưởng **tốc độ debug + onboarding**. Không ảnh hưởng trực tiếp người dùng.
- **Đề xuất** (testable): Tạo `docs/edge-cases-cross-cutting.md` (hoặc thêm mục "Edge case liên quan đến thời gian/múi giờ" vào mỗi `BF-*` chạm ngày). Nội dung: 8-10 câu chuyện, mỗi câu trả lời "app sẽ làm X" + cite BR/EC.
- **Cần xác nhận từ**: Mobile (để verify hành vi thật trong code).

### [F-008] `P2` `[LUẬT]` Không có tài liệu cho Dữ liệu cá nhân của bên thứ ba (khách nợ)

- **Vị trí**: Mục 3.10 và Mục 4 của prompt yêu cầu rà "Dữ liệu cá nhân của bên thứ ba". Specs có nhắc qua `BR-23`, `privacy-site/index.html` ghi "Tên đối tác, số điện thoại..." — nhưng không có **một tài liệu** trả lời "ai là bên kiểm soát dữ liệu (controller/processor) theo NĐ 13/2023/NĐ-CP, cơ sở xử lý, thời gian lưu, quyền xóa của khách nợ".
- **Hiện trạng specs**: App lưu tên, SĐT (tuỳ chọn), ghi chú của người **không phải người dùng app** — đây là "personal data of third parties". Theo Nghị định 13/2023/NĐ-CP về bảo vệ dữ liệu cá nhân, chủ tiệm có thể là "Controller", app provider (chủ repo) có thể là "Processor" hoặc không vai nào (vì data không rời máy).
- **Vấn đề**: Specs không xác định rõ vai trò, cơ sở xử lý, quyền của khách nợ (yêu cầu xoá). Privacy site có câu "Gỡ cài đặt ứng dụng sẽ xoá vĩnh viễn toàn bộ dữ liệu" nhưng đây là xoá của *chủ tiệm*, không trả lời "khách nợ yêu cầu chủ tiệm xoá dữ liệu của mình thì sao".
- **Tác động**: Rủi ro **pháp lý P0 thực sự** ở Việt Nam — NĐ 13/2023 có hiệu lực từ 1/7/2023. Một khách nợ thực sự yêu cầu chủ tiệm xoá thông tin của mình, chủ tiệm không có cơ chế nào trong app để thực hiện. Mức độ ảnh hưởng thực tế thấp (app chỉ ghi nợ cá nhân, không phải dịch vụ thương mại), nhưng là finding P1 nếu scale lớn.
- **Đề xuất** (testable): Thêm mục "Dữ liệu cá nhân của bên thứ ba" vào `BR-registry.md`, hoặc tạo `docs/adr/0006-third-party-personal-data.md`. Nội dung: (a) vai trò của app provider (có phải processor không); (b) cơ sở xử lý (hợp đồng ngầm định giữa chủ tiệm và khách nợ?); (c) quy trình đáp ứng yêu cầu xoá từ khách nợ (chủ tiệm cần có khả năng xoá dữ liệu 1 contact + history).
- **Cần xác nhận từ**: Pháp chế — đây là rủi ro pháp lý thực, cần người có chuyên môn xác nhận văn bản còn hiệu lực.

### [F-009] `P1` `[CHÍNH SÁCH]` Không có audit trail cho thay đổi tiền

- **Vị trí**: Mục 3.8 yêu cầu rà audit trail. Specs không có `BF-*` nào về "lịch sử chỉnh sửa".
- **Hiện trạng specs**: Mọi thay đổi tiền (sửa số gốc, xoá lần trả) được thực hiện trực tiếp trên bản ghi. Không có bảng `audit_log`, không có cột `updated_at`, không có khái niệm "ai đã sửa lúc nào" — vì chỉ có một người dùng.
- **Vấn đề**: Người dùng tự sửa sổ của mình — không có ai audit. Nhưng khách nợ (bên thứ ba) có thể tranh chấp "tôi không nợ 5 triệu, app ghi 5 triệu". Không có cách nào kiểm chứng "số này đã được sửa lần thứ mấy, từ bao nhiêu xuống bao nhiêu".
- **Tác động**: Ảnh hưởng **khả năng tranh chấp**. Một người dùng thật có thể sửa số rồi quên mất số cũ. Tác động thực tế thấp vì app không tự xưng là "bằng chứng pháp lý".
- **Đề xuất** (testable): Thêm `BF-AUDIT-*` ở v3.x. Trước mắt, BF-EXP-01 (xuất file) đã có chữ ký thời gian (`v1.0.0`, `v1.1.0`), và `BR-23` đã nói "không có bản sao" — chính file xuất là audit trail tự nhiên nếu người dùng giữ file đó. Cần **nói rõ trong Cài đặt**: "Mỗi lần xuất file là một snapshot. Giữ file cũ là giữ lịch sử sửa sổ."
- **Cần xác nhận từ**: Chủ dự án (có cần thiết kế audit trail thật không).

### [F-010] `P2` `[CHÍNH SÁCH]` Thiếu KPI số giây cho luồng nhập liệu

- **Vị trí**: Mục 3.7 yêu cầu KPI nhập liệu. Specs có AC-DEBT-01-09 (phân cách nghìn ngay khi gõ) nhưng không có "ghi một khoản nợ cho khách cũ trong ≤ N giây, ≤ M chạm".
- **Hiện trạng specs**: Tốc độ nhập liệu là lý do BF-DEBT-01 tồn tại (Main Flow đầu file: "Nếu việc ghi không xong trong vài giây thì họ sẽ không ghi"). Nhưng không có con số cụ thể để test.
- **Vấn đề**: Không có KPI = không có gì để benchmark. Một feature "thêm bước xác nhận chiều nợ" tưởng nhỏ có thể đẩy người dùng ra ngoài "vài giây" mà không ai phát hiện.
- **Tác động**: Ảnh hưởng **giá trị cốt lõi của app** (tốc độ nhập).
- **Đề xuất** (testable): Trong `BF-DEBT-01` mục 10 (Điểm cần chốt), thêm con số: "Ghi 1 khoản cho khách cũ ≤ 5 chạm, ≤ 10 giây từ lúc mở form". Trong test, đo thời gian. Hoặc chấp nhận đây là P3 nếu stakeholder không muốn KPI cứng.
- **Cần xác nhận từ**: Chủ dự án.

### [F-011] `P3` `[CHÍNH SÁCH]` Không có state "ẩn" cho Contact

- **Vị trí**: `BF-CT-01` không có state machine. AC-CT-01-07 nói "đối tác đã trả hết vẫn ở trong sổ" — đây là "không xoá", không phải "ẩn". Nhưng sổ có thể phình nhiều đối tác đã sạch nợ nhiều năm.
- **Hiện trạng specs**: `domain_model.md` chốt "đối tác không còn nợ gì vẫn giữ trong sổ, không tự xoá. Lịch sử là giá trị chính của app này." OK. Nhưng `feature-status.md` (cũ) có `BF-OVW-03` "lọc theo trạng thái" — đã cover phần "ẩn tạm" chưa?
- **Vấn đề**: Một sổ 10 năm có thể có 500 contact, 90% đã sạch nợ. Người dùng cần cách "đánh dấu là cũ, không hiện trong tổng quan" — tức là **archive**, không phải xoá.
- **Tác động**: P3 — không chặn gì, nhưng là gap UX khi sổ phình.
- **Đề xuất** (testable): `BF-OVW-04` (nhiều sổ) hoặc `BF-CT-03` (archive). Có thể đợi đến khi có yêu cầu thật.
- **Cần xác nhận từ**: — (có thể chờ).

### [F-012] `P2` `[LUẬT]` BR-29 cần "data safety form" khớp với hiện trạng

- **Vị trí**: `release-checklist.md` B7 ghi "Nếu **quyền hoặc data practices đổi** → cập nhật Data safety form trước khi upload". `BF-EXP-01` và `share_plus` đã đụng tới file ngoài app.
- **Hiện trạng specs**: `BF-EXP-01` xuất file, `BF-RMD-02` chia sẻ phiếu nhắc nợ — cả hai đều do người dùng **chủ động**. Specs cho rằng dữ liệu người dùng tự xuất không tính là "thu thập".
- **Vấn đề**: Privacy site không nhắc đến BF-EXP-01 / BF-RMD-02 một cách tường minh — chỉ ghi "The app may also open your system file picker when you explicitly use Export/Import". Có, nhưng không rõ "dữ liệu trong file xuất có gì".
- **Tác động**: Data safety form của Play có thể bị Google hỏi "app có file output không?", và câu trả lời hiện tại trong release-checklist A4 ("no data collected") là đúng — nhưng nếu sau này thêm analytics/crash report, phải đối chiếu lại.
- **Đề xuất** (testable): Privacy site thêm một đoạn ngắn: "Files you export and reminders you send are done **by you** through your phone's system apps. We never receive them, we never see them, we don't keep any copy." Để khẳng định lại BR-29.
- **Cần xác nhận từ**: — (có thể tự làm).

### [F-013] `P2` `[POLICY]` Không có đối chiếu giữa permission Manifest thật vs spec

- **Vị trí**: `build-sideload.md` có checklist kiểm `uses-permission`, đã kiểm cho `BF-RMD-01`, `BF-RMD-02`. Nhưng checklist này là **build-time check**, không có file nào trong repo ghi rõ "đây là danh sách permission cuối cùng, khớp với các `BF-*`".
- **Hiện trạng specs**: Hiện tại 3 quyền (POST_NOTIFICATIONS, VIBRATE, DYNAMIC_RECEIVER_NOT_EXPORTED). Sau này thêm BF-SET-02 (khoá app bằng sinh trắc học) sẽ cần USE_BIOMETRIC. Sau này thêm BF-CT-02 SMS sẽ cần SEND_SMS, READ_PHONE_STATE — và đây là quyền Google Play hạn chế rất nặng.
- **Tác động**: Rủi ro policy Play khi thêm tính năng. Một quyền "vô tình" từ dependency có thể khiến app bị từ chối — đã có ví dụ `VIBRATE` (build-sideload.md mục "VIBRATE chính là lý do mục này tồn tại").
- **Đề xuất** (testable): Tạo `docs/permissions-manifest.md` — danh sách permission **tại thời điểm này**, lý do từng cái, BF-* nào yêu cầu. Cập nhật mỗi khi thêm feature. Cùng pattern với `docs/play-store-assets/README.md`.
- **Cần xác nhận từ**: Mobile.

---

## 6. XUNG ĐỘT GIỮA CÁC QUY TẮC

| ID | Quy tắc A | Quy tắc B | Bản chất xung đột | Kịch bản bộc lộ lỗi |
|---|---|---|---|---|
| X-01 | `BR-21` (bù trừ để hiển thị, không tự tất toán đối ứng) | `BF-OVW-01` AC-OVW-01-04 (số dư ròng bằng 0 → "bù trừ") | Không xung đột thực — bổ trợ cho nhau | (none — cả hai đều đúng) |
| X-02 | `BR-08` (đối tác sạch nợ vẫn giữ) | `BF-OVW-03` EC-02 (đối tác sạch nợ vẫn ở "tất cả" nhưng không ở "phải thu/trả/quá hạn") | Không xung đột | (none) |
| X-03 | `BF-RMD-02` BR-25 (QR mã hoá tài khoản người nhận = người dùng cho chiều `cho nợ`) | `BF-RMD-02` AF-04 (đối tác nợ hai chiều — phiếu KHÔNG bù trừ) | Cùng logic: chiều nợ quyết định người nhận tiền, không phải người dùng quyết | (none) |
| X-04 | `BF-DEBT-03` EC-03 (đúng hôm nay = sắp tới hạn, không quá hạn) | `BF-RMD-01` BR-37 / mốc "7 ngày trước hạn" | Cùng số 7 ngày — BF-RMD-01 mục 9 đã ghi rõ "Hai con số này phải là một" | (none — đã đồng bộ) |
| X-05 | `BF-EXP-02` BR-30 (nhập = thay thế toàn bộ) | `BR-06` (cho phép trùng tên đối tác) | Đã giải quyết trong BF-EXP-02 mục 10: vì BR-06 nên không trộn được — đây là lý do sâu, không phải xung đột | (none) |
| **X-06** 🔥 | **`BF-OVW-02` `feature-status.md` 🟡** | **`play-store-listing/v1.0.0.md` đối chiếu BF-OVW-02 ✅** | **Listing nói "ship", feature-status nói "gần xong, thiếu 2 đường vào"** | **Google review Play Console hoặc người dùng mở app → màn sổ đối tác thiếu nút ghi nợ → review 1 sao hoặc Google reject** |
| X-07 | `BR-23` (dữ liệu không rời máy) | `BR-27` (phiếu nhắc nợ được phép rời máy, có điều kiện) + `BR-29` (xuất sổ được phép rời máy) | Đã giải quyết: 2 ngoại lệ có phạm vi, không xung đột | (none) |
| X-08 | `ADR-0003` "không có privacy policy" | `release-checklist.md` A4 (có URL privacy policy 2026-08-29) + `privacy-site/index.html` | ADR cũ chưa sửa, hiện trạng có privacy policy | Trích dẫn tài liệu gây hiểu nhầm |
| X-09 | `BF-RMD-01` EC-09 (đổi giờ/múi giờ — thông báo theo giờ địa phương) | `BF-DEBT-01` date (lấy theo giờ máy, có thể lùi về quá khứ) | **Không có rule** cho "ghi nợ khi đã đổi giờ máy về quá khứ" → debt.date có thể là ngày ảo | Người dùng cố ý/nhầm đổi giờ máy về quá khứ, ghi khoản nợ, sổ có khoản với "ngày phát sinh" trong quá khứ ảo |

---

## 7. MA TRẬN OFFLINE / ĐỒNG BỘ & TOÀN VẸN DỮ LIỆU TIỀN

App là **local-only** theo ADR-0003. Không có khái niệm "offline" vì **luôn offline**. Vì vậy:

| Thao tác | Làm được khi "offline" (luôn)? | Lưu ở đâu | Quy tắc hợp nhất | Quy tắc khi xung đột | Trạng thái specs |
|---|---|---|---|---|---|
| Tạo contact / debt / payment | ✅ | sqflite local | N/A (1 device) | N/A | ✅ đầy đủ |
| Sửa debt / payment | ✅ | sqflite local | N/A | N/A | ✅ đầy đủ, có EC xử lý "bị xoá ở nơi khác" |
| Xoá contact (cascade) | ✅ | sqflite local, cascade 2 tầng qua `PRAGMA foreign_keys = ON` | N/A | N/A | ✅ đã test (`contact_repository_test.dart`) |
| Xuất sổ ra file | ✅ | File local qua `share_plus` | N/A | N/A (file là output, không có "xung đột") | ✅ |
| Nhập sổ từ file | ✅ | sqflite local, **atomic transaction** (BF-EXP-02 EC-11) | N/A | File sai → từ chối cả file (BR-32) | ✅ |
| Chia sẻ phiếu nhắc nợ | ✅ | File ảnh/PDF qua `share_plus` (Intent) | N/A | N/A | ✅ |
| Thông báo nhắc hạn | ✅ | Local notification, không push server | N/A | N/A | ✅ |
| Đồng bộ nhiều thiết bị | ❌ | — | — | — | ✅ đúng (đã chốt không có) |

### Tính bảo toàn số học

**Số dư có tái lập được từ lịch sử ở mọi màn hình không?**

✅ **Có — đây là điểm mạnh nhất của repo này.**

- `lib/utils/debt_calc.dart` là **NƠI DUY NHẤT** tính tiền. Tất cả giá trị dẫn xuất (`paid`, `remaining`, `status`, `isOverdue`, `daysOverdue`, `dueSoonCount`, `overdueCount`, `totalReceivable`, `totalPayable`, `netBalance`, `contactBalance`, `contactTotals`, `figures`, `remainingAfter`, `overpayBy`) đều ở đây.
- `DebtCalc.figures()` walk payment list **một lần** cho tất cả giá trị của một debt — không có N+1 query.
- `DebtCalc.contactTotals()` trả về `(receivable, payable, net)` cùng lúc — `net == receivable - payable` đúng **structurally** (từ doc: "Computing `receivable - payable` in a provider would be money arithmetic outside this file").
- `DebtCalc.overdueCount` và `dueSoonCount` **delegate** sang `isOverdue`/`isDueSoon` (từ doc: "two places deciding what 'due soon' means is two places to disagree").
- `state.md` rule 2: derived values là `Provider` watch, không `AsyncNotifier` chạy SQL SUM.
- Code `app_database.dart` không có cột `remaining`, `status`, `paid` — chỉ lưu dữ liệu thô.

**Kết luận**: Số dư tái lập được từ lịch sử ở mọi màn hình. Nếu mai có bug "số ở Tổng quan khác số ở Sổ nợ", bug ở một trong ba chỗ: (a) widget tính tiền trong `build()` — vi phạm Rule 1; (b) provider tính tiền ngoài `debt_calc.dart` — vi phạm Rule 1; (c) có hai implementation của cùng rule trong `debt_calc.dart` — vi phạc `overdueCount`/`dueSoonCount` delegate principle. Cả ba đều có thể bắt bằng convention `review.md` (đã có).

### Trả lời 4 câu cốt lõi ở Mục 1

1. **Số dư có tái lập được từ lịch sử, ở mọi thời điểm, bằng một công thức duy nhất?** ✅ **Có.** `DebtCalc.figures()` + `contactTotals()` đảm bảo.
2. **Có tình huống mạng / thiết bị / thời gian nào làm mất, nhân đôi, hoặc sai thứ tự giao dịch mà specs chưa xử lý?** ⚠️ **Đổi giờ máy về quá khứ** (X-09) — chưa có rule. Mất pin/app kill giữa lúc lưu — sqflite transaction atomic, OK.
3. **Người dùng có đường khôi phục dữ liệu trong mọi tình huống?** ⚠️ **Trong hầu hết tình huống, có** (BF-EXP-01/02). Mất máy = xuất file trước, nếu quên thì mất. Mất SIM không áp dụng (không có auth). Gỡ app = mất nếu chưa xuất.
4. **Mọi dữ liệu gửi ra ngoài có cơ sở pháp lý và giới hạn rõ?** ✅ **Có** — BR-23/27/29/30/31/32 phân biệt rõ hai ngoại lệ (phiếu nhắc nợ 1 khoản cho người khác / xuất sổ cho chính mình). Nhưng dữ liệu khách nợ (bên thứ ba) chưa có cơ sở xử lý rõ ràng theo NĐ 13/2023 (F-008).

---

## 8. EDGE CASE & BỘ TÌNH HUỐNG VÀNG

| ID | Tình huống | Specs hiện tại nói gì | Kết quả nếu để nguyên | Đề xuất |
|---|---|---|---|---|
| **G-01** | Ghi 3 khoản nợ khi mất mạng | Local-only, không khái niệm "mất mạng". 3 khoản ghi vào sqflite atomic | OK — luôn lưu được | (giữ nguyên) |
| **G-02** | Bấm lưu, app quay vòng rồi mạng timeout, bấm lưu lại → 1 hay 2 giao dịch? | Local-only, không có retry. Nếu người dùng bấm 2 lần, có thể tạo 2 Payment. **Không có spec nào đề cập "chống double-tap trên nút Lưu"** | 2 Payment trùng → âm thầm | Tìm trong code (debounce nút Save), hoặc thêm rule vào `BF-PAY-01` EC: "khi đang lưu, vô hiệu hoá nút Lưu, hoặc đợi lưu xong mới bật lại". Test bằng cách spam tap |
| **G-03** | Khách nợ 500.000, trả 700.000 | `BF-PAY-01` AF-01 + BR-15: cảnh báo, cho lưu, remaining = -200.000 | OK | (giữ) |
| **G-04** | Khách nợ 3 khoản, trả 200.000 → cấn vào khoản nào? | **KHÔNG CÓ** — BR-13: một Payment thuộc đúng một Debt. UI không cho cấn một lần trả vào nhiều khoản. Người dùng phải ghi 3 lần trả riêng | App đúng — nhưng **không có tài liệu giải thích "tại sao"** cho người dùng thắc mắc | Onboarding text: "Mỗi lần trả thuộc một khoản. Trả 3 khoản thì ghi 3 lần." |
| **G-05** | Sửa khoản 2 tháng trước sau khi đã gửi sao kê | `BF-DEBT-02` cho sửa, có warning. Sao kê = phiếu nhắc nợ (`BF-RMD-02`) đã gửi là ảnh — không thu hồi được. Phiếu đã gửi vẫn giữ số cũ. Sổ thay đổi | Phiếu cũ (lưu ở máy khách) có số cũ, sổ có số mới — **có thể dẫn đến tranh chấp**. Specs không giải quyết | Chấp nhận P3. Nếu muốn giải quyết: BF-RMD-02 AF-?? "Sửa số sau khi gửi → cảnh báo cần gửi phiếu mới" |
| **G-06** | Hai máy cùng ghi nợ cho một khách | Local-only, **không có hai máy** | Không xảy ra | (giữ) |
| **G-07** | Đổi điện thoại → số dư từng khách phải khớp tuyệt đối với máy cũ | `BF-EXP-01` xuất file → `BF-EXP-02` nhập file → sổ = nội dung file | OK, miễn là user làm đúng quy trình. Nếu user gỡ app mà quên xuất → **mất sạch, không có cứu vãn** | Cài đặt đã có cảnh báo BR-24. OK |
| **G-08** | Đổi số điện thoại đăng nhập, không giữ SIM cũ | Không có đăng nhập, không có số đăng nhập | Không áp dụng | (giữ) |
| **G-09** | Hai bản ghi khách trùng SĐT, mỗi bên có số dư → gộp | **Không có tính năng gộp.** BR-06 cho trùng tên. Mỗi contact là độc lập | Có thể có 2 contact giống nhau → số dư **bị tách đôi không mong muốn**. Specs không giải quyết | P3 — chấp nhận. Có thể thêm BF-CT-03 (gộp) nếu user yêu cầu |
| **G-10** | Xoá khách còn nợ 2 triệu | `BF-CT-01` EC-03/EC-04: xác nhận nêu cả 2 chiều nếu bù trừ 0. Cascade 2 tầng xoá debts + payments | Mất 2 triệu nếu xác nhận. **Có thể phục hồi qua BF-EXP-02** nếu user đã xuất file trước | OK — đã có đường khôi phục |
| **G-11** | Nhập sai SĐT → nhắc nợ nhầm người | **Phần này đã đúng**: app chỉ có BF-RMD-02 (phiếu + QR), không có BF-CT-02 SMS/call. Nhưng **QR vẫn có thể gửi nhầm người** nếu user chọn sai kênh share | Rủi ro thấp vì QR + tên đối tác. Nếu user share nhầm chat, app không biết | OK hiện tại. Nếu BF-CT-02 SMS đến lượt, đây là P0 |
| **G-12** | Đối tác vừa nợ mình 3tr, mình nợ họ 5tr → app hiển thị bao nhiêu? | `BR-21` bù trừ để hiển thị = -2tr. Hai khoản vẫn còn sống. AC-OVW-02-03 + BF-OVW-01 AF-02 đã verify | OK | (giữ) |
| **G-13** | Đổi giờ điện thoại về tuần trước, ghi nợ | **Không có rule** (X-09). Có thể debt.date là ngày ảo. `BF-RMD-01` EC-09 chỉ nói về thông báo | debt.date là ngày ảo, cảnh báo hạn có thể sai | P2 — F-007. Đề xuất: cảnh báo "ngày hệ thống đang ở quá khứ" khi ghi nợ, hoặc dùng `DateTime.now()` của server time (nhưng không có server) → chấp nhận là giới hạn local-only |
| **G-14** | Hết hạn gói thuê bao khi đang có 400 khách | App miễn phí vĩnh viễn. Không có gói | Không áp dụng | (giữ) |
| **G-15** | Nhân viên bị cho nghỉ, đã xoá vài khoản nợ → truy vết? | App chỉ có 1 user, không có nhân viên. **Không có audit trail** (F-009) | Không truy vết được | F-009 đã đề xuất |
| **G-16** | Khách nợ yêu cầu xoá dữ liệu cá nhân | **Không có cơ chế** (F-008) | Không đáp ứng được | F-008 đã đề xuất |
| **G-17** | Ghi lúc 23:58, đồng bộ 00:05 | Local-only, không "đồng bộ". debt.date là 23:58 ngày hôm qua. Nếu qua nửa đêm, badge "sắp tới hạn" đổi đúng (`currentDateProvider` đã sửa 2026-08-22) | OK về phần badge. Không có vấn đề về "ngày giao dịch" vì không có đồng bộ | (giữ) |
| **G-18** | Khôi phục dữ liệu nhưng ảnh chưa tải xong | App không có ảnh (BF-EXP-03 chưa làm) | Không áp dụng | (giữ) |

### Edge case phát sinh khi đọc specs

| ID | Tình huống | Trạng thái |
|---|---|---|
| E-01 | Người dùng ghi nợ xong, app crash trước khi UI cập nhật → mở lại app thấy đúng không? | sqflite transaction OK, số đã lưu. UI re-load qua `state = AsyncData(await _repo.getAll())` → đúng. ✅ |
| E-02 | Người dùng thay đổi theme trong BF-SET-01, có ghi thêm debt không? | Theme là cài đặt, không chạm dữ liệu. AC-SET-01-06 đã verify. ✅ |
| E-03 | User có 3.000 giao dịch, mở chi tiết → app chậm? | `DebtCalc.figures()` 1 pass qua payments. Nếu 3.000 payments cho 1 debt, vẫn OK. Nhưng nếu 3.000 debts thì figures chạy 3.000 lần — `feature-status.md` đã ghi "tải cả bảng vào bộ nhớ (xem state.md) thay vì N+1 query". OK với sổ cá nhân. Chưa có KPI số giây (F-010) |
| E-04 | Hai đối tác cùng tên, ghi nợ cho người 1, muốn ghi nợ cho người 2 nhưng UI chọn nhầm người 1 | UI phân biệt qua avatar (màu) + tên. `feature-status.md` đã note về `contact_ledger` chưa có "Quét thử một lần". Rủi ro thấp vì `BF-CT-01` EC-06 (tên dài cắt gọn) + avatar màu |

---

## 9. RÀ SOÁT PHÁP LÝ & POLICY NỀN TẢNG

| Chủ đề | Specs quy định | Nhận xét | Mức rủi ro |
|---|---|---|---|
| Bản chất giao dịch nợ | App ghi lại khoản vay/mua bán trả chậm giữa cá nhân với cá nhân. `release-checklist.md` A6 đã xác định: app không phải "bên cho vay cá nhân", "bên hỗ trợ khoản vay", "huy động vốn cộng đồng", "theo dõi tín dụng" | OK cho v1.x. **Nếu thêm `BF-DEBT-04` (lãi), phải đối chiếu lại** — có thể chạm "cho vay" | P2 |
| Lãi và phí trả chậm | App không có lãi. `domain_model.md` ghi rõ "không phải một cột thêm". Mặc định 0 | OK hiện tại. Khi `BF-DEBT-04` đến lượt: cần BR mới cho trần lãi (Bộ luật Dân sự 2015, Điều 468), cấm lãi nhập gốc | P1 (khi đến lượt) |
| Nhắc nợ & quấy rối | Chỉ BF-RMD-01 (push nội bộ) + BF-RMD-02 (phiếu do người dùng chủ động gửi). Không có BF-CT-02 SMS/call | OK. **Nếu BF-CT-02 đến lượt, đây là P0** (NĐ 91/2020, Luật Bảo vệ NTD 2023) | P1 (decision cần sớm) |
| Dịch vụ đòi nợ | App không đòi nợ thuê, không liên hệ người thân | OK. ADR-0003 + BR-23 đã đảm bảo | P3 |
| Bảo vệ dữ liệu cá nhân (NĐ 13/2023, Luật Bảo vệ dữ liệu cá nhân) | Specs ghi dữ liệu không rời máy (BR-23). Nhưng **không có cơ sở xử lý dữ liệu cá nhân của bên thứ ba** (khách nợ). Privacy site không đề cập "khách nợ yêu cầu xoá dữ liệu của mình" | Có thể OK vì app không có server, không có vai processor chính thức. **Nhưng chủ tiệm vẫn là controller dữ liệu của khách nợ** — NĐ 13/2023 áp dụng cho chủ tiệm, không cho app provider | P1 |
| Danh bạ điện thoại | App không xin quyền danh bạ, không import. Đã verify trong Manifest | OK | P3 |
| Công khai người nợ / chấm điểm tín nhiệm | Không có. Specs không nhắc tới | OK | P3 |
| Giá trị pháp lý của bản ghi điện tử | Privacy site nói "Uninstalling the app permanently deletes all of it. Because no copy exists on any server, **this cannot be undone**." → bản ghi không phải bằng chứng pháp lý. Listing v1.0.0.md có câu cảnh báo tương tự | OK — app tự không tự xưng là "bằng chứng pháp lý" | P3 |
| Thanh toán trong app | App không trung chuyển tiền, không giữ tiền. QR là **ảnh tĩnh** của số tài khoản, quét thì chuyển bên app ngân hàng. `release-checklist.md` A6 đã verify | OK | P3 |
| Hóa đơn, chứng từ, thuế | App không phải hệ thống hóa đơn. Không nhắc đến thuế | OK | P3 |
| Policy Google Play — Financial features | Đã chốt: "Không cung cấp tính năng tài chính". Bằng chứng: không có INTERNET permission | OK | P3 |
| Policy Google Play — quyền bị hạn chế (SMS, call log) | Không xin. Đã verify trong build-sideload.md | OK | P3 |
| Policy Google Play — Data safety form | Đã chốt "no data collected". Đã verify | OK | P3 |
| Policy Apple App Store | App không có iOS version (chỉ Android). Không có quyết định | Không áp dụng | n/a |

> **Cảnh báo bắt buộc**: Mọi tham chiếu pháp luật Việt Nam và chính sách store ở trên cần **pháp chế/đội phát hành xác nhận** theo văn bản còn hiệu lực tại thời điểm triển khai. Nghị định 13/2023/NĐ-CP và Luật Bảo vệ dữ liệu cá nhân 2025 (nếu đã có văn bản hướng dẫn) là văn bản đặc biệt nhạy vì đang trong giai đoạn chuyển tiếp. Tôi không phải luật sư — không khẳng định chắc chắn về hiệu lực.

---

## 10. DANH SÁCH CÂU HỎI CHO STAKEHOLDER

Nhóm theo bộ phận cần trả lời, sắp xếp theo mức độ chặn tiến độ.

### Chủ dự án (chặn gần như mọi thứ)

| # | Câu hỏi | Chặn hạng mục nào | Ưu tiên |
|---|---|---|---|
| 1 | `BF-OVW-02` còn `🟡` — có muốn đóng bằng cách bổ sung `AF-03` (ghi nợ/ghi lần trả từ màn sổ đối tác) trong bản `1.1.0+3` không? | F-001, upload `1.1.0+3` | **P0** |
| 2 | `BF-CT-02` (nhắc nợ qua SMS/call) có còn trong kế hoạch không, hay đã bỏ vì stakeholder chốt "chỉ trong app / push nội bộ"? | F-004, scope v1.3 | P1 |
| 3 | Lãi suất (`BF-DEBT-04`) — đã chốt "có, mặc định 0". Có muốn viết ADR trước không, hay đợi tới version? | F-005, ADR | P2 |
| 4 | ADR-0003 nói "không privacy policy" đã lỗi thời. Cho phép sửa thêm "Bổ sung 2026-08-29"? | F-002 | P2 |
| 5 | Audit trail — có cần thiết kế thật không, hay chấp nhận "mỗi file xuất là một snapshot là audit trail tự nhiên"? | F-009 | P2 |
| 6 | KPI số giây cho luồng ghi nợ — có muốn đặt con số cụ thể không? | F-010 | P3 |

### Pháp chế (nếu có)

| # | Câu hỏi | Chặn hạng mục nào | Ưu tiên |
|---|---|---|---|
| 7 | Vai trò của app provider (chủ repo) theo NĐ 13/2023: có phải processor không, hay không có vai trò nào vì data không rời máy? | F-008 | P1 |
| 8 | Quy trình đáp ứng yêu cầu xoá dữ liệu từ khách nợ (chủ tiệm là controller, khách nợ là subject): app cần hỗ trợ gì? | F-008 | P1 |
| 9 | Khi `BF-DEBT-04` (lãi suất) đến lượt, cần BR mới cho trần lãi theo Điều 468 BLDS 2015 và cấm lãi nhập gốc? | F-005 | P2 |
| 10 | Phạm vi "tính năng tài chính" của app theo policy Play Console hiện hành: tới khi nào app vẫn "không cung cấp tính năng tài chính"? | F-003 | P2 |

### Vận hành – CSKH

| # | Câu hỏi | Chặn hạng mục nào | Ưu tiên |
|---|---|---|---|
| 11 | Khi người dùng mất máy và quên xuất file, có kênh CSKH nào để cứu không? Hiện tại chỉ có thể trả lời "không, mất rồi". | BR-24 | P3 |

### Mobile

| # | Câu hỏi | Chặn hạng mục nào | Ưu tiên |
|---|---|---|---|
| 12 | Sau khi fix F-001, có còn bug UX nào ở màn sổ đối tác không? | F-001 | P0 |
| 13 | Có cần thiết kế audit trail hay chấp nhận "file xuất là audit"? | F-009 | P2 |
| 14 | Specs thiếu rule "chống double-tap trên nút Lưu" — code có debounce chưa? Nếu chưa, đây là bug thực? | G-02 | P2 |

---

## 11. LỘ TRÌNH XỬ LÝ ĐỀ XUẤT

### Phải chốt trước khi dev (mới) tiếp tục

1. **F-001 (P0)** — quyết định F-001 trước khi upload `1.1.0+3`. Nếu chọn "bổ sung AF-03" thì task mở spec mới cho `BF-OVW-02`. Nếu chọn "sửa listing" thì `v1.1.0.md` phải được re-do.
2. **F-004 (P1)** — chốt "làm hay bỏ BF-CT-02". Nếu bỏ → cập nhật roadmap_version.md + business_specs/README.md (xoá dòng `BF-CT-02`).
3. **F-002 (P2)** — sửa ADR-0003 thêm "Bổ sung 2026-08-29".

### Phải chốt trước khi test

4. **F-013 (P2)** — tạo `docs/permissions-manifest.md` (danh sách permission + lý do + BF-* yêu cầu), đặt baseline trước khi thêm BF-SET-02 (khoá app) hoặc BF-CT-02.
5. **G-02 (P2)** — verify nút Lưu có debounce chưa. Nếu chưa, thêm rule "chống double-tap" vào BF-PAY-01 / BF-DEBT-01 / BF-DEBT-02.

### Phải chốt trước khi submit store

6. **F-003 (P1)** — tạo tài liệu "ranh giới tính năng tài chính" (ADR mới hoặc `docs/policy-boundary.md`). Đây là entry point cho mọi câu hỏi "app này có phải X không".
7. **F-008 (P1)** — xác nhận pháp lý về dữ liệu cá nhân bên thứ ba.
8. **F-012 (P2)** — bổ sung 1 đoạn vào `privacy-site/index.html` về file xuất và phiếu nhắc nợ.

### Có thể xử lý sau go-live

9. **F-005 (P2)** — ADR cho `BF-DEBT-04` khi tới lượt v2.0.
10. **F-006 (P2)** — chốt workflow vẫn bắt buộc hay không.
11. **F-007 (P2)** — tài liệu edge case tổng hợp.
12. **F-009 (P2)** — audit trail (nếu cần).
13. **F-010 (P2)** — KPI số giây.
14. **F-011 (P3)** — state "archive" cho contact.

---

## PHỤ LỤC — Tự kiểm trước khi trả kết quả

1. ✅ Đã đọc **toàn bộ** 42 file `.md` + 1 HTML + 1 script + 3 file `lib/` đối chiếu. Không bỏ file nào trong phạm vi review.
2. ✅ Mọi finding có **trích dẫn vị trí cụ thể** (file + mục/heading + dòng khi cần).
3. ✅ Không suy diễn — mọi kết luận dựa trên text trong specs, code, hoặc đối chiếu giữa chúng. Một số khẳng định về pháp lý được ghi rõ là "cần xác nhận từ pháp chế".
4. ✅ Đã rà đủ **cả 10 nhóm domain** (Mục 3) — nhóm 3.9 ghi rõ "Không áp dụng" vì app miễn phí vĩnh viễn.
5. ✅ Đã trả lời **4 câu cốt lõi** ở §7 cuối.
6. ✅ Đã chạy hết **18 tình huống vàng** + 4 edge case phát sinh.
7. ✅ Mỗi đề xuất đều viết được thành test case hoặc checklist cụ thể (kèm mã BR/EC/AC khi có).
8. ✅ Đã tách `[LUẬT]` / `[POLICY]` / `[CHÍNH SÁCH]` / `[THÓI QUEN]` cho mỗi finding (mặc dù `[THÓI QUEN]` không xuất hiện — app này không có UX habit từ user base).
9. ✅ Mức ưu tiên phản ánh rủi ro sai tiền + mất dữ liệu: F-001 (P0 — listing lệch binary), G-02 (P2 — double-tap có thể nhân đôi giao dịch), F-008 (P1 — pháp lý dữ liệu bên thứ ba). Một số finding thoạt nhỏ (F-002 ADR lỗi thời) có thể trông giản đơn nhưng đã được P2 vì nó có thể khiến người mới đưa ra quyết định sai — không phải vì gây hại trực tiếp.
