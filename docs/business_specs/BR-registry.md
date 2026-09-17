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
*Phạm vi*: luật này cấm **app tự** xoá. **Người dùng chủ động** xoá — một khoản, nhiều
khoản đã xong (`BR-49`), hay cả đối tác (`BR-09`) — là hợp lệ, miễn là qua xác nhận
nêu cái gì và bao nhiêu sẽ mất. Chốt 2026-09-17, khi mở `BF-DEBT-05`.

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

## Nhắc nợ & mã QR chuyển tiền

**BR-25** — Mã QR chuyển tiền luôn mã hoá tài khoản của **người NHẬN tiền**, và
người nhận được xác định bởi **chiều nợ** — không bởi việc ai đang bấm nút. Khoản
`cho nợ` → người nhận là **người dùng**. Do đó tính năng nhắc nợ chỉ áp dụng cho
khoản `cho nợ`.
*Vì sao*: đây chính là `BR-03` xuất hiện lại ở tầng đắt nhất. Lấy sai đầu là sinh
ra một tờ giấy hợp lệ mời **chủ nợ** trả tiền cho **con nợ**. Không có gì trong
app báo lỗi được điều đó — mã QR vẫn quét được, số tiền vẫn đúng, chỉ có dòng
tiền là ngược.

**BR-26** — Mọi con số và mọi thông tin tài khoản trên phiếu nhắc nợ phải có
**bản chữ đọc được** ngay cạnh mã QR: tên ngân hàng, số tài khoản, chủ tài khoản,
số tiền, nội dung chuyển khoản.
*Vì sao*: mã QR là thứ **không ai kiểm tra được bằng mắt**. Nếu nó sai hoặc máy
người nhận không quét được, phiếu vẫn phải dùng được để chuyển tay. Bản chữ cũng
là cách duy nhất người dùng tự phát hiện họ điền sai số tài khoản của chính mình.

**BR-27** — ⚠️ **Ngoại lệ có phạm vi của `BR-23`.** Phiếu nhắc nợ **được phép**
rời khỏi máy, với đúng ba điều kiện: (a) do người dùng **chủ động** bấm chia sẻ,
(b) **một** phiếu **một** khoản nợ mỗi lần — không bao giờ cả sổ, (c) phiếu chỉ
chứa dữ liệu của **một** khoản nợ và **một** đối tác, không mang theo thông tin
của đối tác khác.
*Vì sao*: `BR-23` nói dữ liệu không rời máy, và nếu không viết ngoại lệ này ra
thì tính năng nhắc nợ **vi phạm chính nó** — đúng kiểu Auto Backup đã làm tới
2026-08-22, chỉ khác là lần này có chủ ý. Ngoại lệ được viết ở đây để nó là một
quyết định có biên, không phải một chỗ rò rỉ. Việc **sinh** phiếu và mã QR vẫn là
tính toán hoàn toàn cục bộ: app không cần và không được có quyền mạng.

**BR-28** — Danh mục ngân hàng (mã BIN dùng để sinh QR) **nằm trong app**, không
tải về. Hệ quả được chấp nhận: ngân hàng mới hoặc BIN đổi thì phải cập nhật app.
*Vì sao*: tải danh mục về là thêm một lời gọi mạng vào một app mà cả kiến trúc
được dựng để không có nó. Xem [../adr/0003-offline-only.md](../adr/0003-offline-only.md).

## Sao lưu & khôi phục

**BR-29** — ⚠️ **Ngoại lệ thứ hai, có phạm vi, của `BR-23`.** Bản xuất được phép
rời khỏi máy: nó là **toàn bộ sổ**, gửi cho **chính người dùng**.
*Vì sao ghi riêng thay vì gộp vào `BR-27`*: hai ngoại lệ khác nhau ở **cả quy mô
lẫn người nhận** — `BR-27` là *một khoản nợ* cho *người khác*, `BR-29` là *cả sổ*
cho *chính mình*. Gộp lại thành một luật là mở đường cho việc gửi cả sổ cho người
khác mà vẫn "đúng luật". Hai đường xuất phải tách, xem `BR-31`.

**BR-30** — Nhập từ file là **thay thế toàn bộ**, **không trộn**. Sổ hiện tại bị
xoá và trở thành đúng nội dung file.
*Vì sao không trộn*: `BR-06` cho phép hai đối tác trùng tên, nên "hai dòng này có
phải cùng một người" là câu hỏi **không quyết định được**. Trộn thì chỉ có hai kết
cục, và cả hai đều tệ: nhân đôi mọi người, hoặc âm thầm gộp hai người khác nhau
thành một. "Khôi phục" nghĩa là sổ **trở thành** file — giải thích được trong một
câu, và cho ra cùng một kết quả mọi lần chạy.

**BR-31** — Vì `BR-30` phá huỷ dữ liệu, nhập vào một sổ **không rỗng** phải xác
nhận có nêu **cái gì và bao nhiêu** sẽ mất (`BR-09` cùng tinh thần), và phải mời
người dùng **xuất sổ hiện tại ra trước**. Đó là thứ biến một thao tác không hoàn
tác được thành hoàn tác được.

**BR-32** — File nhập phải hợp lệ **toàn bộ** trước khi ghi **dòng đầu tiên**.
Không có nhập một phần.
*Vì sao*: một sổ nửa cũ nửa mới là trạng thái không ai gỡ ra được — người dùng
không biết đã mất gì và không biết đã được gì.

**BR-33** — Tiền trong file vẫn là **số nguyên đồng** (`BR-01`). Một giá trị tiền
có phần thập phân làm **cả file bị từ chối**; hệ thống **không** làm tròn.
*Vì sao*: làm tròn lúc khôi phục là đổi số tiền của người dùng ở đúng lúc họ tin
nhất rằng dữ liệu đang được giữ nguyên. Luật này nằm ở đây chứ không nằm trong
`BR-01` vì nó là luật về **biên của file**, và JSON là chỗ số nguyên hay bị biến
thành số thực nhất.

## Tìm kiếm & lọc

**BR-34** — Tìm kiếm và lọc chỉ đổi **cái người dùng thấy**. Chúng không đổi dữ
liệu, và **không** đổi các tổng: tổng ở Tổng quan luôn là tổng của **cả sổ**.
*Vì sao*: một tổng thay đổi theo bộ lọc là một con số không trả lời được câu hỏi
nào — người dùng không biết mình đang xem tổng của cả sổ hay của một lát cắt, và
hai con số đó khác nhau ở đúng lúc quan trọng.

**BR-35** — Bộ lọc và từ khoá tìm kiếm **không được ghi nhớ** qua lần mở app. Mở
app lên luôn thấy **cả sổ**.
*Vì sao*: một sổ đang bị lọc **trông giống hệt** một sổ bị mất dữ liệu. Người dùng
mở app sau hai tuần, thấy 3 đối tác thay vì 40, và kết luận sai — về app, hoặc về
chính bộ nhớ của họ. Ghi nhớ bộ lọc là đổi một lần bấm thành một cơn hoảng.

**BR-36** — Tìm kiếm **bỏ dấu ở cả hai phía**: gõ không dấu vẫn tìm ra chữ có
dấu, và ngược lại.
*Vì sao*: trên bàn phím tiếng Việt, gõ không dấu là cách gõ mặc định khi tìm kiếm.
App đã vi phạm luật này một lần ở danh mục ngân hàng (2026-08-24): gõ "Ngoai"
không ra Vietcombank, và empty state khi đó **khẳng định sai** rằng app không hỗ
trợ ngân hàng đó. Bài học kèm theo: một empty state viết chắc chắn biến bug tìm
kiếm thành **lời nói dối**.

## Cảnh báo hạn

**BR-37** — Một khoản là **sắp tới hạn** khi còn **≤ 7 ngày** tới hạn trả, **chưa
quá hạn** và **chưa tất toán**. Cửa sổ này **cố định**, không phải cài đặt.
*Vì sao 7 và không phải 3*: cảnh báo này chỉ được **nhìn thấy khi người dùng mở
app**. Chưa có thông báo hẹn giờ nào (`BF-RMD-01`), nên với người mở app mỗi tuần
một lần thì cửa sổ 3 ngày là **vô hình** — họ sẽ chỉ thấy khoản đó lúc nó đã quá
hạn, tức đúng lúc cảnh báo mất hết tác dụng.
*Vì sao cố định*: một cài đặt cho thứ mà không ai có ý kiến gì cho tới lúc bị làm
phiền là một cài đặt không ai đổi và ai cũng phải đọc qua. Con số này sẽ **bớt
quan trọng** khi `BF-RMD-01` có thông báo hẹn giờ — lúc đó mở lại để bàn.

**BR-38** — Thứ tự ưu tiên khi nhiều trạng thái cùng thoả: **đã tất toán** →
**quá hạn** → **sắp tới hạn** → **trả một phần** → **chưa trả**. Chỉ hiển thị
**một** trạng thái, cái đứng trước.
*Vì sao đã tất toán đứng đầu*: `BR-16` — khoản đã trả xong thoát khỏi mọi cảnh báo
hạn, kể cả khi trả muộn. Đặt nó sau "quá hạn" là hiện cảnh báo cho một khoản không
còn việc gì phải làm.
*Vì sao quá hạn trên sắp tới hạn*: `BR-19` — người dùng cần cái phải hành động
trước, và một khoản đã quá hạn thì "sắp tới hạn" là thông tin cũ.

## Thông báo nhắc hạn

**BR-39** — Thông báo là **nhắc trước**, không phải đòi sau. Chỉ hẹn ở hai mốc:
**7 ngày trước hạn** (đúng lúc khoản vào cửa sổ `BR-37`) và **đúng ngày tới hạn**.
Sau khi đã quá hạn thì **không** nhắc nữa.
*Vì sao không nhắc sau*: nhắc lại một khoản đã quá hạn là nhắc người dùng một điều
họ đã biết, mỗi ngày, về một việc họ đang tránh. Đó là cách nhanh nhất để họ tắt
toàn bộ thông báo của app — và mất luôn cả những lời nhắc **có ích**. Cảnh báo trong
app (`BF-DEBT-03`) vẫn hiện khoản quá hạn; nó ở đó khi người dùng sẵn sàng nhìn.

**BR-40** — Thông báo đã hẹn phải bị **huỷ ngay** khi khoản nợ tất toán, bị xoá,
hoặc đổi hạn trả.
*Vì sao đây là luật chứ không phải chi tiết*: một thông báo nhắc trả một khoản
**đã trả xong** không chỉ sai một lần — nó dạy người dùng rằng thông báo của app
không đáng tin, và sau đó **mọi** thông báo đúng cũng bị bỏ qua. Một lần sai làm
hỏng cả kênh.

**BR-41** — Người dùng từ chối quyền thông báo thì tính năng **im lặng tắt**: không
hỏi lại, không banner nhắc nhở, và **mọi cảnh báo trong app vẫn nguyên**. Bật lại
được từ Cài đặt, do người dùng chủ động.
*Vì sao*: xin lại một quyền đã bị từ chối là cách app đánh mất thiện chí nhanh nhất,
và ở app này nó còn vô nghĩa — `BF-DEBT-03` đã hiển thị đủ thông tin về hạn ngay
trong app. Thông báo là **tiện thêm**, không phải điều kiện để dùng sổ.

## Chia một số tiền cho nhiều khoản

**BR-42** — Chia một số tiền cho nhiều khoản vẫn tạo **một lần trả riêng cho mỗi
khoản** (`BR-13`). Sổ **không có** khái niệm "lần trả gộp": người dùng thấy một thao
tác, sổ lưu N lần trả độc lập.
*Vì sao*: giữ `BR-13` nguyên vẹn thì mọi thứ dựng trên nó — số còn lại, trạng thái,
lịch sử từng khoản, xoá từng lần trả — chạy y nguyên, không phải viết lại. Cái giá
phải trả và phải nói thẳng với người dùng: **hoàn tác một lần chia là xoá N lần trả**,
sổ không nhớ chúng từng đi cùng nhau.

**BR-43** — Tổng các phần đã chia phải **đúng bằng** số tiền nhận được. Còn dư chưa
phân bổ thì **không cho lưu** — hoặc đặt phần dư vào một khoản cụ thể, hoặc giảm số
tiền nhận xuống.
*Vì sao*: phần dư không có chỗ nào trong sổ để sống. Nó không thuộc khoản nào, và mô
hình không có khái niệm "tiền treo" (xem [../domain_model.md](../domain_model.md)).
Cho lưu khi còn dư là làm bốc hơi tiền thật ở một chỗ không ai nhìn lại.

**BR-44** — Một lần chia chỉ chạm các khoản của **một đối tác** và **một chiều nợ**.
*Vì sao*: tiền người này trả không trừ nợ người khác, và tiền của chiều này không bù
cho chiều kia — `BR-03` (chiều nằm ở thuộc tính, không ở dấu) và `BR-21` (không tự
bù trừ hai chiều) đã nói điều đó ở tầng dữ liệu; đây là hệ quả ở tầng thao tác.

**BR-45** — Thứ tự các khoản trong một lần chia: **quá hạn** → **sắp tới hạn**
(`BR-37`) → **cũ nhất trước** theo ngày phát sinh. Thứ tự này quyết định **thứ tự
hiển thị** và **khoản nào nhận phần lẻ** (`BR-46`); nó **không** quyết định ai được
trả trước.
*Vì sao quá hạn đứng đầu*: cùng tinh thần `BR-19` — cái đang phải hành động thì nằm
trên cùng tầm mắt.

📌 **Sửa 2026-09-07, và hai bản đọc gần giống nhau mà hành vi khác hẳn.** Bản đầu
của luật này nói thứ tự **ưu tiên chia**: đổ đầy khoản quá hạn trước rồi mới sang
khoản sau. Chủ dự án chốt chia **theo tỉ lệ** (`BR-46`), nên thứ tự không còn quyết
định ai nhận bao nhiêu. Ghi lại để người đọc sau không tưởng đây vẫn là luật ưu tiên.

**BR-46** — Phần chia **gợi ý** tính **theo tỉ lệ số còn lại**: khoản còn nợ nhiều
hơn nhận phần lớn hơn, và **mọi** khoản còn nợ đều nhận một phần. Làm tròn **xuống**
tới đồng (`BR-01`); phần lẻ còn thừa dồn vào khoản **đầu tiên còn chỗ nhận** theo
`BR-45`, để tổng các phần chia bằng đúng số tiền nhận (`BR-43`).
*Đây là đề xuất, không phải ràng buộc*: người dùng tích chọn khoản nào tham gia và
sửa từng số, và số được lưu luôn là số cuối cùng người dùng thấy trên màn hình. Ngoài
đời người trả tiền hay chỉ định rõ "số này trả cho khoản tháng 7", và một cuốn sổ ghi
lại sự thật thì không được cãi lại thoả thuận đó.
⚠️ **Hệ quả phải biết trước**: trả một phần tổng nợ thì **không khoản nào tất toán**
— mọi khoản cùng lùi lại một ít. Đó là cái người dùng nhìn thấy, và là cái giá của
việc không khoản nào bị bỏ qua. Chủ dự án chốt 2026-09-07 sau khi được nêu rõ điểm này.

## Thu gọn thứ đã xong

**BR-47** — Thứ đã xong (`BR-48`) chỉ được **thu gọn** dưới một dòng **có đếm** —
"Đã sạch nợ · 3 người", "Đã tất toán · 8 khoản" — mở ra được bằng **một** chạm.
Nó **không bao giờ** biến mất khỏi danh sách. Mở app lên luôn thu gọn lại (trạng thái
mở không ghi nhớ). Khi đang có từ khoá tìm kiếm thì **không gom**: mọi thứ khớp từ
khoá hiện ra như nhau.
*Vì sao có đếm, không ẩn hẳn*: `BR-35` — một sổ trông thiếu người thì trông giống
hệt một sổ mất dữ liệu. Dòng đếm là thứ biến "khuất" thành "gọn".
*Nó áp `BR-35` thế nào*: `BR-35` nói mở app lên "luôn thấy cả sổ". Với thu gọn, "cả
sổ" nghĩa là **mọi người và mọi khoản đều được đếm và tới được trong một chạm** —
không phải mọi dòng đều bày ra. Ghi rõ vì đây là chỗ hai luật chạm nhau, chốt
2026-09-15.
*Vì sao tìm kiếm tắt việc gom*: người gõ một cái tên là đang tìm **người đó**. Bắt họ
mở thêm một nhóm mới thấy kết quả là làm tìm kiếm trả lời sai câu hỏi.

**BR-48** — "Đã xong" nghĩa là:
- **một khoản**: đã tất toán **và không trả dư**;
- **một đối tác**: có **ít nhất một** khoản, và **mọi** khoản ở **cả hai chiều** đều
  đã xong theo nghĩa trên.

Đối tác **chưa có khoản nào** không phải "đã xong".
*Vì sao loại trả dư*: khoản trả dư có số còn lại **âm** — một khoản tiền còn treo
giữa hai người. Thu nó vào chỗ khuất là phiên bản nhẹ của đúng thứ `BR-15` cấm: làm
mất tiền của người dùng một cách im lặng.
*Vì sao loại người chưa có khoản*: *chưa từng nợ* khác *đã trả xong*. Thêm một người
rồi thấy người đó biến vào nhóm "đã sạch nợ" thì trông như app nuốt mất người vừa thêm.

## Xoá nhiều khoản

**BR-49** — Xoá nhiều khoản cùng lúc chỉ nhận khoản **đã xong** (`BR-48`) và chỉ
trong sổ của **một** đối tác. Khoản còn nợ và khoản trả dư không bao giờ vào được
lựa chọn — chúng chỉ xoá được từng khoản một, qua xác nhận riêng của chúng.
*Vì sao chỉ đã xong*: khoản đã xong không còn đồng nào treo giữa hai người, nên xoá
nó chỉ mất **lịch sử**, không mất **tiền**. Khoản trả dư thì còn (`BR-15`): cuốn nó
vào một loạt xoá là làm mất tiền mà không ai nhìn thấy.
*Vì sao một đối tác*: xác nhận phải đọc được trong một lần nhìn. Một loạt xoá trên cả
sổ nêu số khoản của hàng chục người là một con số không ai kiểm được. Chốt 2026-09-17.

**BR-50** — Xác nhận xoá nhiều khoản phải nêu: **số khoản**, **số lần trả** sẽ mất
theo, và **tổng gốc tách theo chiều**; phải nói không hoàn tác được và mời **xuất
sổ ra trước** (`BR-31` cùng tinh thần). Khi các khoản đang chọn là **mọi** khoản của
đối tác, xác nhận hỏi thêm có **xoá luôn đối tác** không — **mặc định là không**.
*Vì sao tách theo chiều*: cộng gốc cho vay với gốc đi vay thành một số là con số
không mang nghĩa gì, và trừ nhau thì còn tệ hơn (`BR-21`).
*Vì sao mặc định không xoá đối tác*: `BR-08` — app không tự bỏ một người khỏi sổ.
Người dùng được **hỏi**, không bị **quyết thay**. Chốt 2026-09-17.

**BR-51** — Xoá nhiều khoản là **một** thao tác: xoá hết, hoặc không xoá gì.
*Vì sao khác `BF-PAY-02`*: tất toán nhiều khoản giữ lại lần trả đã ghi được khi một
khoản sau lỗi, vì mỗi lần trả là một giao dịch thật. Xoá thì ngược lại: xoá được một
nửa thì thứ người dùng vừa xác nhận không còn khớp với thứ đã xảy ra, và không có bản
nào để đối chiếu xem nửa nào đã mất (`BR-32` cùng tinh thần).
