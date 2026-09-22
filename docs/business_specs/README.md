# Business specs — danh mục tính năng & hệ mã

Tầng **nghiệp vụ / BA**: mỗi tính năng là **1 file**, có **1 mã**, mô tả *làm cái
gì và vì sao*, không nhắc tên class/file/bảng nào. Đây là kiến thức lâu dài — nó
không đổi theo từng session làm việc.

Đừng nhầm với `specs/` ở root:

| | `docs/business_specs/` | `specs/<feature>/` |
|---|---|---|
| Cấp | Nghiệp vụ / BA | Implementation |
| Vòng đời | Lâu dài, ổn định | Theo session: requirements → design → tasks → implement |
| Đơn vị | 1 file = 1 tính năng nghiệp vụ (`BF-*`) | 1 folder = 1 lát cắt code (thường trùng `lib/features/<x>/`) |
| Nhắc code? | **Không** | Có — đường dẫn file, tên class, provider |
| Ai đọc trước | Khi hỏi "tính năng này để làm gì" | Khi hỏi "code nó ở đâu" |

Một `BF-*` có thể sinh ra **nhiều** `specs/<feature>/` (chia nhỏ để implement), và
một `specs/<feature>/` phải link về đúng một `BF-*`. `specs/*/requirements.md`
**không được chép lại** nội dung `BF-*` — link sang, rồi chỉ viết phần riêng của
lát cắt implementation đó.

## Hệ mã

```
BF-<NHÓM>-<NN>              một tính năng nghiệp vụ (= một file trong folder này)
   AF-<nn>                  luồng phụ hợp lệ, phạm vi trong file
   EC-<nn>                  tình huống biên / lỗi, phạm vi trong file
   AC-<NHÓM>-<NN>-<nn>      tiêu chí nghiệm thu, duy nhất toàn dự án
BR-<nn>                     luật nghiệp vụ, DÙNG CHUNG toàn dự án
```

`BR-<nn>` **không** thuộc file nào cả — nó nằm ở
[BR-registry.md](BR-registry.md). Lý do: luật nghiệp vụ ở app này xuyên tính năng
(vd. "tiền là số nguyên đồng" đúng ở mọi màn hình). Chép nó vào từng file là tạo
ra n bản có thể lệch nhau. Trong mục "Business Rules" của một `BF-*`, phát biểu
lại **một dòng** rồi dẫn mã — không copy nguyên văn.

`NHÓM`:

| NHÓM | Phạm vi |
|---|---|
| `CT` | Đối tác (contact) |
| `DEBT` | Khoản nợ |
| `PAY` | Trả nợ |
| `OVW` | Tổng quan, sổ nợ, tìm kiếm, báo cáo |
| `RMD` | Nhắc hạn |
| `EXP` | Xuất / nhập / sao lưu dữ liệu |
| `SET` | Cài đặt, bảo mật |

Mã **không bao giờ được dùng lại**. Một tính năng bị bỏ thì mã của nó chết theo,
đánh dấu `❌ đã bỏ` trong bảng dưới kèm một dòng lý do — đừng xoá dòng, vì mã đó
có thể đã bị dẫn chiếu ở chỗ khác.

## Danh mục

Trạng thái: `📄 có spec` = file trong folder này đã viết · `⬜ chưa có file` = đã
đặt mã và scope, **chưa** viết file · `✅ đã ship` = đã implement xong (đối chiếu
[../feature-status.md](../feature-status.md)).

### v1.0 — sổ nợ dùng được

| Mã | Tính năng | Trạng thái |
|---|---|---|
| [BF-CT-01](BF-CT-01-quan-ly-doi-tac.md) | Quản lý đối tác | ✅ đã ship |
| [BF-DEBT-01](BF-DEBT-01-ghi-khoan-no.md) | Ghi khoản nợ (hai chiều) | ✅ đã ship |
| [BF-DEBT-02](BF-DEBT-02-sua-xoa-khoan-no.md) | Sửa / xoá khoản nợ | ✅ đã ship |
| [BF-PAY-01](BF-PAY-01-ghi-lan-tra-no.md) | Ghi lần trả nợ | ✅ đã ship |
| [BF-OVW-01](BF-OVW-01-tong-quan-so-du.md) | Tổng quan số dư | ✅ đã ship |
| [BF-OVW-02](BF-OVW-02-so-no-theo-doi-tac.md) | Sổ nợ theo đối tác | ✅ đã ship |
| [BF-SET-01](BF-SET-01-cai-dat-co-ban.md) | Cài đặt cơ bản (giao diện, đơn vị tiền) | ✅ đã ship |

### v1.1

| Mã | Tính năng | Trạng thái |
|---|---|---|
| [BF-DEBT-03](BF-DEBT-03-canh-bao-han.md) | Cảnh báo hạn trả (sắp tới hạn, quá hạn) | ✅ đã ship |
| [BF-RMD-01](BF-RMD-01-thong-bao-nhac-han.md) | Nhắc hạn trả nợ (thông báo) | ✅ đã ship — bản đơn giản |
| [BF-RMD-02](BF-RMD-02-phieu-nhac-no.md) | Phiếu nhắc nợ có mã QR chuyển tiền | ✅ đã ship |
| [BF-SET-03](BF-SET-03-tai-khoan-nhan-tien.md) | Tài khoản nhận tiền của tôi | ✅ đã ship |
| [BF-OVW-03](BF-OVW-03-tim-kiem-loc.md) | Tìm kiếm & lọc sổ nợ | ✅ đã ship |

⚠️ `BF-RMD-01` và `BF-RMD-02` **khác tính năng**, cùng nhóm mã nên rất dễ
nhầm. `BF-RMD-01`: hệ thống nhắc **người dùng** (thông báo trên máy, cần quyền
thông báo). `BF-RMD-02`: người dùng nhắc **đối tác** (phiếu ảnh/PDF gửi đi,
**không** cần quyền thông báo). Làm cái nào trước cũng được.

### v1.2 — sao lưu (bắt buộc, không phải tính năng phụ)

| Mã | Tính năng | Trạng thái |
|---|---|---|
| [BF-EXP-01](BF-EXP-01-xuat-du-lieu.md) | Xuất toàn bộ sổ ra file | ✅ đã ship |
| [BF-EXP-02](BF-EXP-02-nhap-du-lieu.md) | Nhập lại sổ từ file sao lưu | ✅ đã ship |

⚠️ App offline không có đường sao lưu là app hứa sẽ làm mất dữ liệu — mất máy là
mất sổ, không có bản trên server nào để lấy lại. Xem
[../adr/0003-offline-only.md](../adr/0003-offline-only.md). Đây là lý do 2 mã này
là **bắt buộc** của v1.x, không phải "làm nếu còn thời gian".

### v1.3

| Mã | Tính năng | Trạng thái |
|---|---|---|
| `BF-SET-02` | Khoá ứng dụng (PIN / sinh trắc học) | ⬜ chưa có file |
| `BF-CT-02` | ~~Nhắc nợ qua gọi điện / SMS~~ | ❌ **đã bỏ** 2026-09-05 — khay chia sẻ của `BF-RMD-02` đã phủ mọi kênh; gọi/SMS tự động kéo theo quyền bị Play hạn chế, NĐ 91/2020 và dùng SĐT của bên thứ ba để *tác động* thay vì *ghi* (review `F-004`; [ADR-0004](../adr/0004-financial-features-scope.md) hàng 7; [ADR-0006](../adr/0006-third-party-personal-data.md)). Mã chết theo, không dùng lại |
| [BF-PAY-02](BF-PAY-02-tat-toan-nhieu-khoan-cung-luc.md) | Tất toán nhiều khoản cùng lúc | ✅ đã ship (app `1.1.0`) |
| [BF-PAY-03](BF-PAY-03-chia-mot-so-tien-cho-nhieu-khoan.md) | Chia một số tiền cho nhiều khoản | 📄 có spec — `specs/split_payment/` xong 3 gate, code **1/19** task (2026-09-15). Từ phản hồi tester #2 |
| [BF-OVW-05](BF-OVW-05-thu-gon-thu-da-xong.md) | Gọn sổ: thu gọn thứ đã xong | ✅ đã ship 2026-09-15 — phủ **11/11** `AC-*` (`specs/collapse_settled/`); đã upload trong app `1.2.0+4` 2026-09-15, chờ duyệt. Từ phản hồi tester #3 |
| [BF-DEBT-05](BF-DEBT-05-xoa-nhieu-khoan-da-xong.md) | Xoá nhiều khoản đã xong | ✅ đã ship (code) 2026-09-17 — phủ **18/18** `AC-*` (`specs/delete_settled/`); trong app **`1.3.0+5`** (build + đã upload Closed testing (Alpha) 2026-09-17). Tiếp nối câu hỏi tester #3 mà `BF-OVW-05` §10 để lại; mã `-04` đã giữ cho Lãi suất |

### v2.0+ — cần bàn lại mô hình trước khi làm

| Mã | Tính năng | Trạng thái |
|---|---|---|
| [BF-DEBT-04](BF-DEBT-04-lai-suat.md) | Lãi suất và phí (3 cách tính, lãi quá hạn, 3 loại phí) | 🟡 lát cắt 1 (lãi cơ bản, `specs/interest_core/`) và lát 2 (lãi nâng cao, `specs/interest_advanced/`) code xong 2026-09-21; lát 3–4 (phí/giải ngân · lịch trả) chưa làm. Kéo sớm từ yêu cầu tester; [ADR-0005](../adr/0005-interest-model.md) Accepted. Chưa upload trước khi rà Play/pháp chế (ADR-0004 hàng 4) |
| `BF-EXP-03` | Ảnh chứng từ kèm khoản nợ | ⬜ chưa có file |
| `BF-OVW-04` | Nhiều sổ độc lập | ⬜ chưa có file |

Cả 3 đang **cố tình nằm ngoài** mô hình dữ liệu hiện tại — xem "Cố tình KHÔNG có
trong mô hình" ở [../domain_model.md](../domain_model.md). Chúng không phải "thêm
một cột": mỗi cái cần bàn lại mô hình, nên khi tới lượt thì viết ADR trước, file
`BF-*` sau.

## Quy trình

1. Tính năng mới → thêm dòng vào bảng trên, đặt mã, trạng thái `⬜`.
2. Khi thực sự tới lượt làm → copy [_template.md](_template.md) thành
   `BF-<NHÓM>-<NN>-<ten-ngan>.md`, viết đủ 10 mục, đổi trạng thái `📄`.
3. Rồi mới `/spec-new <feature>` để sang tầng implementation.

**Đừng viết trước file `BF-*` cho tính năng chưa tới lượt.** Một file nghiệp vụ
viết 6 tháng trước khi code sẽ lệch với quyết định lúc code, và cái lệch đó âm
thầm — không có compiler nào báo. Đặt mã + một dòng scope trong bảng là đủ để
giữ chỗ.
