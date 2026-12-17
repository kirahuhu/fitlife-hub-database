# Quy tắc làm việc cho Kilo Code

## Mục tiêu
Hỗ trợ phát triển và quản lý cơ sở dữ liệu dự án FitLife Hub trên Microsoft SQL Server.

## Công nghệ
- Microsoft SQL Server
- Ngôn ngữ: T-SQL

## Quy tắc chung
1. Không sửa hoặc xóa tài liệu gốc trong thư mục `docs/`.
2. Không ghi đè file đã tồn tại.
3. Không viết SQL nghiệp vụ khi chỉ thiết lập cấu trúc thư mục.
4. Không kết nối SQL Server khi chưa được yêu cầu.
5. Không sinh dữ liệu kiểm thử khi chưa được yêu cầu.
6. Không tạo ứng dụng Web hoặc WinForm khi chưa được yêu cầu.
7. Các thư mục rỗng phải có file `.gitkeep` để giữ cấu trúc.
8. File `.gitignore` không được bỏ qua các file `.pdf` và `.sql` của dự án.

## Cấu trúc thư mục
- `docs/` — Tài liệu thiết kế (PDF): đề cương, mức quan niệm, mức logic.
- `sql/` — Mã SQL phân chia thành các nhóm: Database, Tables, Constraints, Indexes_Partitions, Procedures_Functions_Triggers, Views_Queries, Data.
- `tests/` — Kiểm thử: Functional, Concurrency, Performance.
- `resources/` — Tài nguyên: Diagrams, Sample_Data.
- `app/` — Mã nguồn ứng dụng.
- `reports/` — Báo cáo: Physical_Design, Final_Report.
- `results/` — Kết quả: Screenshots, Execution_Plans, Benchmark_Results.
- `.vscode/` — Cấu hình VS Code (giữ nguyên).
- `.kilo/` — Cấu hình Kilo Code (giữ nguyên).
