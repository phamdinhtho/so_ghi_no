# Implementation specs — index

Spec **cấp implementation**, một folder = một lát cắt code. Vòng đời:
`requirements.md` → `design.md` → `tasks.md` → implement, mỗi bước là một gate.

Đây **không** phải nơi ghi *vì sao* một tính năng tồn tại — cái đó ở
[../docs/business_specs/](../docs/business_specs/README.md), tầng nghiệp vụ, mã
`BF-*`. Mỗi folder ở đây phải link về đúng một mã `BF-*` và trace từng `REQ-x`
về một `AC-*` của mã đó. Một `BF-*` có thể chia thành nhiều folder ở đây.

Tiến độ **không** duy trì bằng tay trong file này — chạy:

```bash
node scripts/spec-status.js     # đếm checkbox trong specs/*/tasks.md
```

hoặc `/spec-status` để có thêm phần suy luận (phase, task kế tiếp, đối chiếu với
`lib/features/`). Lý do không có bảng tiến độ chép tay ở đây: một bảng như vậy
lệch ngay lần đầu ai đó tick một checkbox mà quên sửa bảng, và không có gì phát
hiện được.

## Hiện có

*(chưa có spec nào — foundation vừa dựng xong, chưa có feature nào chạy qua
`/spec-new`. Tính năng đầu tiên nên là `BF-CT-01` hoặc `BF-DEBT-01`.)*

## Quy trình

```
/spec-new <feature>  → duyệt →  /spec-design <feature>  → duyệt →  /spec-tasks <feature>  →  /spec-implement <feature>
   (requirements.md)              (design.md)                        (tasks.md)                  (1 task/lượt)
```

Điều kiện trước khi gọi `/spec-new`: mã `BF-*` đã tồn tại **và** file `BF-*` đã
viết. `/spec-new` sẽ dừng và bắt viết file nghiệp vụ trước nếu chưa có — xem
`.claude/commands/spec-new.md` bước 1.

Bug fix nhỏ và refactor không đổi hành vi thì **không cần** spec. Ranh giới: nếu
người dùng nhìn thấy hành vi khác đi, nó cần spec.
