# Trang chính sách quyền riêng tư — deploy lên Vercel

[`index.html`](index.html) là **nguồn sự thật duy nhất** cho nội dung chính
sách quyền riêng tư. Trang tĩnh, không phụ thuộc gì, kéo-thả lên Vercel là chạy.

📌 Trước đây nội dung này nằm ở `../play-store-listing/privacy-policy.md`. Đã
**gộp về một file** thay vì giữ cả hai: hai bản của cùng một văn bản pháp lý sẽ
trôi khỏi nhau, và bản người dùng đọc được (HTML) là bản có thẩm quyền. File
`.md` giờ chỉ còn là con trỏ.

## Deploy

**Cách 1 — kéo thả (nhanh nhất, không cần cài gì):**
Vào [vercel.com/new](https://vercel.com/new) → kéo **thư mục `privacy-site`**
vào ô upload → Deploy.

**Cách 2 — CLI:**
```bash
cd docs/privacy-site
npx vercel --prod
```

**Cách 3 — nối git repo:** import repo `phamdinhtho/so_ghi_no`, đặt
**Root Directory** = `docs/privacy-site`, Framework Preset = **Other**. Cách
này tự deploy lại mỗi lần push — tiện nhất về lâu dài, vì sửa chính sách chỉ
cần commit.

Không cần `vercel.json`, không có build step. Vercel tự phục vụ `index.html`.

## Sau khi deploy

- [x] Mở URL, kiểm tra đọc được và không cần đăng nhập — đã kiểm 2026-08-29.
- [ ] Dán URL vào **Play Console → Grow users → Store presence → Store settings
      → Privacy policy**.
- [ ] Ghi URL thật vào bảng dưới đây và vào
      [../release-checklist.md](../release-checklist.md) § A4.

| | |
|---|---|
| URL production | **https://so-ghi-no-lyart.vercel.app** |
| Ngày deploy | 2026-08-29 |
| Đã kiểm | ✅ mở được, không cần đăng nhập, đủ vi + en, footer đúng `com.soghino.so_ghi_no` |

⚠️ **Google Play yêu cầu URL này công khai, không cần đăng nhập, và không hết
hạn.** Đừng dùng preview URL của Vercel (dạng `*-git-*.vercel.app` sinh theo
từng commit) — dùng **production domain** cố định.

## Hai điều đã cân nhắc và chốt

**1. Không tải font từ Google Fonts.** Trang này nói app không gửi dữ liệu đi
đâu; nếu chính nó gọi ra ngoài lấy font thì mỗi lượt xem lại gửi IP người đọc
cho bên thứ ba, và câu chữ trong trang tự mâu thuẫn với hành vi của nó. Dùng
font hệ thống, `Be Vietnam Pro` chỉ để ở đầu danh sách fallback cho máy nào
tình cờ đã có.

**2. Một trang, hai ngôn ngữ.** Listing có cả `vi-VN` lẫn `en-US`, nhưng
Console chỉ nhận **một** URL chính sách. Gộp cả hai vào một trang (tiếng Việt
trước, tiếng Anh sau, có link nhảy ở đầu) là cách duy nhất để một URL phục vụ
đúng cả hai.

## Khi sửa nội dung

🔴 **Mỗi câu trong trang phải đúng với code.** Thêm bất kỳ thứ gì chạm mạng,
analytics, hay crash reporting là phải sửa trang này **trước**, rồi cập nhật
**Data safety form** trên Console. Một import mạng trong diff là **thay đổi
kiến trúc** (`CLAUDE.md`), và đây là một trong những lý do.

Sửa xong nhớ đổi **cả hai** ngày ở dòng "Cập nhật lần cuối / Last updated", và
deploy lại.
