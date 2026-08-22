# ADR-0003 — Offline-only vĩnh viễn: không backend, không web, không privacy policy

- **Ngày**: 2026-08-22
- **Trạng thái**: Accepted
- **Xác nhận bởi chủ dự án**: 2026-08-22 — *"so_ghi_no không có web, hoàn toàn
  offline nên không có privacy policy"*

## Bối cảnh

Repo hàng xóm `so_cham_cong` là workspace 5 repo (app + backend + web + admin +
design system) với auth, cookie session, đồng bộ, và một trang privacy policy
phục vụ yêu cầu phát hành. Rất dễ mặc định coi đó là hình mẫu và dựng dần các
tầng đó ở đây "cho sau này".

## Quyết định

App này **không có** và **sẽ không có**: backend, HTTP client, tài khoản, đăng
nhập, đồng bộ, chia sẻ sổ giữa nhiều người, web surface, admin portal, trang
privacy policy. sqflite trên máy là nguồn sự thật duy nhất và cuối cùng.

## Lý do

Sổ nợ cá nhân là dữ liệu riêng tư nhạy cảm về mặt xã hội — ai nợ ai bao nhiêu.
Giá trị của việc không gửi nó đi đâu cả lớn hơn giá trị của mọi tính năng mà một
server mang lại. Và không có server nghĩa là:

- Không có gì để lộ. Không có bảng dữ liệu để rò rỉ, không có bug phân quyền,
  không có phiên đăng nhập bị chiếm.
- Không có chi phí vận hành, không có thứ chết khi hết hạn tên miền.
- Không cần trang privacy policy, vì không thu thập gì. (Form *Data safety* của
  Google Play vẫn phải điền lúc phát hành — với app này câu trả lời là
  "no data collected"; đó là một bước trong quy trình phát hành, không phải một
  tầng kiến trúc.)

## Hệ quả

- **Không có `dio`/`http` trong `pubspec.yaml`.** `.claude/commands/review.md`
  coi một import mạng trong diff là thay đổi kiến trúc, không phải chi tiết
  feature.
- `specs/*/design.md` mục "API Contract" luôn là `N/A — offline-only`.
- **Mất máy là mất dữ liệu.** Đây là hệ quả nghiêm trọng nhất và nó tạo ra một
  nghĩa vụ: xuất/nhập dữ liệu ra file cục bộ (người dùng tự giữ) là tính năng
  **bắt buộc** của v1.x, không phải tính năng phụ. Xem
  [../roadmap_version.md](../roadmap_version.md). Một app offline không có đường
  sao lưu là một app hứa sẽ làm mất dữ liệu.
- Cấu trúc repo phẳng: một Flutter project ở root, một tầng `specs/` duy nhất.
  Không nhân bản mô hình workspace của `so_cham_cong` — chính `CLAUDE.md` của nó
  ghi rằng việc root và app trùng tên lệnh `/spec-*` là một cái bẫy.
- Nếu sau này thật sự cần đồng bộ, nó **thay thế** ADR này bằng một ADR mới nói
  rõ đánh đổi về quyền riêng tư, và kéo theo cả privacy policy. Không "thêm nhẹ
  một cái sync".
