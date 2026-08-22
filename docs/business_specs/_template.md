<!--
TEMPLATE — docs/business_specs/BF-<NHÓM>-<NN>-<ten-ngan>.md

10 mục, ĐÚNG thứ tự này, KHÔNG bỏ mục nào — trừ mục 10 (chỉ xuất hiện khi thực
sự có câu hỏi mở; không để mục rỗng).

Tầng này là NGHIỆP VỤ THUẦN: không tên class, không tên bảng, không đường dẫn
file, không tên provider. Nếu đang viết mà thấy cần nhắc tới code → nó thuộc
specs/<feature>/design.md, không thuộc đây.

Xem README.md cho hệ mã. Nhắc lại phần dễ sai: BR-<nn> là mã DÙNG CHUNG toàn dự
án, sống ở BR-registry.md — trong file này chỉ phát biểu lại một dòng rồi dẫn mã,
KHÔNG copy nguyên văn.
-->

# BF-`<NHÓM>`-`<NN>` — `<Tên tính năng>`

> **Version**: v1.x · **Trạng thái**: 📄 có spec / ✅ đã ship
> **Liên quan mô hình**: [../domain_model.md](../domain_model.md) — `<khái niệm nào>`

## 1. Business Goal

Mục tiêu nghiệp vụ và giá trị mang lại — **vì sao** cần tính năng này. 2–4 câu.
Viết theo góc nhìn người dùng cuối, không phải góc nhìn hệ thống.

Nếu không nói được tính năng này giúp người dùng trả lời câu hỏi gì, hoặc tránh
được sai sót gì, thì nó chưa đủ chín để viết tiếp 9 mục dưới.

## 2. Preconditions

Điều kiện phải có **trước** khi luồng chạy được. Mỗi dòng một điều kiện.

- ...

## 3. Main Flow

Luồng chính (happy path). Đánh số bước, **mỗi bước một actor một hành động**.
Không nhồi hai việc vào một bước, không viết bước bị động không rõ ai làm.

1. Người dùng ...
2. Hệ thống ...
3. ...

## 4. Alternative Flows

Nhánh nghiệp vụ **hợp lệ** khác luồng chính — không phải lỗi. Mã `AF-nn`, ghi rõ
tách ra ở bước nào của Main Flow và nhập lại ở đâu (hoặc kết thúc).

- **AF-01** — (tách ở bước n) ...

*(Nếu không có: ghi "Không có nhánh phụ." — đừng bỏ trống mục.)*

## 5. Business Rules

Phát biểu **một dòng** + dẫn mã. Không copy nguyên văn từ
[BR-registry.md](BR-registry.md).

- **BR-nn** — ...
- **BR-nn** — ...

Nếu tính năng này cần một luật **chưa có** trong registry: thêm vào registry
trước, lấy mã mới, rồi dẫn về đây. Đừng phát biểu một luật mới chỉ ở file này —
luật chỉ tồn tại ở một nơi thì mới không lệch.

## 6. Edge Cases

Tình huống biên và lỗi, **từ góc nhìn người dùng** (không phải exception của
code). Mã `EC-nn`. Mỗi dòng: tình huống → hệ thống làm gì → người dùng thấy gì.

- **EC-01** — ...

Với app này, 4 tình huống dưới đây phải được trả lời hoặc nói rõ là ngoài phạm
vi ở **mọi** tính năng chạm tới tiền (xem [../domain_model.md](../domain_model.md)):
trả một phần · trả dư · trả sau hạn · cùng một người có nợ cả hai chiều.

## 7. Postconditions

Trạng thái hệ thống **sau khi** hoàn tất, phát biểu theo nghiệp vụ. Cả trường
hợp thành công và trường hợp người dùng huỷ giữa đường.

- ...

## 8. Acceptance Criteria

Given / When / Then ở **mức nghiệp vụ** — không nhắc màn hình cụ thể, không nhắc
tên nút. Mã `AC-<NHÓM>-<NN>-<nn>`, duy nhất toàn dự án.

Đây là mục mà `specs/<feature>/requirements.md` sẽ trace ngược về, nên mỗi tiêu
chí phải kiểm được đúng/sai, không mơ hồ.

- **AC-`<NHÓM>`-`<NN>`-01**
  - **Given** ...
  - **When** ...
  - **Then** ...

## 9. Liên quan

Các mã `BF-` liên quan và **quan hệ** là gì (phụ thuộc / bị ảnh hưởng / mở rộng)
— chỉ liệt kê mã trơn thì người đọc vẫn phải mở từng file để đoán.

- `BF-xx-nn` — ...

## 10. Điểm cần chốt

Chỉ xuất hiện khi **thực sự** có câu hỏi mở. Không có thì **xoá cả mục này**,
không để mục rỗng và không ghi "không có" — một mục rỗng đọc như là chưa rà soát,
còn không có mục thì rõ ràng là đã rà soát xong.

- ...
