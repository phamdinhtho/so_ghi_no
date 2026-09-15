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
| Ngày | 2026-09-15 |
| Bản trên Closed testing | ✅ **`1.2.0+4`** đã upload 2026-09-15, **chờ Google duyệt** · đang chạy trên máy tester: `1.1.0+3` (duyệt 2026-09-07) · trước đó `1.0.0+2` (2026-08-29) |
| Số bản đã đẩy trong đợt | **3** — bản hai và bản ba đều trả lời phản hồi tester. Chỉ **bản ba** nằm trong cửa sổ 14 ngày |
| Số tester đã opt-in | ✅ **12 / 12**, liên tục **6 ngày** (Console, 2026-09-15) |
| Ngày bắt đầu đếm 14 ngày | ≈ **2026-09-09** — suy ngược từ "6 ngày" ngày 15/09, **đối chiếu Console**, đừng tin phép trừ này hơn con số Google hiện |
| Ngày nộp đơn dự kiến | Sớm nhất ≈ **2026-09-23** (ngày thứ 14). `so_cham_cong` nộp **đúng** ngày thứ 14 và được duyệt trong ngày |
| Bản đẩy **trong** cửa sổ 14 ngày | 🟡 **1** — `1.2.0+4` upload 2026-09-15 (≈ ngày 7), **chờ duyệt**. `1.3.0+5` nếu kịp thì là bản thứ hai |
| Nội dung 9 ô | 🟡 ô **1.4** và **3.1** đã có nháp thật đầu tiên; 1.3 vẫn chờ hết đợt |

**Ba điều kiện mở khoá nút *Đăng ký phát hành công khai*** — chép từ Console 2026-09-15:

| Điều kiện | |
|---|---|
| Xuất bản một bản phát hành cho thử nghiệm khép kín | ✅ |
| Có ít nhất 12 người kiểm thử chọn tham gia thử nghiệm khép kín | ✅ 12 |
| Chạy thử nghiệm khép kín với ít nhất 12 người kiểm thử trong tối thiểu 14 ngày | ⏳ **6 / 14** |

✅ **Cảnh báo lớn nhất của đợt này đã được giải — 2026-09-15.** Cửa sổ 14 ngày
(bắt đầu ≈ 09/09) từng có **0** bản cập nhật, vì `1.1.0+3` lên track 07/09, trước khi
đủ 12 người. `1.2.0+4` (`BF-OVW-05`) đã upload ngày 15/09 ≈ ngày thứ 7, **chờ Google
duyệt**. Vòng đậu của `so_cham_cong` có 4 bản trong cửa sổ, vòng trượt có 0.

📌 Bản upload **chưa duyệt thì chưa tới máy tester**. Nếu tới ≈ 20/09 mà Console vẫn
"đang xem xét", ghi lại ở đây — một bản duyệt sau ngày thứ 14 vẫn tốt, nhưng không còn
là bản "trong đợt test" nữa. `BF-PAY-03` (`1.3.0+5`, code 1/19) nếu kịp thì là bản thứ
hai. Không phải bản rỗng chỉ để tăng số.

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
| ✅ `1.1.0+3` | **Đã phát hành 2026-09-07** | `BF-PAY-02` tất toán nhiều khoản (**tester yêu cầu**) · `BF-OVW-02` đóng nốt `AF-03` (nút *Ghi nợ* **trong** sổ đối tác) · `BF-DEBT-02` bấm tới được · sửa lỗi tràn dòng (`3c8d284`) · câu "file xuất là bản chụp" ở Cài đặt | 724/724 test, Google đã duyệt. Đi cùng **cả hai loại**: một lỗi *tự tìm ra* + một thứ **tester nói ra** |
| ✅ `1.2.0+4` | **Đã upload 2026-09-15**, chờ duyệt | **`BF-OVW-05`** thu gọn thứ đã xong — 767/767 test | Phản hồi tester **#3**, và upload **cùng ngày** tester hỏi. Bản **đầu tiên nằm trong** cửa sổ 14 ngày (≈ ngày 7) |
| `1.3.0+5` | Nếu kịp: trước ngày thứ 14 (≈ 23/09) | **`BF-PAY-03`** chia một số tiền cho nhiều khoản — spec 3 gate xong, code **1/19** | Phản hồi tester **#2**. Kịp thì là bản **thứ hai** trong cửa sổ — mẫu đã đậu của app kia có 4 |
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

✅ **Đã thoả — 2026-09-07.** Một tester hỏi cách tất toán nhiều khoản cùng lúc,
và `BF-PAY-02` đi cùng `1.1.0+3`. Bản này vì thế có đủ cả hai loại.

📌 **Ghi cho đúng, vì Google đối chiếu được với lịch sử track.** `BF-PAY-02` vốn
đã nằm ở roadmap **v1.3** từ trước; phản hồi của tester **không sinh ra** tính
năng, nó **kéo tính năng lên trước hai version** và quyết định nội dung bản kế
tiếp. Mốc kiểm được: `1.0.0+2` lên track 2026-08-29 → commit `7792eb1` 2026-09-01
→ `1.1.0+3` phát hành 2026-09-07. Đó vẫn đúng là vòng lặp *phản hồi → cập nhật*
mà họ chấm — chỉ đừng kể thành *"tester yêu cầu nên tôi nghĩ ra tính năng này"*.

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

- [x] ✅ **2026-09-15: 12 người, liên tục 6 ngày** (Console). Gom **≥12 người** có tài khoản Google, sẵn sàng **giữ opt-in liên tục 14
      ngày** (rời nhóm giữa chừng là reset bộ đếm).
- [x] Tạo email list trong Console: **Test and release → Testing → Closed
      testing → Testers**.
- [ ] Gửi link opt-in, **xác nhận từng người đã bấm vào và cài được**.
      🟡 Nửa đầu xong: Console đếm **12 opt-in**. Nửa sau **chưa kiểm**: opt-in
      không có nghĩa là đã cài và đang dùng — và 12 người opt-in rồi để đó chính
      là lý do từ chối số một (*"Testers were not engaged"*). Hỏi từng người một
      câu cụ thể về app (đã ghi được khoản nào chưa?) thay vì "cài chưa?".

⚠️ **Nói trước với họ: đừng đi tìm app trong CH Play, sẽ không thấy.** App ở
closed testing **không được index cho tìm kiếm công khai** — [tài liệu Play
Console](https://support.google.com/googleplay/android-developer/answer/9845334)
nói thẳng: *"testers cannot find your app by searching Google Play."* Đường chắc
chắn duy nhất là **bấm link opt-in trước**, rồi cài từ trang app mở ra.

📌 Nói cho chính xác: thứ Google đảm bảo là **người ngoài không tìm ra**. Sau khi
một người đã opt-in và cài, Play *có thể* vẫn hiện app trong tìm kiếm **của riêng
tài khoản đó** vì nó đã nằm trong thư viện của họ — nhưng đó là hành vi client,
thay đổi theo phiên bản Play, và **không dùng làm hướng dẫn cho tester được**.
Người chưa opt-in thì không có đường nào ngoài link.

Đây là chỗ tester im lặng bỏ cuộc nhiều nhất: tìm → không thấy → tưởng mình làm
sai → thôi. Mà "tester không vào được / cài rồi để đó" đúng là lý do từ chối số
một của Google. Nên khi mời, gửi **link kèm đúng ba câu**:

1. Bấm link này trước (không tìm trong CH Play — sẽ không ra).
2. Đăng nhập đúng tài khoản Gmail đã đăng ký làm tester, không phải tài khoản khác.
3. Bấm *Cài đặt* trên trang mở ra.

📌 Ba nguyên nhân còn lại khi tester báo "không vào được": danh sách tester chưa
được gắn vào track, bản phát hành chưa ở trạng thái **Approved**, hoặc họ opt-in
bằng tài khoản này rồi tải bằng tài khoản khác. Cả ba đều kiểm được trong Console.

📌 12 là số **tối thiểu**. Mời dư vài người, vì chỉ cần một người gỡ app là
tụt xuống dưới ngưỡng.

⚠️ **Hiện đang đứng đúng ở ngưỡng: 12 / 12, không dư ai.** Một người rời nhóm
trước ≈ 2026-09-23 là bộ đếm về 0 và chạy lại 14 ngày. Mời thêm 2–3 người **ngay**
— người mới opt-in không làm hỏng bộ đếm của 12 người đang có, còn thiếu một người
thì có.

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

### 1.4 Feedback nhận được và cách thu — 🟡 đã có **3** mẩu thật (cập nhật 2026-09-15)

| # | Ngày | Tester nói gì | Đã làm gì |
|---|---|---|---|
| 1 | trước 2026-09-01 | Muốn tất toán **nhiều khoản cùng lúc** thay vì bấm từng khoản | ✅ `BF-PAY-02`, ship trong `1.1.0+3` (07/09) |
| 2 | 2026-09-07 | Một người có nhiều khoản trả **một số tiền tuỳ ý** — phải mở từng khoản gõ tay | ⏳ `BF-PAY-03` — spec xong 3 gate, code 1/19 task (2026-09-15), nhắm `1.2.0+4` trước ≈ 20/09 |
| 3 | 2026-09-15 | Hỏi app **có tính năng xoá lịch sử nợ không** | ✅ `BF-OVW-05` — nhu cầu thật là **sổ gọn**, nên làm **thu gọn thứ đã xong**, không xoá dữ liệu. Upload trong `1.2.0+4` **cùng ngày** (chờ duyệt) |

Nháp:

```
Feedback so far, all from real use: settle several debts in one action, split one payment across a person’s debts, and clear out old history. I ask each tester directly rather than using a form, so it arrives as a message, not a report.
```
*(236/300 ký tự.* ⚠️ **Câu cuối phải sửa cho khớp cách thu
phản hồi thật** — nhắn tin, gọi điện, hay gặp mặt? Nó phải nhất quán với ô 1.1.)

📌 Nháp cố tình **không nói số người**, vì chưa rõ hai mẩu này đến từ một người
hay hai. Ô 1.3 hỏi tester (số nhiều) tương tác thế nào — nếu cùng một người thì
ô đó vẫn chưa trả lời được, và vẫn phải đi hỏi thêm người khác.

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

### 3.1 Đã sửa gì dựa trên feedback — 🟡 nháp đầu tiên (2026-09-07)

🎯 **Đây là câu thắng của cả đơn** — chính nó đánh trượt app kia ở vòng 1.
Mẫu đã đậu mở bằng **số bản đã phát hành**, rồi từng bản một, mỗi bản một lỗi
thật. Bảng nhịp phát hành ở đầu file này tồn tại để ô này có gì mà viết.

Nháp sau bản thứ ba (viết 2026-09-15, lúc `1.2.0+4` vừa upload, **chờ duyệt**):

```
Three releases so far, each answering a tester. One asked to settle several debts at once; release two added it. Another asked how to delete old history. What they needed was a tidier book, so release three folds away what is paid off, without deleting anything.
```
*(262/300 ký tự.)*

📌 Hai chi tiết cố tình **không** đưa vào nháp mà vẫn đúng: lỗi tràn dòng (tự tìm ra —
thuộc ô **3.2**) và nút Sửa khoản nợ bị mất đường vào (cũng tự tìm ra). Ô 3.1 hỏi
"sửa gì **theo phản hồi**", nên chỉ kể thứ tester nói.

⚠️ **Mạnh hơn, nhưng chưa bằng mẫu đã đậu.** Giờ có **2** vòng *phản hồi → cập nhật* trên
**3** bản, trong đó **1** bản nằm trong cửa sổ 14 ngày; mẫu của `so_cham_cong` có **4** bản
trong cửa sổ. `BF-PAY-03` (`1.3.0+5`) trước ngày thứ 14 là cách rẻ nhất để thêm một vòng.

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
