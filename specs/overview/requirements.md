# Requirements — `overview`

> **Nghiệp vụ**: [`BF-OVW-01` — Tổng quan số dư](../../docs/business_specs/BF-OVW-01-tong-quan-so-du.md)
> **Phủ các tiêu chí**: `AC-OVW-01-01` … `AC-OVW-01-09` (toàn bộ — nhưng phần lớn
> đã có sẵn trong code foundation, xem bảng dưới)
> **Để lại cho lát cắt sau**: không còn `AC-*` nào của `BF-OVW-01`. Main Flow
> **bước 5** (chạm một phần → danh sách chi tiết) **không có `AC-*` nào** — đó là
> một khoảng trống của file `BF-*`, xem "Open Questions".

## Overview

`lib/features/overview/overview_screen.dart` và `ledgerSummaryProvider` **đã tồn
tại** từ foundation, dựng trước khi có spec này. Lát cắt này **không viết lại màn
hình** — nó đối chiếu code hiện có với từng `AC-OVW-01-*` rồi chỉ lấp phần thiếu.
Kết quả audit (đọc code, không tin
[docs/feature-status.md](../../docs/feature-status.md)):

| `AC-*` | Hiện trạng | Còn phải làm |
|---|---|---|
| `-01` | 🟡 phần lớn — có số dư ròng + hai tổng thành phần, số đúng | Tổng *phải trả* đang render bằng **màu phải thu**: `MoneyText(direction: null)` suy màu từ dấu, mà tổng luôn dương → luôn xanh. Nhãn chữ đúng nên không vi phạm Rule 4, nhưng màu đang nói ngược nhãn |
| `-02` | ✅ đủ | — `_NetBalanceCard` nêu chiều bằng chữ, `MoneyText(signed: true)` |
| `-03` | 🟡 phần lớn — `_FirstRunEmpty` giải thích app, không hiện "0 đ" | **Không có hành động đầu tiên** ở giữa màn hình (`EC-01` đòi). Ngoài ra điều kiện `contacts.valueOrNull?.isEmpty ?? true` coi "đang tải" là "trống" |
| `-04` | ✅ đủ về câu chữ | Câu "Hai chiều đang bù trừ vừa khít" đang áp cho **mọi** `net == 0`, tức là nó chiếm luôn ca của `-09` |
| `-05` | ✅ đủ, có test | — `DebtCalc._sumRemaining` chỉ cộng `left > 0`; `debt_calc_test.dart` đã có ca "khoản TRẢ DƯ không kéo tổng của khoản khác xuống". **Không tính lại ở lát cắt này** |
| `-06` | ✅ đủ, có test | — `DebtCalc.isOverdue` so `isBefore(dateOnly(today))` |
| `-07` | ✅ đủ, có test | — |
| `-08` | ✅ đủ về cơ chế | `ledgerSummaryProvider` là `Provider` watch hai `AsyncNotifier`; notifier reload sau mỗi write. **Chưa có test nào chốt lại** |
| `-09` | ❌ **thiếu** | Sổ đã tất toán hết dùng **chung câu chữ** với `-04` ("bù trừ vừa khít" — sai sự thật), và không có đường vào lịch sử |

Ba sự thật khác nhau — **sổ chưa có khoản nợ nào**, **mọi khoản đã tất toán**,
**hai chiều bù trừ ra 0** — hiện chỉ được phân biệt thành **hai** nhánh. Lát cắt
này tách thành ba (bốn, tính cả trạng thái thường) và lấp hai lỗ khác mà audit tìm
ra:

- **`EC-08` — qua nửa đêm**: `ledgerSummaryProvider` gọi `todayDateOnly()` **trong
  thân provider**. Thân đó chỉ chạy lại khi `debtsProvider`/`paymentsProvider` đổi,
  nên nếu app mở qua nửa đêm mà không có write nào, số khoản quá hạn **đóng băng
  theo ngày lúc tính lần cuối** — `AC-OVW-01-06`/`-07` sai từ 00:00 hôm sau.
- **`AC-OVW-01-08` chưa có test**, và nó là thứ dễ mất nhất: chỉ cần một người thêm
  một notifier cache tổng là cơ chế này chết mà không báo lỗi ở đâu.

**Dừng ở đâu**: dừng ở đọc và hiển thị. Không màn hình mới, không bộ lọc, không cột
DB, không nghiệp vụ ghi.

## User Stories

- Là **người dùng**, tôi muốn **mở app và đọc được một con số duy nhất** để **biết
  ngay tính chung lại tôi đang được nợ hay đang nợ, không phải cộng nhẩm**.
- Là **người dùng có sổ đang bằng 0**, tôi muốn **biết vì sao nó bằng 0** để
  **không nhầm "hai khoản 5 triệu đối ứng" với "tôi chẳng nợ ai"**.
- Là **người dùng vừa trả xong hết nợ**, tôi muốn **màn hình nói khác với lúc sổ
  còn trống** để **tin rằng lịch sử của tôi vẫn còn và vẫn vào được**.
- Là **người dùng để app mở qua đêm**, tôi muốn **số khoản quá hạn đúng theo hôm
  nay** để **không hành động theo con số của ngày hôm qua**.

## Acceptance Criteria (EARS)

**REQ-1**: IF sổ **không có khoản nợ nào** THEN hệ thống SHALL hiển thị trạng thái
"sổ chưa có gì" — giải thích app dùng để làm gì trong một câu và đặt **một hành
động chính ở giữa màn hình** mời ghi khoản nợ đầu tiên — và SHALL **không** hiển
thị số dư `0 đ` như một con số thật.

**REQ-1.1**: WHILE danh sách khoản nợ hoặc lần trả **chưa tải xong**, hệ thống
SHALL hiển thị trạng thái đang tải, và SHALL **không** hiển thị trạng thái "sổ
chưa có gì".

**REQ-2**: IF sổ **có** khoản nợ nhưng **cả** tổng phải thu **và** tổng phải trả
bằng 0 THEN hệ thống SHALL nói rõ đây là "mọi khoản đã tất toán", bằng câu chữ
**khác** cả REQ-1 và REQ-3, và SHALL kèm một đường vào lịch sử sổ nợ.

**REQ-3**: IF tổng phải thu **bằng** tổng phải trả và **cả hai lớn hơn 0** THEN hệ
thống SHALL nói rõ số dư ròng 0 là do **bù trừ hai chiều** và các khoản hai bên vẫn
còn sống (`BR-21`), bằng câu chữ khác REQ-1 và REQ-2.

**REQ-4**: WHEN sổ có số dư ròng khác 0 THEN hệ thống SHALL hiển thị số dư ròng đó
là **con số nổi bật duy nhất** của màn hình (đúng một `MoneySize.display`), kèm
chiều của nó **bằng chữ** — không chỉ bằng màu, không chỉ bằng dấu.

**REQ-5**: WHILE màn hình đang hiển thị dữ liệu, hệ thống SHALL hiển thị **cả hai**
tổng thành phần *phải thu* và *phải trả*, cùng cỡ chữ với nhau và nhỏ hơn số dư
ròng, và SHALL **không ẩn** một tổng chỉ vì nó bằng 0 (AF-01).

**REQ-5.1**: WHEN một tổng thành phần được render THEN hệ thống SHALL cho **màu**
của nó khớp với chiều mà nhãn của nó nói — tổng phải trả không được mang màu phải
thu.

**REQ-6**: WHEN màn hình hiển thị phần "cần chú ý" THEN hệ thống SHALL lấy số khoản
quá hạn từ `utils/debt_calc.dart`, so sánh **theo ngày**: đến hạn hôm nay chưa quá
hạn, đến hạn hôm qua thì quá hạn.

**REQ-6.1**: WHEN ngày hệ thống đổi trong lúc app đang mở (qua nửa đêm, hoặc app
quay lại từ nền sang một ngày mới) THEN hệ thống SHALL tính lại số khoản quá hạn
theo **ngày hiện tại lúc đọc**, không cần một thao tác ghi nào và không cần mở lại
app (`EC-08`).

**REQ-6.2**: IF không có khoản nào quá hạn THEN hệ thống SHALL trình bày đó là **tin
tốt**, và SHALL **không** dùng trạng thái rỗng kiểu "chưa có dữ liệu" cho ca này
(`EC-03`).

**REQ-7**: WHEN một khoản nợ / lần trả được ghi, sửa hoặc xoá ở luồng khác THEN số
dư ròng và hai tổng thành phần ở đây SHALL phản ánh trạng thái mới ngay, không cần
mở lại app.

**REQ-7.1**: WHILE các con số được dẫn xuất, hệ thống SHALL dẫn xuất chúng từ dữ
liệu đã nạp trong bộ nhớ qua `utils/debt_calc.dart`, và SHALL **không** có nguồn
thứ hai cho cùng một con số — không `SELECT SUM(...)`, không notifier cache tổng.

## Traceability

| REQ | Trace về | Ghi chú |
|---|---|---|
| REQ-1 | `AC-OVW-01-03` | `EC-01`. Phần "hành động đầu tiên" là phần đang thiếu |
| REQ-1.1 | `AC-OVW-01-03` | Đang tải ≠ trống; sửa điều kiện `?? true` hiện tại |
| REQ-2 | `AC-OVW-01-09` | Ca **duy nhất** code hiện tại chưa phân biệt |
| REQ-3 | `AC-OVW-01-04` | `BR-21`, `EC-02`. Câu chữ đã đúng, chỉ cần thu hẹp điều kiện |
| REQ-4 | `AC-OVW-01-01`, `AC-OVW-01-02` | Một `MoneySize.display` mỗi màn hình |
| REQ-5 | `AC-OVW-01-01` | AF-01: không ẩn tổng bằng 0 |
| REQ-5.1 | `AC-OVW-01-01`, `AC-OVW-01-02` | Lỗi màu hiện có; Rule 4 |
| REQ-6 | `AC-OVW-01-06`, `AC-OVW-01-07` | `BR-19`, `BR-20`. Đã đúng trong `DebtCalc.isOverdue` |
| REQ-6.1 | `AC-OVW-01-06`, `AC-OVW-01-07` | `EC-08` — **chưa** đúng trong code hiện tại |
| REQ-6.2 | `AC-OVW-01-06`, `AC-OVW-01-07` | `EC-03`. Đã đúng; lát cắt này chỉ chốt bằng test |
| REQ-7 | `AC-OVW-01-08` | Cơ chế đã đúng; thiếu test |
| REQ-7.1 | `AC-OVW-01-05`, `AC-OVW-01-08` | `BR-22`; Rule 2 + [architecture.md](../../docs/architecture.md) quy tắc 1 & 2 |

Không có `REQ-x` nào không trace được về một `AC-*`. Ngược lại, hai thứ trong file
`BF-*` **không có `AC-*`** nên **không** sinh REQ ở đây: Main Flow bước 5 và
`EC-06`. Cả hai nêu ở "Open Questions" / "Out of Scope", không lặng lẽ giữ.

## Out of Scope

- **Main Flow bước 5 — chạm một phần để đi tới danh sách chi tiết tương ứng.**
  `BF-OVW-01` không có `AC-*` nào cho việc này, nên implement nó ở đây là scope
  creep. Hai đường điều hướng **duy nhất** trong lát cắt này là hai đường mà
  `AC-OVW-01-03` và `AC-OVW-01-09` gọi tên: hành động đầu tiên khi sổ trống, và
  đường vào lịch sử khi mọi khoản đã tất toán. Xem Open Questions #1.
- **Bộ lọc / tìm kiếm** — `BF-OVW-03`, v1.1. (`ledgerFilterProvider` đang là code
  chết, chưa ai đọc; lát cắt này không chạm.)
- **Màn hình chi tiết đối tác / danh sách khoản nợ / chi tiết khoản nợ** —
  `BF-OVW-02`.
- **Cảnh báo "sắp đến hạn"** — `BF-DEBT-03`, v1.1. Ở v1.0 phần "cần chú ý" chỉ đếm
  khoản **đã** quá hạn.
- **Đổi đơn vị tiền** (`formatMoney` còn hardcode `đ`) — `BF-SET-01`.
- **`EC-06` — số tiền rất lớn**: không có `AC-*`, và `MoneyText` đã đặt
  `maxLines: 1` + `TextOverflow.ellipsis` cho mọi cỡ, nên không có việc phải làm.
  Ghi ra để rõ là đã rà, không phải bỏ sót.
- **Không đổi schema, không cột mới, không migration.** Lát cắt này thuần đọc.

Bốn ranh giới tiền bắt buộc rà (`/spec-new` bước 3) — lát cắt này **không thêm phép
tính tiền nào**, nó dựa vào `debt_calc.dart` đã có:

- **Trả một phần** (`BR-14`): khoản `partial` góp đúng `remaining` của nó vào tổng
  qua `DebtCalc._sumRemaining`. Không cần nhánh riêng ở màn hình này.
- **Trả dư** (`BR-15`, `BR-22`): `remaining` âm **không** bị kẹp về 0, và
  `_sumRemaining` chỉ cộng phần `> 0` nên nó không kéo tổng xuống —
  `AC-OVW-01-05`, đã có test. Lát cắt này **không** được tính lại.
- **Trả quá hạn** (`BR-16`): khoản đã tất toán thoát cảnh báo hạn, kể cả trả muộn —
  đã nằm trong `DebtCalc.isOverdue`.
- **Nợ hai chiều cùng một người** (`BR-21`): net toàn sổ bù trừ **để hiển thị**;
  không tự tất toán khoản đối ứng nào. Đây chính là REQ-3.

## Open Questions

1. **Main Flow bước 5 không có `AC-*` — khoảng trống của file `BF-OVW-01`.** File
   nghiệp vụ mô tả "người dùng chạm vào một phần bất kỳ để đi tới danh sách chi tiết
   tương ứng" ở bước 5, nhưng `AC-OVW-01-01`…`-09` không có tiêu chí nào cho nó. Đề
   nghị thêm `AC-OVW-01-10` vào file `BF-*` (đích đến của từng phần: net → ?, phải
   thu → ?, phải trả → ?, quá hạn → ?) rồi làm ở một lát cắt riêng. Chưa làm ở đây.
2. **"Sổ có đối tác nhưng chưa có khoản nợ nào" không có `AC-*`**: `AC-OVW-01-03`
   nói "chưa có đối tác nào", `EC-01` nói "sổ hoàn toàn trống". Lát cắt này chọn
   phân loại theo **số khoản nợ** (`debtCount == 0` → trạng thái "chưa có gì"), bất
   kể có bao nhiêu đối tác, và viết câu chữ về *khoản nợ* chứ không về *người* — vì
   sổ có 3 người mà chưa khoản nợ nào thì câu trả lời cho "tôi được nợ hay đang nợ"
   vẫn là "chưa có gì trong sổ", và nó **không phải** "đã tất toán". Xác nhận cách
   phân loại này, hoặc thêm một `AC-*` riêng cho ca đó.
3. **Hành động đầu tiên của `AC-OVW-01-03` đi đâu bây giờ?** `BF-DEBT-01` (ghi khoản
   nợ) chưa implement nên không có form nào để mở. Đề nghị tạm: nhãn "Ghi khoản nợ
   đầu tiên", đích là tab **Sổ nợ** (điểm vào duy nhất đang tồn tại), đổi đích sang
   form ghi nợ khi `BF-DEBT-01` xong. Chấp nhận không?
4. **Sửa màu tổng phải trả (REQ-5.1) sẽ kéo theo một dấu.** Cách rẻ nhất là truyền
   `direction:` cho `MoneyText`, nhưng khi đó nó render `−1.000.000 đ` thay vì
   `1.000.000 đ` — đúng ý đồ "ba lớp mã hoá" của widget, nhưng ngược comment hiện có
   trong `overview_screen.dart` ("dấu + trên một subtotal đọc như nhiễu"). Chọn (a)
   chấp nhận dấu, hay (b) thêm cho `MoneyText` một chế độ "màu theo chiều, không
   dấu"? Design giả định **(a)** vì nó không sửa widget dùng chung.
5. **`_RootShell` đang giữ tab index bằng `setState`** — đúng theo Rule 7. Nhưng hai
   đường điều hướng của `AC-OVW-01-03`/`-09` là lệnh phát ra **từ màn hình khác**,
   nên cần một chỗ chia sẻ (`StateProvider<int>`, decision tree case 4). Xác nhận
   việc dời tab index sang provider là chấp nhận được, hay muốn dùng
   `Navigator.push(MaterialPageRoute(...))` đẩy `ContactsScreen` lên trên shell?
6. **`ledgerFilterProvider` là code chết** (khai báo trong `app_providers.dart`,
   không ai đọc). Nó thuộc `BF-OVW-03` (v1.1). Để nguyên, hay xoá cho khỏi gợi ý
   sai? Lát cắt này không chạm vào nó.
</content>
</invoke>
