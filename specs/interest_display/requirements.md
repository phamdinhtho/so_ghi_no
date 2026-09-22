# Requirements — `interest_display`

> **Nghiệp vụ**: [`BF-DEBT-04`](../../docs/business_specs/BF-DEBT-04-lai-suat.md) — `BR-62` (sửa đổi
> 2026-09-21) · **Phủ các tiêu chí**: `AC-DEBT-04-60`, `-61`, `-62`.
> Lát nhỏ, do chủ dự án yêu cầu trực tiếp trong lúc làm lát 2: *"làm 1 nút ở setting là có hiện 4
> số sau dấu phẩy không? mặc định là off / on là hiển thị"*.

## Overview

Một **công tắc ở Cài đặt** quyết định số lãi hiện **đồng nguyên** (tắt, mặc định) hay **đủ 4 số thập
phân** (bật). Chỉ là cách *hiện* — phép tính, số lưu, tất toán không đổi (`BR-55`). Nút *Làm tròn* sẵn có
trên từng màn nay **bắt đầu từ công tắc**.

Đảo có chủ đích hai câu của `BR-62` cũ ("mặc định hiện 4 số", "không nhớ lựa chọn") — ghi ở `BR-62`.

## Acceptance Criteria (EARS)

Chiều nợ, trả một phần, trả dư, quá hạn: **không liên quan** — công tắc không đổi số nào, chỉ đổi số chữ số
khi vẽ; dấu và chữ chiều nợ do `MoneyText` giữ như cũ (rule 4).

**REQ-1**: Cài đặt SHALL có mục *Hiển thị lãi* với một công tắc **tắt mặc định**, kèm dòng giải thích chỉ đổi
cách hiển thị (`AC-60`).

**REQ-1.1**: Giá trị SHALL được **nhớ** trong bảng `settings` (khoá `show_interest_decimals`); thiếu khoá
(cài đặt cũ) hoặc giá trị lạ SHALL đọc ra **tắt**.

**REQ-2**: Mọi chỗ hiện lãi — xem trước, chi tiết khoản, dòng trong sổ, phiếu nhắc nợ, hộp xoá nhiều khoản —
SHALL theo công tắc (`AC-61`).

**REQ-2.1**: Nút *Làm tròn* SHALL bắt đầu từ công tắc (tắt → đã chọn), chỉ lật cho màn đó, và SHALL không ghi
vào cài đặt.

**REQ-3**: Đổi công tắc SHALL không đổi số còn lại, trạng thái, số tất toán hay số lưu (`AC-62`).

**REQ-3.1**: File sao lưu SHALL mang giá trị công tắc **chỉ khi bật**; thiếu/lạ SHALL đọc ra tắt, không từ chối
file (đây là tuỳ chọn hiển thị).

## Traceability

| REQ | Trace về |
|---|---|
| REQ-1, 1.1 | `AC-DEBT-04-60` |
| REQ-2, 2.1 | `AC-DEBT-04-61` |
| REQ-3, 3.1 | `AC-DEBT-04-62` |

## Out of Scope

- Đổi cách hiện của **số không có lãi** (đồng nguyên từ trước).
- Cài số chữ số khác 0 hoặc 4.

## Open Questions

Không có. Chủ dự án chốt mặc định **tắt = đồng nguyên**; nút Làm tròn giữ lại (bắt đầu từ công tắc) thay vì
bỏ — 🟡 chọn theo hướng ít mất tính năng nhất; nếu muốn bỏ hẳn chip thì nói.
