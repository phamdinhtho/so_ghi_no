# BF-OVW-05 — Gọn sổ: thu gọn thứ đã xong

> **Version**: v1.3 · **Trạng thái**: 📄 có spec
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `Contact`, `Debt`

## 1. Business Goal

Một cuốn sổ ghi nợ dùng lâu sẽ đầy **những thứ đã xong**: người đã trả sạch, khoản
đã tất toán từ mấy tháng trước. App cố tình giữ lại hết (`BR-08` — lịch sử là giá
trị chính), nên sổ chỉ dài thêm, và thứ người dùng cần nhìn mỗi ngày — **ai còn
nợ** — bị đẩy xuống giữa đám đã xong.

Tính năng này **thu gọn** phần đã xong dưới một dòng có đếm, để phần còn nợ nằm
trên cùng tầm mắt, mà **không xoá gì cả**. Người dùng có một cuốn sổ gọn và vẫn
giữ nguyên bằng chứng cho lần tranh cãi "tháng 3 tôi trả rồi mà".

📌 Nguồn: phản hồi tester 2026-09-15 — *"app có tính năng xoá lịch sử nợ không?"*.
Chủ dự án xác định nhu cầu thật là **sổ gọn**, không phải **mất dữ liệu** — nên
tính năng là thu gọn, không phải xoá. Xoá hàng loạt vẫn nằm ngoài phạm vi (mục 10).

## 2. Preconditions

- Sổ có ít nhất một đối tác (ở Sổ nợ), hoặc một đối tác có ít nhất một khoản nợ
  (ở sổ của đối tác đó).
- Có ít nhất một thứ **đã xong** theo `BR-48`. Không có thì không có gì để thu
  gọn, và không có dòng thu gọn nào xuất hiện.

## 3. Main Flow

1. Người dùng mở Sổ nợ.
2. Hệ thống hiện những người **còn nợ** như bình thường.
3. Hệ thống gom những người **đã sạch nợ** (`BR-48`) vào một nhóm **thu gọn**,
   hiện bằng một dòng ghi rõ **bao nhiêu người** (`BR-47`).
4. Người dùng chạm dòng đó.
5. Hệ thống mở nhóm ra, hiện đủ từng người trong đó.
6. Người dùng chạm một người trong nhóm và vào sổ của người đó như mọi đối tác
   khác.
7. Hệ thống hiện các khoản **còn nợ** của người đó, và gom các khoản **đã tất
   toán** vào một nhóm thu gọn có đếm **bao nhiêu khoản**, theo đúng quy tắc của
   bước 3–5.

## 4. Alternative Flows

- **AF-01 — Người dùng đang tìm kiếm** (tách ở bước 2). Có từ khoá tìm kiếm thì hệ
  thống **không gom**: mọi người khớp từ khoá hiện ra như nhau, kể cả người đã sạch
  nợ. Người dùng gõ một cái tên là đang tìm **người đó**, không phải tìm "người còn
  nợ tên đó" (`BR-47`, `BR-34`).
- **AF-02 — Bộ lọc khác *tất cả*** (tách ở bước 3). Các bộ lọc *phải thu*, *phải
  trả*, *sắp tới hạn*, *quá hạn* **đã tự loại** người sạch nợ (`BR-22`, `BR-16`),
  nên không có nhóm thu gọn nào để hiện. Số đếm "đang xem bao nhiêu trên tổng bao
  nhiêu" của `BF-OVW-03` giữ nguyên cách tính.
- **AF-03 — Thu nhóm lại** (tách ở bước 5). Người dùng chạm lại dòng nhóm; hệ thống
  thu gọn, dòng đếm vẫn còn.
- **AF-04 — Mở lại app** (tách ở bất kỳ bước nào). Mọi nhóm **thu gọn lại** như lần
  đầu — trạng thái mở không được ghi nhớ (`BR-47`, cùng tinh thần `BR-35`).
- **AF-05 — Một người vừa trả xong khoản cuối cùng** (tách ở bước 2, thường ngay
  sau `BF-PAY-01` hoặc `BF-PAY-02`). Người đó **rời** phần còn nợ và **vào** nhóm
  đã sạch nợ ngay; dòng đếm tăng lên một. Người đó không biến mất không dấu vết.

## 5. Business Rules

- **BR-08** — Người đã sạch nợ vẫn giữ trong sổ. Tính năng này **thu gọn**, không
  xoá, không ẩn hẳn.
- **BR-15** — Trả dư làm số còn lại âm; một khoản trả dư không được lặng lẽ khuất
  khỏi tầm mắt — xem `BR-48`.
- **BR-16** / **BR-22** — Khoản đã tất toán không quá hạn và không đóng góp vào
  tổng, nên các bộ lọc tiền và hạn đã tự loại người sạch nợ.
- **BR-34** — Thu gọn chỉ đổi cái người dùng thấy; mọi tổng ở Tổng quan không đổi.
- **BR-35** — Không ghi nhớ bộ lọc qua lần mở app. `BR-47` nói nó áp vào thu gọn
  thế nào.
- **BR-47** — Thứ đã xong chỉ được **thu gọn** dưới một dòng **có đếm**, mở được
  bằng **một** chạm; không bao giờ biến mất khỏi danh sách. Mở app lên luôn thu
  gọn lại. Đang tìm kiếm thì không gom.
- **BR-48** — "Đã xong": người có **ít nhất một** khoản và **mọi** khoản đều đã tất
  toán **mà không trả dư**; khoản thì đã tất toán **và không trả dư**. Người chưa
  có khoản nào không phải "đã xong".

## 6. Edge Cases

- **EC-01 — Đối tác vừa thêm, chưa có khoản nào**: **không** bị gom. *Chưa từng
  nợ* khác *đã trả xong*; thêm một người xong mà người đó biến mất vào nhóm "đã sạch
  nợ" thì trông như app nuốt mất người vừa thêm (`BR-48`).
- **EC-02 — Trả dư**: khoản trả dư (đã tất toán, số còn lại âm) **không** bị thu
  gọn, và người có khoản trả dư **không** bị gom vào "đã sạch nợ" — số âm là một
  khoản tiền còn treo giữa hai người, đúng loại thứ `BR-15` cấm làm khuất (`BR-48`).
- **EC-03 — Trả một phần**: khoản `trả một phần` là **còn nợ**, luôn nằm ở phần
  chính. Chỉ trạng thái `đã tất toán` mới đủ điều kiện thu gọn.
- **EC-04 — Trả sau hạn**: khoản trả xong muộn vẫn là `đã tất toán` và thu gọn như
  mọi khoản khác; nó thoát cảnh báo hạn như thường (`BR-16`).
- **EC-05 — Người có nợ cả hai chiều**: chỉ "đã sạch nợ" khi **cả hai chiều** đều
  không còn khoản nào còn nợ. Còn một khoản ở một chiều là còn ở phần chính.
- **EC-06 — Mọi người đều đã sạch nợ**: phần chính trống. Hệ thống nói rõ **không
  còn ai nợ** (không phải "sổ trống"), và nhóm thu gọn vẫn hiện kèm số người — hai
  sự thật khác nhau không được dùng chung một câu.
- **EC-07 — Mở lại một khoản đã tất toán** (xoá lần trả cuối qua `BF-PAY-01`
  `AF-04`, hoặc sửa số tiền gốc qua `BF-DEBT-02`): khoản đó thành còn nợ và **rời**
  nhóm thu gọn ngay; người chứa nó quay lại phần chính nếu cần.
- **EC-08 — Xoá dữ liệu**: tính năng này **không có** thao tác xoá nào. Thu gọn rồi
  mở ra, mọi người, khoản và lần trả còn nguyên.

## 7. Postconditions

- **Luôn đúng**: không có dữ liệu nào bị xoá, ẩn hẳn, hay đổi. Số người và số khoản
  trong sổ bằng đúng trước khi thu gọn. Mọi tổng không đổi.
- **Sau khi mở nhóm**: người dùng thấy và vào được mọi thứ trong nhóm như bình thường.
- **Sau khi mở lại app**: mọi nhóm thu gọn lại, dòng đếm hiện đúng số hiện tại.

## 8. Acceptance Criteria

- **AC-OVW-05-01**
  - **Given** sổ có 5 đối tác: 2 người còn nợ, 3 người mọi khoản đã tất toán không
    trả dư
  - **When** người dùng mở Sổ nợ với bộ lọc *tất cả*
  - **Then** 2 người còn nợ hiện ở phần chính; 3 người kia nằm trong một nhóm thu gọn
    ghi đúng **3 người**, và mở được bằng một chạm

- **AC-OVW-05-02**
  - **Given** người dùng đã mở nhóm đã sạch nợ
  - **When** người dùng thoát app rồi mở lại
  - **Then** nhóm thu gọn lại, và dòng đếm vẫn hiện đúng số người

- **AC-OVW-05-03**
  - **Given** một đối tác vừa được thêm và chưa có khoản nợ nào
  - **When** người dùng mở Sổ nợ
  - **Then** đối tác đó hiện ở phần chính, **không** nằm trong nhóm đã sạch nợ

- **AC-OVW-05-04**
  - **Given** một đối tác có một khoản gốc 500.000 đã được trả 550.000 (trả dư
    50.000), và không có khoản nào khác
  - **When** người dùng mở Sổ nợ
  - **Then** đối tác đó hiện ở phần chính, **không** bị gom — khoản trả dư của họ
    cũng không bị thu gọn trong sổ của họ

- **AC-OVW-05-05**
  - **Given** "Nam" là người đã sạch nợ và nhóm đang thu gọn
  - **When** người dùng gõ "nam" vào ô tìm kiếm
  - **Then** Nam hiện trong kết quả ngay, **không** cần mở nhóm

- **AC-OVW-05-06**
  - **Given** một đối tác có 2 khoản còn nợ và 8 khoản đã tất toán không trả dư
  - **When** người dùng mở sổ của đối tác đó
  - **Then** 2 khoản còn nợ hiện ở phần chính; 8 khoản kia nằm trong một nhóm thu gọn
    ghi đúng **8 khoản**, mở được bằng một chạm

- **AC-OVW-05-07**
  - **Given** một đối tác chỉ còn đúng một khoản còn nợ, và nhóm đã sạch nợ đang có
    3 người
  - **When** người dùng ghi lần trả tất toán khoản đó
  - **Then** đối tác rời phần chính và nhóm đã sạch nợ ghi **4 người** ngay

- **AC-OVW-05-08**
  - **Given** mọi đối tác trong sổ đều đã sạch nợ
  - **When** người dùng mở Sổ nợ
  - **Then** hệ thống nói rõ **không còn ai nợ** (không phải câu của sổ trống), và
    nhóm đã sạch nợ vẫn hiện kèm số người

- **AC-OVW-05-09**
  - **Given** sổ có cả người còn nợ và người đã sạch nợ
  - **When** người dùng mở rồi thu nhóm đã sạch nợ nhiều lần
  - **Then** mọi tổng ở Tổng quan không đổi, và số người, số khoản, số lần trả trong
    sổ không đổi

- **AC-OVW-05-10**
  - **Given** một đối tác có khoản nợ ở cả hai chiều: chiều cho vay đã tất toán hết,
    chiều đi vay còn một khoản còn nợ
  - **When** người dùng mở Sổ nợ
  - **Then** đối tác đó hiện ở phần chính, **không** bị gom

- **AC-OVW-05-11**
  - **Given** một đối tác có một khoản **cho vay** còn nợ 300.000 và một khoản **đi vay**
    còn nợ 300.000 — số dư ròng của họ bằng 0
  - **When** người dùng mở Sổ nợ
  - **Then** đối tác đó hiện ở phần chính, **không** bị gom — cả hai khoản vẫn đang
    còn nợ, và số dư ròng bằng 0 **không** có nghĩa là sạch nợ (`BR-48`, `BR-21`)

📌 **`AC-OVW-05-11` thêm 2026-09-15**, sau khi bảng trace của
`specs/collapse_settled/requirements.md` chỉ nối được ca này về `-10` một cách gián
tiếp. Nghiệp vụ đã đúng từ đầu (`BR-48` xét từng khoản), nhưng đây là bẫy
implementation có xác suất cao nhất: code quyết theo **số dư ròng** sẽ gom nhầm một
người vẫn đang nợ cả hai chiều. Một tiêu chí riêng thì có một test riêng.

## 9. Liên quan

- `BF-OVW-02` — **mở rộng**: sổ của một đối tác vốn đã tách phần còn nợ và phần đã
  tất toán; tính năng này thu gọn phần sau.
- `BF-OVW-03` — **tương tác**: tìm kiếm tắt việc gom (`AF-01`); các bộ lọc khác
  *tất cả* không có nhóm thu gọn (`AF-02`); số đếm "bao nhiêu trên tổng bao nhiêu"
  giữ nguyên.
- `BF-OVW-01` — **không bị ảnh hưởng**: mọi tổng giữ nguyên (`BR-34`).
- `BF-PAY-01`, `BF-PAY-02`, `BF-PAY-03` — **kích hoạt**: tất toán là cách một người
  vào nhóm (`AF-05`); xoá lần trả là cách họ ra (`EC-07`).
- `BF-DEBT-02` — **kích hoạt**: sửa số tiền gốc có thể mở lại một khoản đã tất toán
  (`EC-07`).
- `BF-CT-01` — **tương tác**: người vừa thêm chưa có khoản không bị gom (`EC-01`).

## 10. Điểm cần chốt

- **Lịch sử lần trả trong chi tiết một khoản** có cần thu gọn không? Tester nói
  "lịch sử nợ" — có thể là danh sách đối tác, có thể là danh sách lần trả dài trong
  một khoản. Phạm vi hiện tại là Sổ nợ và sổ của đối tác; nếu tester nói tới lần trả
  thì mở rộng sau.
- **Xoá hàng loạt thật sự vẫn ngoài phạm vi.** Nếu có tính năng thu gọn rồi mà tester
  vẫn muốn **xoá**, đó là một `BF-*` riêng và phải chốt trước là nó có đi ngược
  `BR-08` không — kèm hộp xác nhận nêu bao nhiêu khoản và bao nhiêu lần trả sẽ mất, và
  mời xuất file trước.
  → **Đã chốt 2026-09-17**: không đi ngược — `BR-08` chỉ cấm app **tự** xoá. Tách
  thành [BF-DEBT-05](BF-DEBT-05-xoa-nhieu-khoan-da-xong.md), trong sổ một đối tác, chỉ
  khoản đã xong (`BR-49`–`BR-51`).
