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
| Ngày | 2026-09-28 |
| **Kết quả đơn vòng 1** | 🔴 **BỊ TỪ CHỐI 2026-09-25** (nộp 2026-09-23, 10:24) — xem § "Vòng 1 bị từ chối" ngay dưới |
| Bản trên Closed testing | ✅ 5 bản, **cả 5 đã duyệt**: `1.0.0+2` (29/08) · `1.1.0+3` (07/09) · `1.2.0+4` (15/09) · `1.3.0+5` (17/09) · `1.4.0+6` (22/09) |
| Số bản đẩy **trong** cửa sổ 14 ngày (≈09/09–23/09) | **3** — `1.2.0+4` · `1.3.0+5` · `1.4.0+6`, cả ba đều trả lời phản hồi tester |
| Số tester opt-in lúc nộp | ✅ **12 / 12**, đủ liên tục **14/14 ngày** |
| Nội dung 9 ô | ✅ **Đã chốt và nộp cả 9 ô** — xem bảng "Cả 9 ô đã chốt" cuối file |

## 🔴 Vòng 1 bị từ chối — 2026-09-25

Nguyên văn email Google (bản tiếng Anh):

> **More testing required to access Google Play production.** We reviewed your
> application, and determined that your app requires more testing before you can
> access production. Possible reasons why your production access could not be
> granted include: *Testers were not engaged with your app during your closed test* ·
> *You didn't follow testing best practices, which may include gathering and acting
> on user feedback through updates to your app*. Before applying again, test your
> app using closed testing for an additional 14 days with real testers.

Console (đã xem xét thứ Sáu 25/09): *"Chạy thử nghiệm khép kín với ít nhất 12 người
thử nghiệm trong 14 ngày nữa, bắt đầu từ ngày xem xét. Hiện có 12 người kiểm thử chọn
tham gia liên tục trong **3 ngày**."* → bộ đếm bắt đầu lại ≈ 25/09; nếu không ai rời,
đủ 14 ngày ≈ **2026-10-09**.

**Đọc đúng lý do:** cả 3 bản trong cửa sổ đều do phản hồi tester, nhưng Google vẫn
kết luận tester *không tương tác*. Tức bằng chứng họ thấy là **mức dùng thật của
tester** (session, thời lượng, số ngày hoạt động), không phải số bản ta đẩy. Số bản
là điều kiện cần, không đủ.

**Việc cho vòng 2:**

1. Đứng **trên** 12 tester, có người dư (mời thêm 5+) — một người rời là đếm lại từ 0.
2. Xin tester **mở app dùng thật hằng ngày** (thêm khoản nợ, ghi trả), không chỉ cài rồi để đó.
3. Thu phản hồi có chủ đích (nhắn từng người), ghi từng phản hồi → bản xử lý nó.
4. Ship ≥2 bản cập nhật mới trong cửa sổ, mỗi bản trả lời một phản hồi cụ thể.
   Ứng viên: `BF-PAY-03`, `BF-DEBT-04` lát 3–4. Vẫn phải bấm tay trên máy ảo.
5. Đơn lần 2 có thêm ô *"Lần này bạn đã làm gì khác đi?"* — viết thẳng: vòng 1 tester
   ít tương tác, bộ đếm bị reset, và đây là những gì đã đổi (điểm 1–4).

Câu trả lời 9 ô của vòng 1 vẫn ở bảng "Cả 9 ô đã chốt" cuối file — sửa trên nền đó,
đừng viết lại từ đầu.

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

### 1.1 Tuyển tester thế nào — ✅ chốt 2026-09-23 (tham khảo mẫu đã đậu của `so_cham_cong`)

Mẫu đã đậu của app hàng xóm (`so_cham_cong`, cả hai lần nộp) đi theo đúng 4
nhịp — **ai** · **cách mời** · **có trả tiền không** · **câu chốt nối sang
domain thật**:

```
All 12 were friends, family and former colleagues I invited directly — no
paid service, no tester swaps. It took a few days and nobody refused. The app
tracks your own work days and pay, so no specialist testers were needed;
several already keep this record on paper.
```

Áp đúng cấu trúc đó cho Sổ Ghi Nợ — **271 ký tự**:

```
All 12 were relatives, neighbours and former colleagues I invited directly —
no paid service, no tester swaps. I explained what the app records and sent
the opt-in link myself. They already lend or borrow money with people they
know, so no specialist testers were needed.
```

| Nhịp | Vì sao |
|---|---|
| `relatives, neighbours and former colleagues I invited directly` | Trả lời thẳng "ai" + "cách mời", đúng nguồn Google gợi ý sẵn trong câu hỏi |
| `no paid service, no tester swaps` | Trả lời thẳng vế 2 câu hỏi — không dùng dịch vụ trả phí, không đổi chéo tester với dev khác |
| `I explained what the app records and sent the opt-in link myself` | Khác `so_cham_cong` ở chỗ này: app ghi nợ đụng tới tiền và quan hệ quen biết, nên nói rõ đã giải thích trước khi mời, không chỉ gửi link im lặng |
| `They already lend or borrow money with people they know, so no specialist testers were needed` | ⭐ Câu chốt quan trọng nhất — tương đương `several already keep this record on paper` của app kia: chứng minh 12 người này **tình cờ cũng là người dùng thật**, không phải tester thuê. Với app tiền bạc, câu này còn quan trọng hơn app chấm công vì nó ngầm trả lời luôn "họ có đủ tin cậy để nhập dữ liệu tiền thật không" |

⚠️ **Nếu thực tế không đúng y hệt** (ví dụ có người không lend/borrow tiền thật,
chỉ là bạn nhờ cài giúp) thì sửa câu cuối, đừng giữ chi tiết sai — câu 1.4
(feedback) và 3.1 (đã sửa gì) sẽ bị đối chiếu ngược lại với câu này, giống
cảnh báo `so_cham_cong` đã ghi ở đơn của họ.

*(Đếm lại bằng `node -e "console.log([...'...'].length)"` trước khi paste.)*

### 1.2 Độ khó tuyển (trắc nghiệm) — ✅ chốt 2026-09-23

**"Bình thường" / "Average".** Không quá dễ, không quá khó — tuyển đủ 12 người
quen trong thời gian hợp lý.

### 1.3 Tương tác của tester — ✅ chốt 2026-09-23 (tham khảo mẫu **lần 2** đã đậu của `so_cham_cong`)

Chủ dự án xác nhận: tester dùng đều qua các bản cập nhật, chạm đủ các nhóm
tính năng chính (ghi nợ cả hai chiều, trả một phần, tổng quan, nhắc hạn QR) —
tức là ở tình huống giống **lần 2** của `so_cham_cong` (mở bằng `Yes`), không
phải lần 1 (phải mở bằng `Not all` vì có người chỉ bấm thử).

Mẫu lần 2 đã đậu, để đối chiếu:

```
Yes, this round. They logged their own work days across four app updates in
fourteen days, and reported on every area: work types, pay rates, advances and
deductions, days off, workplaces, and the timesheet export. That is exactly
how I expect real users to use it.
```

⚠️ **Sửa 2026-09-23: bản nháp trước đây chép nhầm số `four` từ mẫu
`so_cham_cong` mà chưa đếm lại.** Sổ Ghi Nợ thật sự đã **upload 5 bản** và
**cả 5 đều đã được duyệt, tới tay tester** (xác nhận trên Console 2026-09-23):
`1.0.0+2` · `1.1.0+3` · `1.2.0+4` · `1.3.0+5` · `1.4.0+6`. Đây là con số Google
đối chiếu được trực tiếp với dữ liệu track của họ, nên phải đúng — xem cảnh
báo "Google kiểm chứng được tới đâu" ở đơn `so_cham_cong`.

Áp cho Sổ Ghi Nợ — **261 ký tự**:

```
Yes. Testers used it across all five releases and touched every core flow:
recording debts in both directions, partial repayments, the overview totals,
and the QR reminder slip. They also reported back what they found, exactly
how I expect real users to use it.
```

| Nhịp | Vì sao |
|---|---|
| `Yes.` | Trả lời thẳng "có dùng hết tính năng không" — dùng được vì có bằng chứng, khác lần đầu mà `so_cham_cong` từng phải mở bằng `Not all` |
| `across all five releases` | Chứng minh **tương tác xuyên suốt thời gian**, không phải cài một lần rồi để đó — đúng thứ Google hay từ chối vì thiếu (*"testers not engaged"*) |
| liệt kê 4 nhóm tính năng thật | Tên tính năng cụ thể (ghi nợ hai chiều · trả một phần · tổng quan · QR nhắc hạn) thay vì khen chung chung — đúng cách app kia làm |
| `They also reported back what they found` | Nối sang ô 1.4 (feedback) mà không lặp lại nội dung — dùng đúng chiêu "một câu vừa trả lời ô này vừa ngầm chứng minh ô kia" mà `so_cham_cong` dùng ở ô 1.4 lần 2 |

⚠️ **Đừng dùng câu này nếu thực tế lệch** — ví dụ có tester chỉ cài rồi bỏ,
hoặc có nhóm tính năng (vd. nhắc hạn QR) không ai chạm tới. Khai đều mà không
đúng là tự mâu thuẫn với dữ liệu Android vitals (session/mở app) mà Google có
sẵn — xem bảng "Google kiểm chứng được tới đâu" ở đơn `so_cham_cong`.

*(Đếm lại bằng `node -e "console.log([...'...'].length)"` trước khi paste.)*

### 1.4 Feedback nhận được và cách thu — ✅ chốt 2026-09-23, **4** mẩu (thêm mẩu lãi suất)

Kênh thu thập xác nhận 2026-09-23: **nhắn tin trực tiếp từng người**, không
nhóm chat chung, không form — nhất quán với ô 1.1 (mời trực tiếp, giải thích
trước khi gửi link).

| # | Ngày | Tester nói gì | Đã làm gì |
|---|---|---|---|
| 1 | trước 2026-09-01 | Muốn tất toán **nhiều khoản cùng lúc** thay vì bấm từng khoản | ✅ `BF-PAY-02`, ship trong `1.1.0+3` (07/09) |
| 2 | 2026-09-07 | Một người có nhiều khoản trả **một số tiền tuỳ ý** — phải mở từng khoản gõ tay | ⏳ `BF-PAY-03` — spec xong 3 gate, code **1/19 task**, chưa ship. Đẩy lùi sau `BF-DEBT-04` |
| 3 | 2026-09-15 | Hỏi app **có tính năng xoá lịch sử nợ không** | ✅ `BF-OVW-05` (thu gọn, không xoá) + `BF-DEBT-05` (xoá nhiều khoản) — `1.2.0+4` (15/09) và `1.3.0+5` (17/09), **cả hai đã duyệt** |
| 4 | ~2026-09-21 | Muốn **tính lãi suất** cho khoản nợ của mình | ✅ `BF-DEBT-04` — `1.4.0+6` (22/09, **đã duyệt**) |

⚠️ **Mẩu #4 mới bổ sung 2026-09-23** — trước đó chỉ ghi 3 mẩu, thiếu phản hồi
đã kéo `BF-DEBT-04` lên sớm (`roadmap_version.md:191`). Bốn mẩu này khớp đúng
5 bản đã upload: mẩu 1 → `1.1.0+3`, mẩu 3 → `1.2.0+4` + `1.3.0+5`, mẩu 4 →
`1.4.0+6`. Chỉ mẩu 2 (`BF-PAY-03`) **chưa** có bản tương ứng.

Áp mẫu `so_cham_cong` (kênh thu → nội dung feedback cụ thể → câu chốt nối
domain thật) — **261 ký tự**:

```
I message each tester directly, one at a time - no group chat, no form.
Feedback: settle several debts at once, split one payment across a
person's debts, clear out old settled history, and calculate interest on
money owed - all from real lending and borrowing.
```

| Nhịp | Vì sao |
|---|---|
| `I message each tester directly, one at a time` | Trả lời thẳng "cách thu thập", khớp kênh thật đã xác nhận |
| `no group chat, no form` | Loại trừ trước hai cách thu yếu (dễ bị đọc là hời hợt) — cùng kiểu `so_cham_cong` loại trừ `no paid service, no tester swaps` ở ô 1.1 |
| liệt kê đủ **4** mẩu feedback thật, kể cả mẩu chưa ship (`split one payment...`) | Ô này chỉ hỏi "nhận được gì", không hỏi "đã làm gì" — `so_cham_cong` lần 1 cũng liệt kê nguyên request chưa làm xong (`custom pay periods`) mà không sao |
| `all from real lending and borrowing` | ⭐ Câu chốt nối domain — tương đương `several already keep this record on paper` của `so_cham_cong` |

⚠️ **Cố tình KHÔNG nói đã sửa gì** — câu hỏi này chỉ hỏi "nhận được gì + thu
bằng cách nào", phần "đã làm gì với nó" thuộc ô **3.1**. Trộn hai ô làm câu dư
chữ và không phải điều Google hỏi ở đây.

⛔ **Đừng viết `nobody reported a problem`** hay bất kỳ câu nào ngụ ý "không ai
nói gì" — tự đọc thành đúng lý do từ chối số một (*"testers not engaged"*),
xem phân tích cùng lỗi ở đơn `so_cham_cong`.

*(Đếm lại bằng `node -e "console.log([...'...'].length)"` trước khi paste —
dấu `'` trong `person's` phải escape đúng khi đếm.)*

### 2.1 Nhắm đến đối tượng nào — ✅ chốt 2026-09-23 — **216 ký tự**

```
People in Vietnam who lend and borrow small amounts with people they know, and
currently track it in a notes app or not at all. It is for one person and their
own ledger: no accounts, no sharing, no company involved.
```

Đối chiếu cấu trúc với ô 2.1 đã đậu của `so_cham_cong` (*định nghĩa tệp bằng
hành vi → cái họ đang dùng thay thế → câu chặn hiểu nhầm nguy hiểm nhất*):

| Nhịp | Vì sao |
|---|---|
| `lend and borrow small amounts with people they know` | Định nghĩa tệp bằng **hành vi**, không nhân khẩu học — đúng công thức của app hàng xóm |
| `currently track it in a notes app or not at all` | Nối vào 2.2 và vào mô tả listing (`play-store-listing/v1.0.0.md` dùng đúng câu này) — chỉ rõ cái app đang thay thế |
| `no accounts, no sharing, no company involved` | ⭐ **Quan trọng nhất** — chặn trước hiểu nhầm nguy hiểm nhất: rằng đây là app **cho vay có tổ chức** hay dịch vụ tài chính nhiều bên. Cùng vai trò với câu `not the employer's` của `so_cham_cong`, và củng cố khai báo Financial features "Không cung cấp tính năng tài chính nào" ở `release-checklist.md` § A6 |

### 2.2 Lợi ích cho người dùng — ✅ chốt 2026-09-23 — **294 ký tự** (đã nén từ bản >300)

```
It answers one question: who owes me, who do I owe, and how much is left
after partial repayments. Everything stays on the phone - a ledger of who
owes whom never leaves the device. It also makes a reminder slip with a bank
QR code, so asking to be paid back is one message, not a conversation.
```

| Nhịp | Vì sao |
|---|---|
| `who owes me, who do I owe, and how much is left after partial repayments` | Nêu lợi ích bằng **câu hỏi cụ thể app trả lời**, đúng kiểu `so_cham_cong` dùng con số hệ số lương thay vì tính từ |
| `Everything stays on the phone - never leaves the device` | Nối vào 2.1 (`no accounts, no sharing`) và Data safety đã khai — ba chỗ tự khớp nhau |
| `a reminder slip with a bank QR code` | Chi tiết cụ thể duy nhất reviewer không đoán được nếu thiếu (`BF-RMD-02`) — tương đương chi tiết hệ số lương của app kia |
| `one message, not a conversation` | Câu chốt lợi ích thật, ngắn, không cần tính từ |

⚠️ **Đừng thêm** `BF-DEBT-04` (lãi suất) vào câu này dù đã ship — ô này mô tả
**lợi ích cốt lõi**, thêm chi tiết lãi suất vào có thể khiến reviewer soi kỹ
hơn khai báo Financial features, đúng thứ `release-checklist.md` § A6 đang cố
tránh.

### 2.3 Ước tính lượt cài (trắc nghiệm) — ✅ khuyến nghị **`0 – 10 nghìn`**, bấm lúc nộp

`so_cham_cong` chọn mức này với lý do áp được nguyên vẹn cho app này: bản đầu
tiên, dev cá nhân, không ngân sách quảng cáo, một thị trường (Việt Nam), một
ngôn ngữ chính — lượt cài năm đầu chủ yếu đến từ tìm kiếm trên Play và truyền
miệng.

- ⛔ Đừng chọn "Tôi không biết" — không sai kỹ thuật, nhưng đọc như chưa nghĩ
  về sản phẩm như thứ sẽ có người dùng thật.
- ⛔ Đừng chọn bậc cao hơn cho oai — Google dùng số này để ước lượng rủi ro,
  không chấm điểm tham vọng; khai quá tay làm giảm độ tin của các ô tự luận
  khác trong cùng đơn.
- 📌 Chỉ lên `10 nghìn – 100 nghìn` nếu có kế hoạch đẩy cụ thể trong 12 tháng
  (ads, kênh có sẵn tệp, hợp tác nhóm cộng đồng cho vay/mượn tiền). Chưa có
  thì giữ bậc đầu.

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

### 3.1 (bản chốt cuối cùng) — ✅ 2026-09-23, sau khi đủ 14 ngày và có 5 bản

Nháp 09-15 ở trên đã **cũ** — lúc đó mới 3 bản, chưa có `1.3.0+5` lẫn `1.4.0+6`.
Chốt lại theo quyết định của chủ dự án: **không nhắc `BF-PAY-03`** (chưa ship)
— ô này chỉ cần kể đúng cái đã làm, không cần kể hết mọi feedback nhận được
(đó là việc của ô 1.4).

**269 ký tự:**

```
Four updates, not one. 1.1.0 let testers settle several debts in one
action. 1.2.0 tidied away paid-off debts; 1.3.0 added deleting several at
once for the same request. 1.4.0 added interest - a schema change
rehearsed on an emulator first, and no tester has lost data.
```

| Nhịp | Vì sao |
|---|---|
| `Four updates, not one` | Trả lời trực diện đúng lý do trượt của `so_cham_cong` vòng 1 (*0 bản trong 14 ngày*) — số **4** đếm đúng: `1.1.0+3` · `1.2.0+4` · `1.3.0+5` · `1.4.0+6` (không tính `1.0.0+2` là bản mở màn) |
| `1.1.0 let testers settle several debts in one action` | Mẩu feedback #1, tên tính năng thật (`BF-PAY-02`) |
| `1.2.0 tidied away paid-off debts; 1.3.0 added deleting several at once for the same request` | Mẩu feedback #3 — cố tình nối hai bản vào một câu vì cùng trả lời một yêu cầu (`BF-OVW-05` + `BF-DEBT-05`), tiết kiệm ký tự |
| `1.4.0 added interest` | Mẩu feedback #4 (mới) |
| `a schema change rehearsed on an emulator first, and no tester has lost data` | 🔒 **Bắt buộc, đã xác nhận thật 2026-09-23** — không dùng chữ mạnh hơn kiểu `tested on real tester data` vì thực tế là test trên **máy ảo**, không phải máy tester. Nói đúng mức, không thổi phồng |

⛔ **Không nhắc `BF-PAY-03`.** Đây là chủ ý của chủ dự án, không phải sơ suất —
ô 1.4 đã liệt kê nó là feedback nhận được; ô 3.1 chỉ cần không **claim** đã xong
việc chưa xong. Im lặng về một việc chưa làm không phải nói dối; claim nó đã
xong mới là nói dối.

⚠️ **Nếu Google hỏi ngược "còn 1 mẩu feedback (chia tiền) sao không thấy nhắc"**
(khó xảy ra vì họ không đối chiếu ô 1.4 với 3.1 chi tiết đến vậy, nhưng phòng
hờ): đó chính là lý do `4` (không phải claim `100%`) — ô 3.1 không tự nhận đã
giải quyết mọi feedback, chỉ liệt kê việc đã ship.

*(Đếm lại bằng `node -e "console.log([...'...'].length)"` trước khi paste.)*

### 3.2 Vì sao app đã sẵn sàng lên Production — ✅ chốt 2026-09-23

Ba luận điểm kiểm chứng được, đã đậu ở app kia, và **cả ba đều đúng với app
này**:

| Luận điểm | Bằng chứng ở Sổ Ghi Nợ |
|---|---|
| Không có gì nửa vời được ship | Listing chỉ mô tả `BF-*` đã ✅ — xem bảng đối chiếu cuối [play-store-listing/v1.0.0.md](play-store-listing/v1.0.0.md) |
| Listing khớp binary | Không hứa tính năng nào đang khoá sau cờ build |
| Không mất dữ liệu | Đường nâng cấp đã test; `BF-EXP-01`/`02` cho tester tự sao lưu |

**282 ký tự:**

```
Four updates in fourteen days, each answering real feedback, including
interest added last release. The listing only describes features actually
shipped - nothing is half-built or hidden behind a flag. It ran on
testers' phones with real money data through a schema change, no loss.
```

| Nhịp | Vì sao |
|---|---|
| `Four updates in fourteen days, each answering real feedback` | Nối thẳng vào ô 3.1 — nhịp phát hành mà `so_cham_cong` thêm ở lần 2 (đơn lần 1 của họ không có, và đó là chỗ họ trượt) |
| `including interest added last release` | Bằng chứng gần nhất, cụ thể — không phải tính từ chung chung |
| `The listing only describes features actually shipped - nothing is half-built or hidden behind a flag` | Thay cho luận điểm "khoá sau cờ build" của `so_cham_cong` (app đó có chế độ Doanh nghiệp bị khoá thật, app này không có cờ nào tương tự) — nói đúng thực tế của Sổ Ghi Nợ: listing chỉ mô tả `BF-*` đã xong |
| `through a schema change, no loss` | Nhắc đúng rủi ro lớn nhất của bản `1.4.0+6` (đổi `_version`/`backupFormatVersion`) và khẳng định đã qua an toàn — mạnh hơn một câu "không mất dữ liệu" chung chung vì có bối cảnh cụ thể đi kèm |

⚠️ **Không dùng `tested on real tester data`** — đúng như đã xác nhận ở ô 3.1,
migration được diễn tập trên **máy ảo** trước khi build, không phải trên máy
tester. Câu trên chỉ nói "chạy trên máy tester, không mất gì", đúng sự thật
theo hai giai đoạn khác nhau: **test trước** (máy ảo) → **chạy thật** (máy
tester, không sự cố).

*(Đếm lại bằng `node -e "console.log([...'...'].length)"` trước khi paste.)*

---

## ✅ Cả 9 ô đã chốt — 2026-09-23, sẵn sàng nộp

| Ô | Ký tự | Trạng thái |
|---|---|---|
| 1.1 tuyển tester | 271/300 | ✅ |
| 1.2 độ khó tuyển (trắc nghiệm) | — | ✅ "Bình thường" |
| 1.3 tương tác tester | 261/300 | ✅ |
| 1.4 feedback + cách thu | 261/300 | ✅ |
| 2.1 đối tượng | 216/300 | ✅ |
| 2.2 lợi ích | 294/300 | ✅ |
| 2.3 lượt cài (trắc nghiệm) | — | ✅ "0 – 10 nghìn" |
| 3.1 đã sửa gì theo feedback | 269/300 | ✅ |
| 3.2 vì sao sẵn sàng | 282/300 | ✅ |

Trước khi bấm nộp: đếm lại từng ô bằng `node -e "console.log([...'...'].length)"`
ngay trên đúng đoạn sắp paste (Console có thể đổi giới hạn ký tự thật so với
300 giả định), và đối chiếu một lần nữa với bảng "Feedback" ở § Trạng thái đầu
file — 4 mẩu, đúng 5 bản, không mẩu nào bịa.

---

## Sau khi nộp

- Console báo "tối đa 7 ngày". App kia được duyệt **ngay trong ngày nộp** ở
  vòng 2 — nhưng vòng 1 mất 3 ngày để nhận lời từ chối.
- ✅ **Đã bị từ chối vòng 1 (2026-09-25)** đúng như dự đoán: hai lý do *testers not
  engaged* / *didn't act on feedback through updates*. Nguyên văn đã lưu ở § "Vòng 1
  bị từ chối" đầu file; từ đây sửa trên nền cũ và ghi rõ đã đổi gì.
- Nộp lại cần chạy thêm **14 ngày nữa**, và đơn lần 2 có thêm **ô mới**:
  *"Lần này bạn đã làm gì khác đi?"* — ô quan trọng nhất, hỏi thẳng xem bạn có
  hiểu lý do trượt không.
