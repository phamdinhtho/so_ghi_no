# ADR-0007 — Ảnh chứng từ kèm khoản nợ (`BF-EXP-03`): file trong sandbox, đi cùng bản xuất

- **Ngày**: 2026-09-05
- **Trạng thái**: **Proposed** — viết trước cho v2.0+. Bốn câu ở "Quyết định" có
  câu trả lời đề xuất; chủ dự án chốt rồi đổi sang Accepted. Câu 4 cần pháp chế
  rà cùng lúc với [0006-third-party-personal-data.md](0006-third-party-personal-data.md).
- **Nguồn**: `roadmap_version.md` v2.0+ — *"Ảnh chứng từ đưa file nhị phân vào
  bài toán sao lưu, tức là đổi luôn phạm vi `BF-EXP-01`"*; task T-012 từ review
  2026-08-29.

## Bối cảnh

Một khoản nợ ngoài đời thường có bằng chứng: ảnh tờ giấy viết tay, ảnh chuyển
khoản, ảnh hàng đã giao. Người dùng muốn kẹp nó vào khoản nợ để khi cãi nhau có
cái mà mở ra. Đây là tính năng "một nút chụp ảnh" nhìn từ UI, nhưng là ba việc
nhìn từ dữ liệu:

1. App hiện **chỉ có dữ liệu văn bản và số**, tất cả trong một file sqflite.
   Sao lưu (`BF-EXP-01`) là một file JSON vì thế. Ảnh phá giả định đó.
2. `BR-24`: mất máy là mất sổ, nên **phải có đường xuất**. Nếu ảnh không đi
   cùng bản xuất, người dùng đổi máy sẽ có sổ mà không có bằng chứng — đúng lúc
   cần nhất.
3. Ảnh là dữ liệu cá nhân **nhạy hơn tên**: có thể là CCCD, chữ ký, mặt người
   thứ ba (ADR-0006).

## Quyết định

### Q1 — Ảnh lưu ở đâu? → **File trong sandbox của app, DB chỉ giữ tên file + hash.**

- Thư mục `<app documents>/evidence/`, tên file = `sha256` của nội dung + đuôi.
  Bảng mới `attachments` (`id`, `debt_id` REFERENCES debts **ON DELETE
  CASCADE**, `file_name`, `sha256`, `byte_size INTEGER`, `created_at`).
- **Không** BLOB trong sqflite: một sổ 300 khoản × 2 ảnh × 1 MB là 600 MB trong
  một file DB, mọi `SELECT * FROM debts JOIN ...` chậm đi, và sqflite đọc cả
  bảng vào bộ nhớ theo cách `state.md` đã mô tả.
- **Không** lưu ở thư mục người dùng thấy (Pictures/Download): app không xin
  quyền lưu trữ (`permissions-manifest.md`), và ảnh nằm ngoài sandbox là ảnh
  **không xoá theo cascade** — vi phạm ADR-0006 mục 3.
- Xoá khoản nợ / xoá đối tác → xoá dòng `attachments` theo cascade **và** xoá
  file; hai bước, bước file có thể thất bại → chạy dọn rác mồ côi khi mở app
  (so danh sách file với bảng). Hash trong DB là để phát hiện file hỏng/thiếu
  và hiện *"ảnh không còn"* thay vì crash.
- **Nén khi nhập**: resize về cạnh dài ≤ 1600 px, JPEG ~80. Bằng chứng cần đọc
  được chữ trên tờ giấy, không cần in poster. Không giữ bản gốc.

### Q2 — Sao lưu: ảnh có đi cùng `BF-EXP-01` không? → **Có, bắt buộc, trong một file ZIP.**

- Bản xuất đổi từ `.json` sang `.zip` chứa `book.json` (định dạng hiện tại, bump
  `backupFormatVersion`) + thư mục `evidence/`. Một file, một lần chia sẻ, đúng
  `BR-29` (cả sổ, cho chính mình) và `BR-31` (một đường xuất).
- Bản app **cũ** mở `.zip` → từ chối theo `BF-EXP-02` EC-01/EC-03 với câu
  *"cần cập nhật app"* — đúng thiết kế hiện có.
- Bản app **mới** mở `.json` cũ → nhận bình thường, không ảnh. Tương thích lùi
  là bắt buộc: người dùng có file xuất từ v1.x không được thành người mất sổ.
- `BF-EXP-02` (nhập, ghi đè): file ZIP thiếu ảnh mà `book.json` có tham chiếu
  → nhập **vẫn được**, đánh dấu ảnh thiếu; **không** từ chối cả file vì một ảnh
  hỏng — khác với `BR-32` cho dữ liệu tiền, vì ảnh không phải tiền và mất ảnh
  không làm sai số dư. Đây là ngoại lệ có phạm vi, viết vào file `BF-EXP-03`.
- `EC-04` "sổ rất lớn" của `BF-EXP-01` trở nên thật: ZIP vài trăm MB. Dựng file
  trong `Isolate`, có thanh tiến độ, và hiện dung lượng **trước khi** chia sẻ.

### Q3 — Hiệu năng gallery? → **Không có gallery. Ảnh chỉ hiện trong chi tiết một khoản.**

- Giới hạn **≤ 5 ảnh / khoản**. Không có màn "tất cả ảnh trong sổ" — không có
  use case (bằng chứng gắn với một khoản, không ai duyệt bằng chứng như album).
  Không có gallery thì không có câu hỏi virtual list.
- Thumbnail sinh lúc nhập (cạnh 256 px, cùng thư mục, hậu tố `.thumb`), chi tiết
  khoản chỉ tải thumbnail; ảnh đầy đủ tải khi bấm.
- Danh sách khoản nợ (`BF-OVW-02`) **không** hiện ảnh, chỉ một icon kẹp giấy +
  số lượng. Danh sách đó đang được tối ưu để cuộn nhanh với vài trăm dòng
  (`amount_line_layout_test`); thêm ảnh vào mỗi dòng là đổi ngân sách hiệu năng
  của một màn hình khác.

### Q4 — Pháp lý: ảnh có phải dữ liệu cá nhân của bên thứ ba không? → **Có, và nhạy hơn phần còn lại.**

- Áp dụng toàn bộ ADR-0006: người phát hành không có vai trò (ảnh không rời
  máy trừ khi người dùng xuất); người dùng quyết định; xoá đối tác xoá trọn
  **kể cả file** (Q1).
- App **không** OCR, không nhận diện mặt, không đọc nội dung ảnh — không có
  dependency ML nào. Ảnh là byte mờ với app. Viết ra để không ai "tiện tay"
  thêm text recognition.
- Phiếu nhắc nợ (`BF-RMD-02`, `BR-27`) **không bao giờ** kèm ảnh chứng từ. Phiếu
  là để nhắc, không phải để đe. Một phiếu kèm ảnh CCCD của người nợ gửi qua Zalo
  là chuyện ADR-0004 hàng 7 và NĐ 13/2023 cùng cấm theo hai cách.
- ⚖️ Pháp chế: chụp ảnh CCCD của người nợ để "làm tin" là thực tế phổ biến ở
  tiệm tạp hoá; app có nên **cảnh báo** khi nhập ảnh (câu ngắn: *"Ảnh giấy tờ
  của người khác là dữ liệu cá nhân của họ; chỉ giữ khi thật cần và xoá khi họ
  yêu cầu"*) hay việc đó là làm màu? Đề xuất: **có, một lần, không lặp lại**.

## Lý do

1. **Sandbox + cascade** là cách duy nhất để "xoá là xoá thật" (ADR-0006) còn
   đúng khi có file nhị phân.
2. **ZIP một file** giữ `BR-29`/`BR-31` nguyên: vẫn một đường xuất, một file,
   một lần chia sẻ. Hai file (json + zip ảnh) là mời người dùng giữ một mà quên
   một.
3. **Không gallery, ≤ 5 ảnh, nén** là ba giới hạn cố tình để tính năng này
   không biến app thành trình quản lý ảnh — cùng loại kỷ luật với `BR-37`
   (7 ngày, không cấu hình).

## Hệ quả

- `BF-EXP-01`, `BF-EXP-02` đổi phạm vi (định dạng file). Cả hai phải mở lại và
  thêm AC; `BR-32` có ngoại lệ ảnh (Q2). Đây là lý do nó ở v2.0+.
- Dependency mới: đọc/resize ảnh (`image` hoặc tương tự), ZIP (`archive`),
  chọn ảnh (`image_picker` — **kéo quyền camera** nếu cho chụp trực tiếp; nếu
  chỉ chọn từ thư viện thì trên Android 13+ không cần quyền). Đề xuất **chỉ
  chọn từ thư viện** ở bản đầu → không thêm quyền nào; chạy lại kiểm manifest
  theo `permissions-manifest.md`.
- Privacy site thêm một câu về ảnh (*"ảnh bạn kẹp vào khoản nợ nằm trong vùng
  riêng của app trên máy bạn, đi cùng file xuất, xoá theo khoản nợ"*). Sửa
  trang **trước** khi upload bản chứa tính năng.
- Data safety form **không đổi**: ảnh không rời máy về phía người phát hành.

## Liên quan

- [0006-third-party-personal-data.md](0006-third-party-personal-data.md) —
  mục 3, xoá trọn.
- [0003-offline-only.md](0003-offline-only.md) — không có kho ảnh trên mây, và
  không có lý do nào để có.
- `BF-EXP-01` mục 10 — *"Có mã hoá file không? Bản này không"*: câu đó phải hỏi
  lại khi file bắt đầu chứa ảnh giấy tờ.
