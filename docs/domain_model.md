# Domain model — nghiệp vụ Sổ Ghi Nợ

Tầng **nghiệp vụ thuần**, ổn định, không nhắc tên file/class cụ thể. Đây là
file `specs/<feature>/requirements.md` phải link tới thay vì chép lại. Nếu một
requirement mâu thuẫn với file này → dừng và bàn, đừng tự implement theo
requirement.

## Bài toán

Một người muốn biết: *tôi đang cho ai nợ bao nhiêu, và tôi đang nợ ai bao
nhiêu.* Hết. Không kế toán, không hoá đơn, không nhiều người dùng, không đồng
bộ. Dữ liệu nằm trên máy, sống chết cùng cái máy đó.

## 3 khái niệm

### `Contact` — đối tác

Một người có quan hệ nợ với người dùng. Không phải "khách hàng", không phải
"người nợ" — vì **cùng một người có thể vừa nợ mình vừa cho mình nợ**, ở hai
khoản khác nhau, cùng lúc. Đặt tên theo vai (`Debtor`/`Creditor`) là sai mô
hình ngay từ đầu.

- Tên là bắt buộc. Không có gì khác là bắt buộc — kể cả số điện thoại.
- Không có ràng buộc trùng tên. Hai người cùng tên "Anh Tuấn" là chuyện thật;
  chặn nó gây hại nhiều hơn lợi.

### `Debt` — khoản nợ

Một lần phát sinh nợ. Có **chiều** (`direction`), và chiều là thuộc tính quan
trọng nhất của toàn hệ thống:

| `direction` | Nghĩa | Người dùng thấy | Vai trò |
|---|---|---|---|
| `lend` | Tôi cho người đó vay | *phải thu* / *cho nợ* | Tài sản |
| `borrow` | Tôi vay người đó | *phải trả* / *đang nợ* | Nghĩa vụ |

- `principal` — số tiền gốc, **số nguyên đồng, luôn dương**. Chiều nằm ở
  `direction`, KHÔNG ở dấu của số tiền. Một `principal` âm là dữ liệu sai, không
  phải "nợ chiều ngược lại".
- `date` — ngày phát sinh. Bắt buộc.
- `dueDate` — hạn trả. **Tuỳ chọn**, và `null` là giá trị hợp lệ, phổ biến, có
  nghĩa rõ ràng: "không có hạn". Không được tự gán mặc định.
- `note` — tuỳ chọn.

Một khoản nợ **không bao giờ đổi chiều** sau khi tạo. Nếu người dùng ghi sai
chiều, đó là sửa dữ liệu sai (xoá/sửa), không phải một nghiệp vụ "đảo chiều".

### `Payment` — lần trả

Một lần trả tiền cho **đúng một** khoản nợ. Nợ trả nhiều lần là trường hợp
thường, không phải ngoại lệ.

- `amount` — số nguyên đồng, luôn dương. Chiều lấy từ khoản nợ cha.
- `date` — bắt buộc. **Có thể sau `dueDate`** (trả muộn) và **có thể trước
  `date` của khoản nợ** nếu người dùng nhập sai — nghiệp vụ không cấm, nhưng
  UI nên cảnh báo.
- Không có `Payment` mồ côi: xoá khoản nợ thì các lần trả của nó mất theo.

## Giá trị dẫn xuất — chỉ có một công thức cho mỗi thứ

Đây là phần dễ sai nhất và là lý do mọi phép tính phải nằm ở một chỗ duy nhất
(`lib/utils/debt_calc.dart`), không phải tính lại trong widget hay SQL.

```
paid(debt)       = Σ amount của mọi Payment thuộc debt
remaining(debt)  = principal − paid(debt)          // có thể ÂM nếu trả dư
status(debt)     = settled  nếu remaining ≤ 0
                 = open     nếu paid == 0
                 = partial  nếu 0 < paid < principal
isOverdue(debt)  = status ≠ settled
                   ∧ dueDate ≠ null
                   ∧ dueDate < hôm nay          // so sánh THEO NGÀY
```

Với một đối tác:

```
receivable(contact) = Σ remaining của các debt lend chưa settled
payable(contact)    = Σ remaining của các debt borrow chưa settled
balance(contact)    = receivable − payable
                      // > 0 : họ nợ mình
                      // < 0 : mình nợ họ
                      // = 0 : sạch nợ (hoặc bù trừ vừa khít)
```

Toàn sổ: `netPosition = Σ balance(mọi contact)`.

## 5 quy tắc biên — hỏi lại nếu một spec không nói tới

1. **Trả dư** (`amount` > `remaining`): nghiệp vụ **cho phép**, vì nó xảy ra
   thật (trả chẵn tiền, cộng lãi ngoài sổ). `remaining` âm, `status` là
   `settled`. UI phải **cảnh báo, không chặn**. Tuyệt đối không kẹp
   (`clamp`) `remaining` về 0 trong lúc tính — làm vậy là làm mất tiền của
   người dùng một cách im lặng.
2. **Khoản nợ đã tất toán vẫn tính vào tổng quá hạn?** Không. `settled` thoát
   khỏi mọi cảnh báo hạn, kể cả khi trả sau hạn.
3. **Đến hạn hôm nay đã là quá hạn?** Chưa. Quá hạn là `dueDate < hôm nay`,
   so sánh theo ngày (bỏ giờ). Dùng `DateTime.now()` nguyên vẹn để so là bug.
4. **Bù trừ hai chiều với cùng một người**: `balance` bù trừ để hiển thị, nhưng
   **không** tự động tất toán các khoản nợ đối ứng. A nợ tôi 1tr và tôi nợ A
   500k là **hai khoản nợ còn sống**, chỉ là số dư hiển thị 500k. Tự động bù
   trừ ở tầng dữ liệu là xoá lịch sử.
5. **Đối tác không còn nợ gì** vẫn giữ trong danh bạ, không tự xoá. Lịch sử là
   giá trị chính của app này.

## Cố tình KHÔNG có trong mô hình

Mỗi dòng dưới đây là một quyết định, không phải một việc chưa làm:

- **Lãi suất** — *đã đổi 2026-09-21*: `BF-DEBT-04` thêm lãi như một mô hình riêng (bảng
  `interest_terms`, lãi là giá trị dẫn xuất, ngoại lệ hẹp của `BR-01`); xem
  [adr/0005-interest-model.md](adr/0005-interest-model.md). Lý do cũ vẫn đúng: sinh lãi
  cần lịch tính, ngày chốt, cách làm tròn — một mô hình
  riêng, không phải một cột thêm vào `Debt`.
- **Nhiều loại tiền trên cùng một sổ**. Có `currencyCode` trong cài đặt để đổi
  nhãn hiển thị, nhưng mọi số trong DB cùng một đơn vị. Cộng hai loại tiền
  khác nhau ra một `netPosition` là vô nghĩa.
- **Một `Payment` trải trên nhiều khoản nợ**. Cần bảng nối và luật phân bổ; giá
  trị thêm không đáng.
- **Tài khoản, đăng nhập, đồng bộ, chia sẻ sổ**. Xem
  [adr/0003-offline-only.md](adr/0003-offline-only.md).
