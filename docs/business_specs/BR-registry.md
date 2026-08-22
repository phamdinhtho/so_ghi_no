# BR registry — luật nghiệp vụ dùng chung

Nguồn sự thật duy nhất cho mọi `BR-<nn>`. File `BF-*` **dẫn mã** về đây và phát
biểu lại một dòng; không copy nguyên văn.

Vì sao tập trung: luật ở app này xuyên tính năng. "Tiền là số nguyên đồng" đúng
ở màn hình ghi nợ, màn hình trả nợ, màn hình tổng quan và cả lúc xuất file. Chép
nó vào 4 file là tạo ra 4 bản có thể lệch nhau, và cái lệch đó không có gì phát
hiện được.

Mã không bao giờ dùng lại. Luật bị bỏ thì để lại dòng, đánh `❌ đã bỏ` kèm lý do.

## Tiền

**BR-01** — Mọi giá trị tiền là **số nguyên, đơn vị đồng**. Không có phần thập
phân ở bất kỳ đâu: nhập, lưu, tính, hiển thị, xuất file.
*Vì sao*: VND thực tế không dùng đơn vị nhỏ hơn đồng, và số thực làm phép so
"đã trả hết chưa" sai một cách khó phát hiện. Xem
[../adr/0002-money-as-int.md](../adr/0002-money-as-int.md).

**BR-02** — Số tiền người dùng nhập vào (gốc khoản nợ, số tiền trả) phải
**dương**. Số 0 và số âm bị từ chối ngay tại chỗ nhập, không đợi tới lúc lưu.

**BR-03** — Chiều nợ nằm ở thuộc tính **chiều**, không nằm ở dấu của số tiền. Một
khoản nợ có số tiền âm là dữ liệu sai, không phải "nợ chiều ngược lại".

**BR-04** — Không cộng hai đơn vị tiền khác nhau vào một tổng. Cài đặt đơn vị
tiền chỉ đổi **nhãn hiển thị**; mọi con số trong sổ cùng một đơn vị.

## Đối tác

**BR-05** — Đối tác chỉ bắt buộc có **tên**. Mọi thông tin khác (điện thoại, ghi
chú) là tuỳ chọn.

**BR-06** — **Cho phép** hai đối tác trùng tên. Hai người cùng tên là chuyện
thật; chặn nó gây hại nhiều hơn lợi.

**BR-07** — Một đối tác có thể **đồng thời** nợ người dùng và được người dùng
nợ, ở hai khoản khác nhau. Đối tác không có "vai" cố định.

**BR-08** — Đối tác đã sạch nợ **vẫn giữ** trong sổ, không tự xoá. Lịch sử là giá
trị chính của app này.

**BR-09** — Xoá đối tác thì xoá theo **toàn bộ** khoản nợ và lần trả của họ. Đây
là mất dữ liệu thật, không hoàn tác được, không có bản sao trên server — nên phải
xác nhận có nêu **số lượng và số tiền** sẽ mất.

## Khoản nợ

**BR-10** — Khoản nợ **không bao giờ đổi chiều** sau khi tạo. Ghi sai chiều là
sửa dữ liệu sai (sửa hoặc xoá rồi ghi lại), không phải một nghiệp vụ "đảo chiều".

**BR-11** — Hạn trả là **tuỳ chọn**. "Không có hạn" là giá trị hợp lệ và phổ
biến, hệ thống **không** được tự gán một hạn mặc định — làm vậy là tự sinh ra
những khoản quá hạn không có thật.

**BR-12** — Ngày phát sinh khoản nợ là bắt buộc, và **được phép** là ngày trong
quá khứ (người dùng ghi bù sổ cũ).

## Trả nợ

**BR-13** — Một lần trả thuộc về **đúng một** khoản nợ. Không có lần trả nào trải
trên nhiều khoản.

**BR-14** — Trả nhiều lần cho một khoản nợ là **trường hợp thường**, không phải
ngoại lệ. Mọi hiển thị trạng thái phải có nhánh "trả một phần".

**BR-15** — **Trả dư được phép**: số tiền trả có thể vượt số còn lại. Hệ thống
**cảnh báo, không chặn**, và số còn lại thành số âm. Tuyệt đối không kẹp số còn
lại về 0 — làm vậy là làm mất tiền của người dùng một cách im lặng.

**BR-16** — Trả **sau hạn** được phép và không bị chặn. Khoản nợ đã tất toán thì
thoát khỏi mọi cảnh báo hạn, kể cả khi nó được trả muộn.

**BR-17** — Xoá một lần trả làm thay đổi số dư, nên phải xác nhận.

## Trạng thái & số dư

**BR-18** — Trạng thái khoản nợ là **dẫn xuất**, không lưu: `đã tất toán` nếu số
còn lại ≤ 0; `chưa trả` nếu chưa trả đồng nào; còn lại là `trả một phần`.

**BR-19** — `Quá hạn` **thắng** các trạng thái khác khi cùng lúc thoả. Một khoản
trả một phần mà quá hạn thì hiển thị là quá hạn, vì đó là cái người dùng cần
hành động.

**BR-20** — Quá hạn so sánh **theo ngày**, bỏ giờ. Khoản đến hạn **hôm nay chưa
phải** quá hạn.

**BR-21** — Số dư của một đối tác **bù trừ** hai chiều để hiển thị, nhưng hệ
thống **không** tự tất toán các khoản đối ứng. A nợ 1tr và người dùng nợ A 500k
là **hai khoản còn sống**, chỉ là số dư hiển thị 500k. Tự động bù trừ ở tầng dữ
liệu là xoá lịch sử.

**BR-22** — Khoản đã tất toán **không** đóng góp vào tổng phải thu / phải trả. Và
một khoản trả dư **không** trừ vào tổng: số còn lại âm của nó là chuyện của riêng
khoản đó, không phải khoản giảm nợ của người khác.

## Dữ liệu & quyền riêng tư

**BR-23** — Dữ liệu **không rời khỏi máy**. Không gửi đi đâu, không tài khoản,
không đồng bộ. Xem [../adr/0003-offline-only.md](../adr/0003-offline-only.md).

⚠️ Luật này tính cả **kênh của hệ điều hành**, không chỉ code của app. Android
Auto Backup bật mặc định và đẩy dữ liệu app lên Google Drive mà **không cần app
xin quyền nào** — app từng vi phạm chính BR-23 theo đúng đường đó cho tới
2026-08-22. Một danh sách quyền sạch không chứng minh được luật này.

**BR-24** — Vì BR-23, **mất máy là mất sổ**. Do đó người dùng phải luôn có đường
tự xuất dữ liệu ra file và tự giữ — đây là nghĩa vụ của sản phẩm, không phải
tính năng phụ.
