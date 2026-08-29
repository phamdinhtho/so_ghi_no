# Chính sách quyền riêng tư — con trỏ

✅ **Đã có URL công khai:** <https://so-ghi-no-lyart.vercel.app>
(deploy 2026-08-29 — đã kiểm: mở được, không cần đăng nhập, đủ vi + en.)

## Nội dung nằm ở đâu

**Nguồn sự thật duy nhất là [`../privacy-site/index.html`](../privacy-site/index.html)**
— không phải file này.

File này trước đây giữ **bản thứ hai** của cùng một văn bản, viết bằng
Markdown. Đã bỏ nội dung đó đi thay vì giữ song song, vì hai bản của cùng một
văn bản pháp lý sẽ trôi khỏi nhau — và bản người dùng (và Google) thật sự đọc
là bản HTML. Giữ bản `.md` "cho dễ đọc trong repo" là đúng kiểu đánh đổi tạo ra
một tài liệu sai mà không ai biết.

Đây cũng là lỗi mà `tokens.md` của design skill đã cảnh báo về chính nó: không
có gì tự đồng bộ hai chỗ, nên đừng tạo ra chỗ thứ hai.

## Sửa nội dung chính sách

1. Sửa [`../privacy-site/index.html`](../privacy-site/index.html).
2. Đổi **cả hai** ngày ở dòng *Cập nhật lần cuối / Last updated*.
3. Deploy lại — xem [`../privacy-site/README.md`](../privacy-site/README.md).
4. Nếu thay đổi liên quan tới dữ liệu hoặc quyền: cập nhật **Data safety form**
   trên Play Console **trước khi** upload bản build kế tiếp
   ([../release-checklist.md](../release-checklist.md) Phần B bước 7).

🔴 **Mỗi câu trong trang phải đúng với code.** Thêm bất kỳ thứ gì chạm mạng,
analytics, hay crash reporting là phải sửa trang **trước**. Một import mạng
trong diff là **thay đổi kiến trúc** (`CLAUDE.md`), và đây là một trong những
lý do.
