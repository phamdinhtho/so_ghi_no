# Task xử lý — từ báo cáo `review-specs-so-ghi-no-20260829.md`

> **Nguồn**: báo cáo thẩm định BA ngày 2026-08-29 (cùng thư mục). Mỗi task dưới đây map về một finding `F-XXX` trong báo cáo.
>
> **Quy ước đánh dấu**:
> - `[ ]` chưa làm · `[~]` đang làm · `[x]` xong
> - Mức ưu tiên theo báo cáo: **P0** chặn upload/production · **P1** chặn trước khi production · **P2** vá nhanh, không chặn tiến độ · **P3** có thể đợi
> - Loại: `[LUẬT]` / `[POLICY]` / `[CHÍNH SÁCH]` / `[THÓI QUEN]`
> - Người xác nhận cuối: **Chủ dự án** / **Pháp chế** / **Mobile** / **Vận hành-CSKH** / `—` (tự làm)
>
> **Cách dùng**: tick `[x]` khi task xong. Khi tất cả task trong một phase xong → chuyển phase tiếp theo (xem §0).

---

## §0 — Lộ trình 4 phase

| Phase | Mục tiêu | Bao gồm | Phải xong trước |
|---|---|---|---|
| **Phase 1** | Dọn P0 + P1 chặn upload/production | T-001..T-005 | Phase 2 |
| **Phase 2** | Vá nhanh P2/P3 dễ làm | T-006..T-010 | Phase 3 |
| **Phase 3** | Thiết kế/ADR cho tính năng tương lai | T-011..T-014 | Phase 4 |
| **Phase 4** | Nghiên cứu + cập nhật tài liệu xuyên suốt | T-015..T-018 | — (làm bất kỳ lúc nào) |

---

# Phase 1 — P0 + P1 chặn upload / production

> Mục tiêu: an toàn cho `1.1.0+3` upload lên Closed testing + đơn Production. 5 task. Phụ thuộc theo thứ tự: T-001 xong → T-002 và T-003 có thể chạy song song. T-004 và T-005 có thể chạy song song với T-001..T-003 (chỉ cần stakeholder trả lời).

---

## [T-001] `P0` `[CHÍNH SÁCH]` Chốt hướng xử lý `BF-OVW-02` `🟡` ↔ listing

- **Finding gốc**: `F-001`
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `docs/feature-status.md` (dòng `BF-OVW-02`) — trạng thái `🟡 gần xong (18/18 task)`, ghi chú "thiếu AF-03: ghi nợ / ghi lần trả từ chính màn sổ đối tác; nửa ghi lần trả của AC-OVW-02-08"
  - `docs/play-store-listing/v1.0.0.md` — bảng đối chiếu cuối file gán "theo từgười" → `BF-CT-01 · BF-DEBT-01 · BF-OVW-02`
  - `docs/play-production-application.md` — kế hoạch nhịp phát hành có `1.1.0+4` cho "BF-OVW-02 đóng nốt AF-03"
- **Mô tả**: Chốt 1 trong 2 hướng:
  - **Hướng A** (ưu tiên): Bổ sung `AF-03` của `BF-OVW-02` để feature lên `✅` thật trước khi upload `1.1.0+3`. Sau đó update `feature-status.md` + giữ nguyên listing.
  - **Hướng B**: Sửa `play-store-listing/v1.1.0.md` bỏ vế "theo từgười" hoặc nói rõ phạm vi đang hạn chế.
- **Tiêu chí xong** (testable):
  1. Đã có câu trả lời rõ ràng từ stakeholder (chọn A hay B) — ghi lại trong comment review PR hoặc commit message
  2. Nếu chọn A: folder `specs/contact_ledger_af03/` (hoặc mở rộng `specs/contact_ledger/`) đã có `requirements.md` + `design.md` + `tasks.md` (≥1 task done)
  3. Nếu chọn B: file `play-store-listing/v1.1.0.md` đã re-do, không còn nhắc "theo từgười" hoặc có scope note rõ ràng
- **Người xác nhận cuối**: Chủ dự án + Mobile (ước lượng thời gian AF-03)
- **Ước lượng**: 30 phút quyết định + (A: 3-5 ngày implement; B: 1-2 giờ sửa listing)

---

## [T-002] `P2` `[LUẬT]` Sửa `ADR-0003` — bổ sung mục privacy policy

- **Finding gốc**: `F-002`
- **Phụ thuộc**: không (có thể làm song song T-001)
- **Vị trí trong repo**:
  - `docs/adr/0003-offline-only.md` — mục "Quyết định" còn ghi "không có privacy policy"
  - `docs/release-checklist.md` A4 — đã có URL `https://so-ghi-no-lyart.vercel.app` (xác nhận 2026-08-29)
  - `docs/privacy-site/index.html` — đã deploy nội dung đầy đủ vi + en
- **Mô tả**: Thêm mục "Bổ sung 2026-08-29 — Privacy policy" vào `ADR-0003` (cùng pattern với mục "Bổ sung 2026-08-22 — 'không xin quyền mạng' là KHÔNG ĐỦ" đã có). Trình bày: privacy policy được thêm vì Play Console bắt buộc URL, không phải vì app thu thập dữ liệu; nội dung policy phản ánh đúng BR-23 (data không rời máy).
- **Tiêu chí xong** (testable):
  1. File `docs/adr/0003-offline-only.md` có thêm mục bổ sung, giữ nguyên format ADR (Accepted, ngày, người xác nhận)
  2. Câu gốc "không có privacy policy" đã được làm rõ (không xoá — lịch sử ADR; bổ sung ngữ cảnh)
  3. `git diff` chỉ chạm file này, không đụng file khác
- **Người xác nhận cuối**: Chủ dự án
- **Ước lượng**: 15-20 phút

---

## [T-003] `P1` `[POLICY]` Tạo tài liệu "ranh giới tính năng tài chính"

- **Finding gốc**: `F-003`
- **Phụ thuộc**: không (có thể làm song song T-001)
- **Vị trí trong repo**:
  - `docs/release-checklist.md` A6 — lý do "không cung cấp Financial features" rải rác
  - `docs/play-production-application.md` — câu trả lời cho 9 ô Play Console
  - **Chưa có**: 1 tài liệu duy nhất tổng hợp ranh giới
- **Mô tả**: Tạo file `docs/adr/0004-financial-features-scope.md` (hoặc `docs/policy-boundary.md` — chọn 1). Nội dung 4-5 đoạn ngắn, mỗi đoạn trả lời "app này có phải X không" cho 4-5 câu hỏi Play Console hay hỏi: (a) tính năng tài chính? (b) cho vay cá nhân? (c) hỗ trợ khoản vay? (d) theo dõi tín dụng? (e) huy động vốn cộng đồng? Mỗi đoạn cross-ref sang `release-checklist.md` A6 + phần Play Console form liên quan.
- **Tiêu chí xong** (testable):
  1. File mới tồn tại, có format ADR (Bối cảnh, Quyết định, Lý do, Hệ quả)
  2. Bảng trong file liệt kê ≥4 câu hỏi Play Console, mỗi câu có câu trả lời "Có/Không" + cite chéo
  3. Khi `BF-DEBT-04` (lãi) đến lượt, có thể link tới file này làm entry point
- **Người xác nhận cuối**: Chủ dự án + Pháp chế (nếu có)
- **Ước lượng**: 1-2 giờ

---

## [T-004] `P1` `[CHÍNH SÁCH]` Chốt phạm vi `BF-CT-02` (làm / bỏ / đổi scope)

- **Finding gốc**: `F-004`
- **Phụ thuộc**: không (chờ stakeholder trả lời; có thể làm song song)
- **Vị trí trong repo**:
  - `docs/business_specs/README.md` mục v1.3 — ghi `BF-CT-02 — Nhắc nợ qua gọi điện / SMS ⬜ chưa có file`
  - `docs/roadmap_version.md` mục v1.3 — đề cập tương tự
  - Stakeholder đã xác nhận "chỉ trong app / push nội bộ"
- **Mô tả**: Chốt 1 trong 3 hướng và cập nhật tài liệu:
  - **Hướng A** (khuyến nghị): **Bỏ** `BF-CT-02` — cập nhật `business_specs/README.md` + `roadmap_version.md` xoá dòng, đánh dấu "❌ đã bỏ" theo quy ước trong `README.md` mục "Hệ mã"
  - **Hướng B**: Đổi scope `BF-CT-02` thành "nhắc qua push nội bộ" — nhưng `BF-RMD-01` đã đóng vai này; cần viết rõ "khác BF-RMD-01 như thế nào"
  - **Hướng C**: Giữ nguyên SMS/call — chấp nhận rủi ro NĐ 91/2020 + Play policy
- **Tiêu chí xong** (testable):
  1. Stakeholder đã chốt hướng (ghi lại trong comment commit hoặc PR)
  2. Nếu A: dòng `BF-CT-02` trong `business_specs/README.md` có marker `❌ đã bỏ` + lý do 1 dòng; cùng xử lý ở `roadmap_version.md`
  3. Nếu B: file `BF-CT-02-*.md` mới (hoặc đổi scope trong README) định nghĩa rõ "khác BF-RMD-01 như thế nào"
  4. Nếu C: ADR mới đánh giá rủi ro NĐ 91/2020 + policy Play + Luật Bảo vệ NTD 2023, có chữ ký stakeholder
- **Người xác nhận cuối**: Chủ dự án
- **Ước lượng**: 30 phút quyết + 30 phút cập nhật tài liệu

---

## [T-005] `P1` `[LUẬT]` Tạo tài liệu cho Dữ liệu cá nhân bên thứ ba (khách nợ)

- **Finding gốc**: `F-008`
- **Phụ thuộc**: không (chờ pháp chế; có thể làm song song)
- **Vị trí trong repo**:
  - `docs/BR-registry.md` — BR-23 đã có ("dữ liệu không rời máy") nhưng chỉ về **dữ liệu của người dùng**, không nói về dữ liệu khách nợ
  - `docs/privacy-site/index.html` — đoạn "Deleting your data" chỉ nói "Uninstalling the app"
  - **Chưa có**: tài liệu về vai trò controller/processor theo NĐ 13/2023/NĐ-CP
- **Mô tả**: Tạo 1 trong 2:
  - **Hướng A**: Mục mới "Dữ liệu cá nhân của bên thứ ba (khách nợ)" trong `BR-registry.md`, định nghĩa BR mới (BR-42?) về (a) cơ sở xử lý dữ liệu khách nợ (hợp đồng ngầm định giữa chủ tiệm ↔ khách nợ); (b) quyền của khách nợ (được yêu cầu xoá); (c) nghĩa vụ của chủ tiệm
  - **Hướng B** (kỹ hơn): ADR riêng `docs/adr/0006-third-party-personal-data.md` — Bối cảnh (NĐ 13/2023), Quyết định (app provider không phải processor, chủ tiệm là controller), Lý do (data không rời máy), Hệ quả (cần tài liệu hướng dẫn cho chủ tiệm khi khách nợ yêu cầu xoá)
- **Tiêu chí xon** (testable):
  1. File tồn tại (A: BR-42 trong registry; B: ADR mới)
  2. Nội dung trả lời được 3 câu: (a) Vai trò của app provider? (b) Cơ sở xử lý? (c) Quy trình đáp ứng yêu cầu xoá từ khách nợ?
  3. Có cite NĐ 13/2023 + ghi chú "cần pháp chế xác nhận văn bản còn hiệu lực"
- **Người xác nhận cuối**: Pháp chế (quan trọng — đây là rủi ro pháp lý thực)
- **Ước lượng**: A: 1 giờ; B: 2-3 giờ. Cả hai đều phụ thuộc pháp chế review.

---

# Phase 2 — Vá nhanh P2/P3 dễ làm

> Mục tiêu: dọn nợ tài liệu, tăng chất lượng repo, không chặn gì. 5 task. Có thể chạy song song, theo thứ tự bất kỳ.

---

## [T-006] `P2` `[CHÍNH SÁCH]` Đối chiếu workflow `specs/` cho 7 `BF-*` đã ship

- **Finding gốc**: `F-006`
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `node scripts/spec-status.js` — báo "8 spec · 8 done · 111/111 task"
  - `specs/README.md` — quy trình `/spec-new → /spec-design → /spec-tasks → /spec-implement` cho mọi feature
  - `docs/feature-status.md` — 15 `BF-*` đã ship, chỉ 8 có folder trong `specs/`
- **Mô tả**: Chốt 1 trong 2 hướng và cập nhật `specs/README.md`:
  - **Hướng A** (khuyến nghị): Thêm 1 đoạn vào `specs/README.md` ngay sau "Hiện có" ghi rõ "Workflow này áp dụng cho tính năng **mới** từ v1.x trở đi. 7 `BF-*` trong v1.1+ (`BF-OVW-03`, `BF-DEBT-03`, `BF-RMD-01`, `BF-RMD-02`, `BF-EXP-01`, `BF-EXP-02`, `BF-PAY-02`) đã ship theo quy trình rút gọn vì lý do lịch sử — xem `docs/business_specs/<file>.md` và `feature-status.md`."
  - **Hướng B**: Tạo folder cho 7 feature còn lại (rất nhiều việc, không khuyến nghị cho đã-ship)
- **Tiêu chí xong** (testable):
  1. `specs/README.md` có đoạn giải thích tại sao chỉ 8/15 `BF-*` có folder
  2. Người mới đọc file không còn "tưởng specs/ đầy đủ"
- **Người xác nhận cuối**: Chủ dự án
- **Ước lượng**: 10-15 phút

---

## [T-007] `P2` `[CHÍNH SÁCH]` Verify nút Lưu có debounce không (G-02)

- **Finding gốc**: G-02 + F-008 đề cập gián tiếp
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `lib/features/payment_entry/widgets/payment_form_sheet.dart` — form ghi lần trả
  - `lib/features/debt_entry/debt_entry_screen.dart` — màn ghi khoản nợ
  - `lib/features/debt_edit/debt_edit_screen.dart` — màn sửa khoản nợ
  - `test/features/payment_entry/` — test form trả nợ
- **Mô tả**: Tìm trong code 3 chỗ trên xem nút "Lưu" có cơ chế:
  1. Disable khi đang lưu (`isSaving` flag), HOẶC
  2. Debounce (chặn 2nd tap trong N ms), HOẶC
  3. Idempotency check (vd. kiểm tra duplicate theo `createdAt`)
  - **Nếu có**: ghi nhận kết quả vào file test report, không cần làm thêm.
  - **Nếu không có**: thêm 1 EC mới vào `BF-PAY-01` / `BF-DEBT-01` / `BF-DEBT-02`:
    > EC-XX — Double-tap trên nút Lưu: nút phải vô hiệu hoá ngay khi bắt đầu lưu, và chỉ bật lại sau khi lưu xong hoặc lỗi. Test bằng cách spam-tap — phải tạo đúng 1 bản ghi.
- **Tiêu chí xon** (testable):
  1. Đã đọc 3 file màn hình + các widget tương ứng
  2. Có kết luận rõ: CÓ debounce (cite dòng) / KHÔNG có
  3. Nếu KHÔNG: đã thêm EC mới vào file spec tương ứng + thêm 1 widget test cho spam-tap
- **Người xác nhận cuối**: Mobile
- **Ước lượng**: 30 phút đọc code + 30 phút viết EC + test nếu thiếu

**Kết quả thực tế (2026-08-29)**: Đã rà 5 màn hình ghi/sửa — tất cả đều có debounce đúng pattern `_saving` / `_busy`. Cite dòng cụ thể:

| Màn hình | Flag | onPressed bị disable | setState true | setState false (cuối/catch) |
|---|---|---|---|---|
| `payment_entry/payment_form_sheet.dart` | `_busy` (line 89) | line 410, 400 | line 200, 256 | line 220, 262, 266 |
| `debt_entry/debt_entry_screen.dart` | `_saving` (line 87) | line 341, 415 | line 234 | line 259 (trong `catch`) |
| `debt_edit/debt_edit_screen.dart` | `_saving` (line 83) | line 322, 418, 424 | line 202 | line 213 |
| `contacts/widgets/contact_form_sheet.dart` | `_saving` (line 43) | line 210, 201 | line 113 | line 139 |
| `settings/widgets/payee_account_sheet.dart` | `_saving` (line 43) | line 220, 227 | line 88 | line 112 |

Pattern chuẩn: `setState(() => _saving = true)` ở đầu hàm `_save` / `_submit`, `onPressed: _saving ? null : _save` cho nút Lưu, `setState(() => _saving = false)` trong `finally` hoặc `catch`. Có `try/catch` ở `debt_entry_screen.dart:235-260` đảm bảo `_saving = false` ngay cả khi exception xảy ra.

**Kết luận**: G-02 không phải bug. Nút Lưu bị disable ngay khi bắt đầu lưu, chỉ bật lại sau khi thành công hoặc lỗi. Không có EC mới cần thêm.

---

## [T-008] `P2` `[LUẬT]` Bổ sung đoạn về Export/Reminder vào privacy site

- **Finding gốc**: `F-012`
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `docs/privacy-site/index.html` — đã có đoạn "The app may also open your system file picker when you explicitly use Export/Import" nhưng chưa rõ về phiếu nhắc nợ và dữ liệu trong file xuất
  - `docs/business_specs/BF-EXP-01-xuat-du-lieu.md` BR-29 (bản xuất rời máy, do người dùng chủ động)
  - `docs/business_specs/BF-RMD-02-phieu-nhac-no.md` BR-27 (phiếu rời máy, có điều kiện)
- **Mô tả**: Thêm 1 đoạn ngắn (vi + en) vào privacy site, ngay sau mục "Sharing reminders" hoặc mục "Data you choose to leave the device" — nội dung:
  > Files you export and reminders you send are done **by you** through your phone's system apps. We never receive them, we never see them, and we don't keep any copy. Once you tap "Share", the recipient, the channel (chat/email/...), and the file contents are entirely between you and your phone.
- **Tiêu chí xon** (testable):
  1. File `docs/privacy-site/index.html` có thêm đoạn, không phá cấu trúc CSS
  2. Có cả vi-VN và en-US
  3. Không thêm request mạng nào (kiểm tra bằng cách mở file — không có `<link>` / `<script>` external)
- **Người xác nhận cuối**: — (tự làm)
- **Ước lượng**: 15-20 phút

---

## [T-009] `P2` `[POLICY]` Tạo `docs/permissions-manifest.md`

- **Finding gốc**: `F-013`
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `docs/build-sideload.md` — đã có bảng 3 permission (POST_NOTIFICATIONS, VIBRATE, DYNAMIC_RECEIVER_NOT_EXPORTED)
  - **Chưa có**: file riêng tổng hợp
- **Mô tả**: Tạo `docs/permissions-manifest.md` với format:
  ```markdown
  # Permissions — đối chiếu Manifest vs spec
  
  Danh sách permission tại thời điểm [ngày]. Mỗi permission: lý do, BF-* yêu cầu, có bị Google Play hạn chế không.
  
  | Permission | Ai khai (app/dep) | BF-* yêu cầu | Lý do | Bị hạn chế? |
  |---|---|---|---|---|
  | POST_NOTIFICATIONS | App | BF-RMD-01 | Thông báo nhắc hạn | Không |
  | VIBRATE | flutter_local_notifications | BF-RMD-01 | Rung khi thông báo | Không (normal permission) |
  | ...DYNAMIC_RECEIVER_NOT_EXPORTED | AndroidX | (system) | Self-permission | Không |
  
  ## Cập nhật
  Khi thêm dependency hoặc feature: chạy lại `aapt2 dump badging`, đối chiếu với bảng này, thêm dòng mới + commit riêng.
  ```
- **Tiêu chí xon** (testable):
  1. File mới tồn tại, có bảng đầy đủ 3 permission hiện tại
  2. Có hướng dẫn "cách cập nhật" (giống pattern `play-store-assets/README.md`)
  3. Người mới có thể dùng file này để check permission khi review PR
- **Người xác nhận cuối**: Mobile
- **Ước lượng**: 1 giờ

---

## [T-010] `P2` `[CHÍNH SÁCH]` Cập nhật README của `play-store-listing` (URL privacy)

- **Finding gốc**: F-002 liên quan + checklist §2 của báo cáo
- **Phụ thuộc**: T-002 (cùng về privacy)
- **Vị trí trong repo**:
  - `docs/play-store-listing/README.md` — bảng "Một file cho mỗi version" ghi `privacy-policy.md` có trạng thái `🟡 Nội dung xong, chưa có URL host`
  - `docs/play-store-listing/privacy-policy.md` — không check nội dung chi tiết
  - `docs/release-checklist.md` A4 — URL đã có: `https://so-ghi-no-lyart.vercel.app`
- **Mô tả**: Cập nhật `docs/play-store-listing/README.md` đổi trạng thái `privacy-policy.md` từ `🟡` sang `🟢 Đã deploy ... [URL]`. Đồng thời kiểm tra nội dung `privacy-policy.md` khớp `privacy-site/index.html` (cả hai là nguồn sự thật khác nhau? nếu có khác biệt, chốt nguồn nào).
- **Tiêu chí xon** (testable):
  1. `docs/play-store-listing/README.md` bảng "Một file cho mỗi version" đã đổi trạng thái + có URL
  2. Nếu `privacy-policy.md` (trong `play-store-listing/`) khác `privacy-site/index.html`, đã chốt nguồn sự thật duy nhất trong `CLAUDE.md` (đã ghi rồi — `privacy-site/index.html`)
- **Người xác nhận cuối**: — (tự làm)
- **Ước lượng**: 15 phút

---

# Phase 3 — Thiết kế/ADR cho tính năng tương lai

> Mục tiêu: chuẩn bị cho v2.0/v2.1 mà không cần dev thêm gì. 4 task. Mỗi task là 1 ADR/decision doc.

---

## [T-011] `P2` `[CHÍNH SÁCH]` ADR cho `BF-DEBT-04` (lãi suất)

- **Finding gốc**: `F-005`
- **Phụ thuộc**: T-003 (ranh giới tài chính) nên làm trước
- **Vị trí trong repo**:
  - `docs/roadmap_version.md` mục v2.0+ — đã ghi "Lãi suất cần lịch tính, ngày chốt, quy tắc làm tròn — một mô hình riêng"
  - `docs/domain_model.md` — đã ghi "**Lãi suất**. Sinh lãi cần lịch tính, ngày chốt, cách làm tròn — một mô hình riêng, không phải một cột thêm vào `Debt`"
  - Stakeholder đã chốt "có, mặc định 0"
- **Mô tả**: Tạo `docs/adr/0005-interest-model.md`. Nội dung trả lời 4 câu:
  1. Lãi nhập gốc (compound) hay không? (BR ngầm định theo BLDS 2015 Điều 468: KHÔNG nhập gốc)
  2. Làm tròn: int đồng, theo BR-01 (không `~/`, không `double`)
  3. Trần lãi: cấu hình được không, hay cứng theo BLDS Điều 468?
  4. Ngày bắt đầu tính: từ `date` của khoản nợ, hay từ `dueDate`, hay cấu hình?
  Cũng định nghĩa BR mới (BR-42+) cho luật lãi.
- **Tiêu chí xon** (testable):
  1. File ADR tồn tại, format chuẩn (Bối cảnh / Quyết định / Lý do / Hệ quả)
  2. Có BR mới trong `BR-registry.md` (nếu cần)
  3. Khi tới lượt implement, chỉ cần đọc ADR này + `BF-DEBT-04` (chưa viết) là đủ
- **Người xác nhận cuối**: Chủ dự án + Pháp chế (khi đến lượt implement)
- **Ước lượng**: 2-3 giờ

---

## [T-012] `P2` `[CHÍNH SÁCH]` ADR cho `BF-EXP-03` (ảnh chứng từ)

- **Finding gốc**: roadmap_version.md v2.0+ đề cập
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `docs/roadmap_version.md` mục v2.0+ — ghi "Ảnh chứng từ đưa file nhị phân vào bài toán sao lưu, tức là đổi luôn phạm vi `BF-EXP-01`"
  - `docs/feature-status.md` — `BF-EXP-03` chưa có
- **Mô tả**: Tạo `docs/adr/0007-debt-photo-evidence.md`. Trả lời:
  1. Ảnh lưu ở đâu (sqflite BLOB / file path trong app sandbox / cả hai)?
  2. Backup strategy: file ảnh có đi cùng BF-EXP-01 không? Nén trước?
  3. Hiệu năng: gallery ảnh có virtual list không?
  4. Pháp lý: ảnh có phải "personal data of third party" không (F-008)?
- **Tiêu chí xon** (testable):
  1. File ADR tồn tại
  2. Có câu trả lời rõ cho 4 câu trên
  3. Khi tới lượt, không cần quyết lại từ đầu
- **Người xác nhận cuối**: Chủ dự án + Pháp chế
- **Ước lượng**: 2 giờ

---

## [T-013] `P2` `[CHÍNH SÁCH]` ADR cho `BF-OVW-04` (nhiều sổ)

- **Finding gốc**: roadmap_version.md v2.0+ đề cập + F-011 (archive) liên quan
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `docs/roadmap_version.md` mục v2.0+ — ghi "Nhiều sổ đổi mọi truy vấn và mọi con số tổng trong app"
  - `docs/feature-status.md` — `BF-OVW-04` đã đặt mã nhưng chưa có file
- **Mô tả**: Tạo `docs/adr/0008-multiple-books.md`. Trả lời:
  1. Phạm vi "sổ" là gì? (cửa hàng / tiểu thương / cá nhân / dự án)
  2. Có yêu cầu tách user không (multi-tenant local)? (F-001/F-008 liên quan)
  3. Migration từ "1 sổ" → "nhiều sổ": đối với user đã có sổ cũ
  4. Tổng hợp toàn-sổ (Tổng quan hiện tại = Σ toàn bộ): với nhiều sổ thì sao?
- **Tiêu chí xon** (testable):
  1. File ADR tồn tại
  2. 4 câu trả lời rõ
- **Người xác nhận cuối**: Chủ dự án
- **Ước lượng**: 2 giờ

---

## [T-014] `P1` `[CHÍNH SÁCH]` Cập nhật Cài đặt: "Mỗi file xuất là 1 snapshot"

- **Finding gốc**: `F-009`
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - `docs/business_specs/BF-SET-01-cai-dat-co-ban.md` — hiện có dòng "mất máy là mất sổ" nhưng chưa nói về audit trail qua file xuất
  - `lib/features/settings/` — màn Cài đặt (chưa đọc chi tiết)
  - `lib/features/backup/backup_section.dart` — mục Xuất/Nhập
- **Mô tả**: Thêm 1 dòng ngắn vào màn Cài đặt (phần "Thông tin về app" hoặc phần "Dữ liệu") — nội dung kiểu:
  > Mỗi lần bạn xuất sổ ra file, đó là một bản sao tại thời điểm đó. Giữ lại các file xuất trước là cách duy nhất để xem lại lịch sử sửa sổ — app không lưu log các lần sửa.
- **Tiêu chí xon** (testable):
  1. Màn Cài đặt có dòng mới (đọc trên UI thật hoặc widget test)
  2. Câu chữ không khẳng định quá mức (không nói "đây là audit trail pháp lý")
- **Người xác nhận cuối**: Chủ dự án
- **Ước lượng**: 30 phút chỉnh sửa + test

---

# Phase 4 — Nghiên cứu + cập nhật tài liệu xuyên suốt

> Mục tiêu: cải thiện tốc độ debug + onboarding, không chặn gì. 4 task. Có thể làm bất kỳ lúc nào.

---

## [T-015] `P2` `[CHÍNH SÁCH]` Tạo `docs/edge-cases-cross-cutting.md`

- **Finding gốc**: `F-007`
- **Phụ thuộc**: không
- **Vị trí trong repo**:
  - **Chưa có**: file tổng hợp edge case
  - Các edge case đang rải rác trong `BF-RMD-01` EC-09, `BF-DEBT-03` EC-08, `BF-OVW-03` EC-09, `BF-RMD-02` EC-01, BF-SET-03 EC-01
- **Mô tả**: Tạo `docs/edge-cases-cross-cutting.md` với 8-10 câu chuyện dạng bảng:

  | Câu chuyện | App sẽ làm gì | Cite BR/EC | Đã test? |
  |---|---|---|---|
  | Ghi nợ lúc 23:58, mở app lúc 00:30 hôm sau | Badge "sắp tới hạn" cập nhật ngay vì giữ theo ngày 23:58 | `BF-DEBT-03` EC-08 + `currentDateProvider` | Có (T9 specs/overview) |
  | Đổi giờ máy về 3 ngày trước, ghi nợ | `Debt.date` có thể là ngày ảo | **CHƯA CÓ RULE** (X-09) | Chưa |
  | User sống ở Nhật, ghi nợ tại Việt Nam | Mọi ngày theo giờ máy đang dùng | (general) | (n/a) |
  | ... | ... | ... | ... |

  Mục đích: khi có bug "edge case X", developer mở file này → biết app *đã định* cư xử thế nào.
- **Tiêu chí xon** (testable):
  1. File tồn tại, có ≥8 câu chuyện
  2. Có cột "Đã test?" — nếu "Chưa" thì đánh dấu để làm test sau
  3. Có cột "Cite BR/EC" — mỗi câu chuyện có tham chiếu cụ thể
- **Người xác nhận cuối**: Mobile (verify hành vi thật trong code)
- **Ước lượng**: 2-3 giờ

---

## [T-016] `P2` `[CHÍNH SÁCH]` Quyết định xử lý X-09 (đổi giờ máy về quá khứ)

- **Finding gốc**: `F-007` + G-13 + X-09
- **Phụ thuộc**: T-015 (cùng về edge case liên quan đến thời gian)
- **Vị trí trong repo**:
  - `BF-RMD-01` EC-09 đã có rule cho thông báo nhắc hạn
  - `BF-DEBT-01` chỉ ghi "ngày phát sinh lấy theo giờ máy, có thể là quá khứ" — không phân biệt "quá khứ do ghi bù sổ cũ" vs "quá khứ do cố ý/nhầm đổi giờ"
- **Mô tả**: Chốt 1 trong 3:
  - **Hướng A** (khuyến nghị): Không can thiệp — ghi nhận "giới hạn local-only". Thêm 1 câu vào Cài đặt: "App dùng giờ máy của bạn. Nếu bạn đổi giờ máy, ngày phát sinh có thể là ngày bạn không mong đợi."
  - **Hướng B**: Cảnh báo trong `BF-DEBT-01` EC mới: "Nếu `DateTime.now()` lệch quá X ngày so với lần mở app trước → hỏi user 'Có đang ở thời điểm lạ không?'"
  - **Hướng C**: Không thay đổi — chấp nhận rủi ro, chỉ ghi trong `docs/edge-cases-cross-cutting.md` (T-015)
- **Tiêu chí xon** (testable):
  1. Stakeholder đã chốt hướng
  2. Nếu A: câu cảnh báo đã thêm vào Cài đặt
  3. Nếu B: EC mới trong `BF-DEBT-01` + widget test
  4. Nếu C: edge case đã ghi trong T-015
- **Người xác nhận cuối**: Chủ dự án + Mobile
- **Ước lượng**: 30 phút quyết + (A: 30 phút; B: 4 giờ; C: 0 phút — T-015 đã cover)

---

## [T-017] `P3` `[CHÍNH SÁCH]` Thiết kế state "archive" cho Contact (F-011)

- **Finding gốc**: `F-011`
- **Phụ thuộc**: không (chờ nhu cầu thật)
- **Vị trí trong repo**:
  - `docs/business_specs/BF-CT-01-quan-ly-doi-tac.md` — không có state "ẩn"
  - `docs/feature-status.md` — không có `BF-CT-03`
- **Mô tả**: Khi nào sổ phình nhiều (>100 contact đã sạch nợ), quyết 1 trong 2:
  - **Hướng A**: Không làm — chấp nhận UX hiện tại (search/lọc đủ dùng)
  - **Hướng B**: Thêm `BF-CT-03 — Lưu trữ đối tác`: state `archived` cho contact, ẩn khỏi Tổng quan + danh sách mặc định, có bộ lọc "đã lưu trữ". Migration DB cần `ON DELETE CASCADE` không đổi, chỉ thêm cột `archived_at INTEGER`.
- **Tiêu chí xon** (testable):
  1. Chốt hướng (A hoặc B)
  2. Nếu B: file `BF-CT-03-*.md` mới trong `business_specs/`, có 10 mục chuẩn + cite BR
- **Người xác nhận cuối**: Chủ dự án
- **Ước lượng**: A: 5 phút ghi nhận. B: 3-4 giờ

---

## [T-018] `P2` `[CHÍNH SÁCH]` Thêm KPI số giây cho luồng ghi nợ (F-010)

- **Finding gốc**: `F-010`
- **Phụ thuộc**: T-001 nếu chọn Hướng A (liên quan đến BF-DEBT-01)
- **Vị trí trong repo**:
  - `docs/business_specs/BF-DEBT-01-ghi-khoan-no.md` mục 1 (Business Goal) — đã ghi "vài giây" nhưng không có con số
- **Mô tả**: Chốt 1 trong 2:
  - **Hướng A**: Thêm con số cụ thể vào `BF-DEBT-01` mục 10 (Điểm cần chốt): "Ghi 1 khoản cho khách cũ ≤ 5 chạm, ≤ 10 giây từ lúc mở form"
  - **Hướng B**: Không đặt KPI cứng — chỉ giữ "vài giây" mơ hồ
- **Tiêu chí xon** (testable):
  1. Chốt hướng (A hoặc B)
  2. Nếu A: con số trong spec + 1 widget test đo thời gian
- **Người xác nhận cuối**: Chủ dự án + Mobile
- **Ước lượng**: A: 1 giờ. B: 5 phút

---

# Tổng kết

## Bảng tổng hợp

| ID | Mức | Loại | Finding | Phase | Trạng thái |
|---|---|---|---|---|---|
| T-001 | P0 | CHÍNH SÁCH | F-001 | 1 | [x] 2026-09-05 — **hướng A**: `AF-03` đã code + test, `BF-OVW-02` → ✅, vào `1.1.0+3` |
| T-002 | P2 | LUẬT | F-002 | 1 | [x] 2026-08-29 — ADR-0003 có mục bổ sung |
| T-003 | P1 | POLICY | F-003 | 1 | [x] 2026-09-05 — `docs/adr/0004-financial-features-scope.md` (Accepted, tổng hợp A6) |
| T-004 | P1 | CHÍNH SÁCH | F-004 | 1 | [x] 2026-09-05 — **hướng A: bỏ `BF-CT-02`**, đánh ❌ ở README + roadmap + 4 chỗ dẫn chiếu |
| T-005 | P1 | LUẬT | F-008 | 1 | [x] 2026-09-05 — **hướng B**: `docs/adr/0006-third-party-personal-data.md` (**Proposed**, 3 điểm ⚖️ chờ pháp chế) |
| T-006 | P2 | CHÍNH SÁCH | F-006 | 2 | [x] 2026-08-29 — `specs/README.md` có mục "Tại sao chỉ 8/15" |
| T-007 | P2 | CHÍNH SÁCH | G-02 | 2 | [x] 2026-08-29 — CÓ debounce ở 5 màn, không phải bug (kết quả ghi trong task) |
| T-008 | P2 | LUẬT | F-012 | 2 | [x] 2026-08-29 — privacy site rev 2, vi + en |
| T-009 | P2 | POLICY | F-013 | 2 | [x] 2026-08-29 — `docs/permissions-manifest.md` |
| T-010 | P2 | CHÍNH SÁCH | F-002 (phụ) | 2 | [x] 2026-08-29 — README listing 🟢 + URL; `privacy-policy.md` là con trỏ |
| T-011 | P2 | CHÍNH SÁCH | F-005 | 3 | [x] 2026-09-05 — `docs/adr/0005-interest-model.md` (**Proposed**: lãi đơn, int bp×10, làm tròn xuống, cảnh báo trần 20%, bảng riêng) |
| T-012 | P2 | CHÍNH SÁCH | BF-EXP-03 | 3 | [x] 2026-09-05 — `docs/adr/0007-debt-photo-evidence.md` (**Proposed**) |
| T-013 | P2 | CHÍNH SÁCH | BF-OVW-04 | 3 | [x] 2026-09-05 — `docs/adr/0008-multiple-books.md` (**Proposed**, kiểu A, từ chối multi-user) |
| T-014 | P1 | CHÍNH SÁCH | F-009 | 3 | [x] 2026-09-05 — câu "bản chụp" dưới nút Xuất + test + `BF-EXP-01` EC-07; vào `1.1.0+3` |
| T-015 | P2 | CHÍNH SÁCH | F-007 | 4 | [x] 2026-09-05 — `docs/edge-cases-cross-cutting.md`, 41 câu chuyện, 5 nhóm, cột "Đã test?" |
| T-016 | P2 | CHÍNH SÁCH | G-13/X-09 | 4 | [x] 2026-09-05 — **hướng C**: ghi ở A12 của edge-cases doc, lý do không thể phân biệt với "ghi bù" |
| T-017 | P3 | CHÍNH SÁCH | F-011 | 4 | [x] 2026-09-05 — **hướng A: không làm**; ADR-0008 ghi rõ archive ≠ nhiều sổ, làm khi có người dùng hỏi |
| T-018 | P2 | CHÍNH SÁCH | F-010 | 4 | [x] 2026-09-05 — **hướng A**: KPI ≤ 5 chạm ở `BF-DEBT-01` mục 10, test 3 chạm từ sổ đối tác |
| **T-019** | **P0** | CHÍNH SÁCH | *(mới, ngoài review)* | 1 | [x] 2026-09-05 — `BF-DEBT-02` ✅ nhưng **không có đường vào** từ 2026-08-22; đã nối nút *Sửa khoản nợ* + test; vào `1.1.0+3` |

## Kết quả xử lý — 2026-09-05

Chủ dự án yêu cầu "làm toàn bộ, đưa vào bản release kế tiếp, test trên máy ảo".
Các quyết định A/B/C được chốt theo **hướng khuyến nghị của báo cáo**; chỗ nào
là quyết định thật của chủ dự án thì ADR để **Proposed** để chuyển Accepted sau.

**Code (vào `1.1.0+3`, 711 → 724 test, `dart analyze` sạch):**

- `AF-03` — FAB *Ghi nợ* + nút trong trạng thái rỗng ở sổ đối tác, form mở với
  đối tác chọn sẵn. 9 widget test mới. Đã bấm thật trên emulator: 3 chạm, số dư
  đổi ngay.
- **T-019 (phát hiện khi bấm thử)**: `DebtEditScreen` không có caller nào trong
  `lib/` — sửa/xoá khoản nợ **vô hình** từ 2026-08-22 dù ✅. Nối nút *Sửa khoản
  nợ* trên chi tiết khoản nợ, 4 test. Đã bấm thật: sửa → xoá → hai màn tự thoát,
  số dư đúng.
- Cài đặt: câu "bản chụp" dưới nút xuất, 1 test.

**Tài liệu:** 5 ADR mới (0004 Accepted; 0005–0008 Proposed), `edge-cases-cross-
cutting.md`, `BF-CT-02` ❌, `BF-DEBT-01` mục 10, `CLAUDE.md` cập nhật danh mục
docs + trạng thái, release notes `v1.1.0.md` (415/469 ký tự), kế hoạch nhịp phát
hành gộp `AF-03` vào `1.1.0+3` (ô ngày 7–9 để trống cho phản hồi tester).

**Chưa làm / cần người:**

- ⚖️ Pháp chế: 3 điểm trong ADR-0006 (vai trò người phát hành, miễn trừ cá
  nhân/hộ gia đình, căn cứ xử lý), 1 điểm ADR-0005 (Điều 468 khi tới lượt).
- Chủ dự án: chuyển 4 ADR Proposed → Accepted, hoặc sửa câu trả lời.
- Privacy site: đoạn "Dữ liệu của người khác trong sổ của bạn" **đề xuất trong
  ADR-0006, chưa deploy** — chờ duyệt câu chữ.
- Upload `1.1.0+3`: **chỉ sau khi có ≥ 1 phản hồi thật của tester** (xem
  `play-production-application.md`).

## Theo mức ưu tiên

- **P0** (1): T-001
- **P1** (4): T-003, T-004, T-005, T-014
- **P2** (12): T-002, T-006, T-007, T-008, T-009, T-010, T-011, T-012, T-013, T-015, T-016, T-018
- **P3** (1): T-017

## Phụ thuộc đã biết

```
T-001 (P0)  ──┬── không cần
              ├── có thể làm song song
T-002  ──────┤
T-003  ──────┤
T-004  ──────┤
T-005  ──────┘

T-011 (Phase 3) cần T-003 (Phase 1) — cùng về ranh giới tài chính
T-016 (Phase 4) cần T-015 (Phase 4) — cùng về edge case thời gian
T-010 (Phase 2) cần T-002 (Phase 1) — cùng về privacy
```

## Câu hỏi đang chờ stakeholder (chặn nhiều task cùng lúc)

Xem §10 của `review-specs-so-ghi-no-20260829.md` — gồm 14 câu hỏi. Trong đó các câu chặn task này:

| Câu (trong báo cáo) | Task bị chặn |
|---|---|
| Câu 1 (chốt BF-OVW-02) | T-001 |
| Câu 2 (làm/bỏ BF-CT-02) | T-004 |
| Câu 3 (BF-DEBT-04 ADR) | T-011 |
| Câu 4 (sửa ADR-0003) | T-002 |
| Câu 5 (audit trail thật?) | T-014 |
| Câu 6 (KPI số giây) | T-018 |
| Câu 7-10 (pháp chế) | T-005, T-011, T-014 (liên quan) |

---

# Phụ lục — Lệnh nhanh

```bash
# Phase 1 — chạy sau khi stakeholder trả lời câu 1-10
# T-001: nếu chọn Hướng A → mở specs/contact_ledger_af03/
# T-002: edit docs/adr/0003-offline-only.md
# T-003: tạo docs/adr/0004-financial-features-scope.md
# T-004: edit docs/business_specs/README.md (xoá/bỏ BF-CT-02)
# T-005: tạo docs/adr/0006-third-party-personal-data.md (sau khi pháp chế review)

# Phase 2 — chạy bất kỳ lúc nào
# T-006: edit specs/README.md
# T-007: grep "isSaving\|debounce\|inProgress" trong 3 màn hình
# T-008: edit docs/privacy-site/index.html
# T-009: tạo docs/permissions-manifest.md
# T-010: edit docs/play-store-listing/README.md

# Phase 3 — khi cần
# T-011..T-014: tạo ADR hoặc edit Cài đặt

# Phase 4 — bất kỳ lúc nào
# T-015..T-018
```

---

**Cập nhật cuối**: 2026-08-29 · **Tác giả**: Senior BA review (cùng ngày với báo cáo) · **Lần review tiếp theo**: sau khi T-001..T-005 xong, hoặc khi có feature mới (`BF-DEBT-04`, `BF-EXP-03`, `BF-OVW-04`).
