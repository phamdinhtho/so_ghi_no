# Đơn "Đăng ký phát hành công khai" (Apply for production access)

**Nguồn sự thật cho phần CHỮ của đơn xin quyền Production.** Soạn ở đây trước,
paste sang Play Console sau — cùng quy tắc với
[play-store-listing/README.md](play-store-listing/README.md), vì đây cũng là
nội dung Google **đọc và đánh giá bằng người thật**. Nếu bị từ chối thì cần
biết chính xác lần trước đã trả lời gì để sửa, chứ không viết lại từ đầu.

Là mục cuối của [release-checklist.md](release-checklist.md) § A1.

## Trạng thái

| | |
|---|---|
| Ngày | 2026-08-29 |
| Bản trên Closed testing | ✅ **`1.0.0+2`** — upload 2026-08-29 |
| Số tester đã opt-in | 0 / 12 |
| Ngày bắt đầu đếm 14 ngày | — |
| Ngày nộp đơn dự kiến | — |
| Nội dung 9 ô | ⚪ Nháp — **phần lớn chưa viết được**, xem dưới |

⚠️ **Phần lớn đơn này KHÔNG viết trước được, và đó không phải sự lười.** Sáu
trong chín ô hỏi về **những việc đã xảy ra** trong đợt test: tester phản hồi
gì, bạn sửa gì theo phản hồi đó, đã đẩy mấy bản. Viết trước là bịa, và Google
đối chiếu được với dữ liệu track của họ.

Thứ **viết trước được và phải viết trước** là **kế hoạch nhịp phát hành** ở
ngay dưới — vì chính nó tạo ra nội dung cho các ô kia.

---

## 🔴 Kế hoạch nhịp phát hành — thứ quyết định đậu hay trượt

`so_cham_cong` trượt vòng 1 với đúng một lý do: **14 ngày, 0 bản cập nhật.**
Lý do gốc để né lúc đó nghe rất hợp lý (sợ migration DB chạy trên máy tester có
dữ liệu thật). Google không quan tâm lý do — họ chấm vòng lặp.

Sổ Ghi Nợ đang ở **đúng cái bẫy đó, chỉ theo hướng ngược lại**: app đã xong
toàn bộ scope v1.0 + v1.1 + v1.2, nên phản xạ tự nhiên là upload một bản hoàn
chỉnh rồi chờ. Đó là kịch bản đã trượt.

**Nguyên tắc: giữ lại việc để phát hành TRONG lúc test.**

| Bản | Thời điểm | Nội dung dự kiến | Ghi chú |
|---|---|---|---|
| ✅ `1.0.0+2` | **Đã upload 2026-08-29** | Toàn bộ tính năng hiện có | Bản mở màn. Đồng hồ 14 ngày tính từ khi **đủ tester opt-in**, không phải từ lúc upload |
| `1.1.0+3` | ~Ngày 3–5 | `BF-PAY-02` tất toán nhiều khoản · `BF-OVW-02` đóng nốt `AF-03` (nút *Ghi nợ* **trong** sổ đối tác) · sửa lỗi tràn dòng (`3c8d284`) · câu "file xuất là bản chụp" ở Cài đặt **+ phản hồi thật đầu tiên** | Code xong 2026-09-05, 720/720 test. Xem cảnh báo ngay dưới — **chưa upload khi chưa có ít nhất một thứ tester nói ra** |
| `1.1.1+4` | ~Ngày 7–9 | **Sửa theo phản hồi tester** — nội dung cố tình chưa biết | Bản này tồn tại để ô 3.1 có gì mà viết. Nếu tester im: vấn đề là chưa ai dùng thật, không phải app đã xong |
| `1.2.0+5` | ~Ngày 11–13 | `BF-SET-02` khoá app bằng PIN / sinh trắc học | Roadmap v1.3. Sổ nợ là dữ liệu nhạy cảm về mặt xã hội nên đây là tính năng riêng tư thật |

📌 **Đổi so với kế hoạch 2026-08-29**: `AF-03` từng được xếp riêng vào `1.1.0+4`
để "giữ việc mà phát hành". Chủ dự án quyết 2026-09-05 gộp nó vào `1.1.0+3` (bản
chưa build lúc đó) — listing đã hứa "theo từng người" từ `1.0.0`, để một bản nữa
lên track mà vẫn thiếu là kéo dài đúng rủi ro `F-001`. Ô ngày 7–9 vì thế **trống
có chủ ý**, và chỉ được lấp bằng phản hồi thật.

⚠️ `BF-SET-02` cần `local_auth`, mà `local_auth` **bắt buộc `MainActivity` kế
thừa `FlutterFragmentActivity`** — thay đổi phía Android, lỗi chỉ hiện trên máy
thật. **Đừng để nó rơi vào bản cuối của đợt test.** Nếu thấy rủi ro, đảo chỗ
với `1.1.0+4`.

⚠️ **Lỗi tràn KHÔNG thay thế được phản hồi của tester** — và đây là chỗ dễ tự
lừa mình nhất.

Nó là lỗi **tự tìm ra** (bằng cách chụp ảnh store với dữ liệu thật, không phải
bằng test — 696 test vẫn xanh trong lúc lỗi hiện ngay trên màn hình). Có nó là
tốt: ô **3.2** của đơn hỏi vì sao app sẵn sàng, và mẫu đã đậu của `so_cham_cong`
có đúng nhịp *"two pay-calculation bugs I found myself"*.

Nhưng ô **3.1** hỏi thẳng *"đã sửa gì **dựa trên feedback**"*, và một lỗi tự tìm
không trả lời được câu đó. Nên bản `1.1.0+3` phải chứa **cả hai**: lỗi tràn +
ít nhất một thứ tester nói ra. Đi hỏi họ trước khi build.

📌 Nếu tới ngày 5 mà tester không có gì để nói thì vấn đề không phải app hoàn
hảo — vấn đề là chưa ai dùng thật, và đó chính là lý do từ chối số một của
Google (*"Testers were not engaged"*).

### Migration DB — rủi ro đã đánh trượt app kia, xử lý luôn ở đây

Nếu bản nào trong 4 bản trên bump `_version` của sqflite thì `onUpgrade` sẽ
chạy **trên máy tester có sổ nợ thật**. Đừng né như app kia đã né. Cách xử lý:

1. Trước khi phát hành bản đó, bảo tester **Cài đặt → Dữ liệu → Xuất sổ ra
   file** (`BF-EXP-01` đã ship — app kia không có thứ này lúc gặp vấn đề).
2. Tự test đường nâng cấp trên máy ảo: cài bản cũ → nhập dữ liệu → cài đè bản
   mới → kiểm sổ còn nguyên.
3. `CLAUDE.md` rule 6: bump `_version` **và** thêm nhánh `onUpgrade`, cả hai.

---

## Tuyển tester — việc phải bắt đầu trước tiên

- [ ] Gom **≥12 người** có tài khoản Google, sẵn sàng **giữ opt-in liên tục 14
      ngày** (rời nhóm giữa chừng là reset bộ đếm).
- [ ] Tạo email list trong Console: **Test and release → Testing → Closed
      testing → Testers**.
- [ ] Gửi link opt-in, **xác nhận từng người đã bấm vào và cài được**.

📌 12 là số **tối thiểu**. Mời dư vài người, vì chỉ cần một người gỡ app là
tụt xuống dưới ngưỡng.

📌 App này dễ tuyển hơn `so_cham_cong` ở một điểm: **không cần tài khoản, không
cần dữ liệu công ty**. Ai cho bạn bè vay tiền hoặc đang nợ ai đó đều dùng thật
được ngay. Nói rõ điều đó khi mời — tester dùng thật mới sinh ra feedback thật.

⛔ **Đừng mời người sẽ không dùng.** 12 người cài rồi để đó là **đúng lý do từ
chối thứ nhất** của Google (*"Testers were not engaged with your app"*).

---

## Chín ô của đơn

Số thứ tự theo **thứ tự Console hỏi thật** (Console tách "feedback" thành ô
riêng nên phần 1 có **4 ô**).

🔴 **Mỗi ô giới hạn ~300 ký tự.** Đếm bằng ký tự, không phải byte:
`node -e "console.log([...'...'].length)"`

⚠️ **Trả lời bằng tiếng Anh.** Console hiển thị tiếng Việt nhưng đơn do đội
review của Google đọc, không phải bot.

### 1.1 Tuyển tester thế nào — ✅ viết trước được

```
I invited twelve people I know who actually lend or borrow money with friends
and family: relatives, neighbours and former colleagues. I messaged each one
directly, explained what the app records, and sent them the opt-in link myself
rather than posting it anywhere public.
```
*(Đếm lại trước khi paste. Sửa cho khớp cách bạn tuyển thật.)*

### 1.2 Độ khó tuyển (trắc nghiệm) — điền lúc nộp

### 1.3 Tương tác của tester — ❌ chỉ viết được SAU đợt test

Cần bằng chứng cụ thể: họ dùng qua mấy bản, chạm những nhóm tính năng nào.
Mẫu đã đậu của app kia mở bằng `Yes, this round.` và liệt kê **tên tính năng
thật**, không khen chung chung.

### 1.4 Feedback nhận được và cách thu — ❌ chỉ viết được SAU

⛔ **Đừng viết `nobody reported a problem`.** Câu đó tự đọc thành *"không ai
dùng nên không ai thấy gì"* — đúng lý do từ chối số một. App kia đã phải bỏ vế
này khỏi bản nháp.

📌 Một chi tiết vụn vặt cụ thể ("không tìm thấy chỗ xuất file", "muốn lọc theo
người") luôn đáng tin hơn một câu tổng quát, **kể cả khi câu tổng quát là thật**.

### 2.1 Nhắm đến đối tượng nào — ✅ viết trước được

```
People in Vietnam who lend and borrow small amounts with people they know, and
currently track it in a notes app or not at all. It is for one person and their
own ledger: no accounts, no sharing, no company involved.
```

### 2.2 Lợi ích cho người dùng — ✅ viết trước được

```
It answers one question exactly: who owes me, who do I owe, and how much is
left after partial repayments. Everything stays on the phone, so a ledger of
who owes whom never leaves the device. It also produces a reminder slip with a
bank QR code, so asking to be paid back is one message instead of a
conversation.
```
*(Dài hơn 300 ký tự — nén trước khi paste.)*

### 2.3 Ước tính lượt cài (trắc nghiệm) — điền lúc nộp

### 3.1 Đã sửa gì dựa trên feedback — ❌ chỉ viết được SAU

🎯 **Đây là câu thắng của cả đơn** — chính nó đánh trượt app kia ở vòng 1.
Mẫu đã đậu mở bằng **số bản đã phát hành**, rồi từng bản một, mỗi bản một lỗi
thật. Bảng nhịp phát hành ở đầu file này tồn tại để ô này có gì mà viết.

### 3.2 Vì sao app đã sẵn sàng lên Production — ❌ chỉ viết được SAU

Ba luận điểm kiểm chứng được, đã đậu ở app kia, và **cả ba đều đúng với app
này**:

| Luận điểm | Bằng chứng ở Sổ Ghi Nợ |
|---|---|
| Không có gì nửa vời được ship | Listing chỉ mô tả `BF-*` đã ✅ — xem bảng đối chiếu cuối [play-store-listing/v1.0.0.md](play-store-listing/v1.0.0.md) |
| Listing khớp binary | Không hứa tính năng nào đang khoá sau cờ build |
| Không mất dữ liệu | Đường nâng cấp đã test; `BF-EXP-01`/`02` cho tester tự sao lưu |

---

## Sau khi nộp

- Console báo "tối đa 7 ngày". App kia được duyệt **ngay trong ngày nộp** ở
  vòng 2 — nhưng vòng 1 mất 3 ngày để nhận lời từ chối.
- Nếu **bị từ chối**: Google sẽ nêu lý do gần như nguyên văn hai gạch đầu dòng
  (*testers not engaged* / *didn't act on feedback through updates*). Lưu
  **nguyên văn** lý do vào file này, sửa trên nền cũ, và ghi rõ đã đổi gì.
- Nộp lại cần chạy thêm **14 ngày nữa**, và đơn lần 2 có thêm **ô mới**:
  *"Lần này bạn đã làm gì khác đi?"* — ô quan trọng nhất, hỏi thẳng xem bạn có
  hiểu lý do trượt không.
