# FitLife Hub — Ứng dụng Web (`app/`)

## 1. Công nghệ đã chốt (Task 1)
- **Backend:** Node.js (v18+/v20+/v26) + **Express**
- **Driver SQL Server:** `mssql` (driver thuần JS `tedious`, hỗ trợ gọi Stored Procedure có tham số, TVP `dbo.TTp_ChiTietHoaDon` và bắt mã lỗi SQL `5xxxx` trực tiếp)
- **Cấu hình:** `dotenv` (dùng file `.env` cục bộ, **không commit mật khẩu** lên Git)
- **Frontend:** HTML/CSS/JS thuần dùng `fetch()` gọi REST API

---

## 2. Yêu cầu chuẩn bị SQL Server trên máy
1. Cài **SQL Server 2022 trở lên** và đã dựng sạch database `FitLifeHub` bằng 18 file SQL lõi (xem mục *"Cách dựng DB trên máy"* trong `TASKS_TuanCuoi.md`, nhớ thêm cờ `-I` khi chạy `sqlcmd`).
2. Trong **SQL Server Configuration Manager**:
   - Bật **TCP/IP** cho instance của bạn (`Protocols for MSSQLSERVER` hoặc `Protocols for SQLEXPRESS`).
   - Tab **IP Addresses → IPAll**: xóa trống `TCP Dynamic Ports`, đặt `TCP Port = 1433`.
3. Bật **Mixed Mode Authentication** và tạo tài khoản dev `fitlife_app` (chạy 1 lần bằng PowerShell):
   ```powershell
   sqlcmd -S .\SQLEXPRESS -E -C -Q "
   EXEC xp_instance_regwrite N'HKEY_LOCAL_MACHINE', N'Software\Microsoft\MSSQLServer\MSSQLServer', N'LoginMode', REG_DWORD, 2;
   IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'fitlife_app')
     CREATE LOGIN fitlife_app WITH PASSWORD = N'FitLife@2026!', CHECK_POLICY = OFF;
   USE FitLifeHub;
   IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'fitlife_app')
     CREATE USER fitlife_app FOR LOGIN fitlife_app;
   ALTER ROLE r_WebApp ADD MEMBER fitlife_app;
   "
   ```
   *(Thay `.\SQLEXPRESS` bằng `localhost` nếu máy bạn dùng instance mặc định.)*

   Role `r_WebApp` được tạo bởi `sql/08_Security/01_Roles_Permissions.sql` (có trong `deploy_on.sql`): web được đọc mọi bảng và gọi mọi SP, nhưng **bị cấm INSERT/UPDATE/DELETE trực tiếp** — mọi thao tác ghi phải đi qua stored procedure. Viết câu `INSERT/UPDATE/DELETE` trong route sẽ nhận lỗi 229. Khôi phục DB từ file backup sẽ mất user `fitlife_app` → chạy lại đoạn lệnh trên.
4. **Restart** dịch vụ SQL Server trong Services / Configuration Manager.

---

## 3. Cách clone và chạy web

```powershell
# 1. Kéo code mới nhất
git pull origin main

# 2. Vào thư mục app và cài thư viện
cd app
npm install

# 3. Tạo file cấu hình cục bộ từ file mẫu (KHÔNG commit file .env)
Copy-Item .env.example .env
# Mở app/.env và sửa DB_USER / DB_PASSWORD / DB_PORT cho khớp máy bạn

# 4. Kiểm tra kết nối DB + SP + TVP (không ghi bẩn dữ liệu)
npm run test:db

# 5. Chạy web server
npm start
```

Mở trình duyệt tại **http://localhost:3000** để xem trạng thái DB và gọi thử `sp_CheckIn`, `fn_KiemTraQuyenCheckIn`, `sp_CheckOut` (hiển thị rõ mã lỗi SQL `5xxxx`).

---

## 4. Cấu trúc thư mục & phân chia để tránh conflict Git

```text
app/
├── .env.example              # File cấu hình mẫu (commit)
├── .env                      # File cấu hình máy cá nhân (đã .gitignore)
├── package.json
├── public/                   # Giao diện web
│   ├── index.html
│   ├── styles.css
│   └── app.js
└── src/
    ├── server.js             # Khởi tạo Express + mount routes
    ├── db.js                 # Connection pool + execProc() + createChiTietHoaDonTVP()
    ├── testConnection.js     # Script test kết nối DB, sp_CheckIn và TVP
    ├── utils/
    │   └── sqlError.js       # Middleware bắt mã lỗi SQL 5xxxx trả JSON chuẩn
    └── routes/
        ├── health.routes.js  # GET  /api/health
        ├── checkin.routes.js # Task 1 & 2 (Duy): Check-in / Check-out / fn_KiemTraQuyenCheckIn
        ├── invoices.routes.js# Task 2 (Duy): Lập hóa đơn (TVP) & Thanh toán
        └── pt.routes.js      # Task 3 (Khôi): Đặt lịch PT & Báo cáo doanh thu/hiệu suất
```

---

## 5. Cách gọi Stored Procedure & TVP trong code

### Gọi SP có tham số thường (`src/db.js`)
```js
const { sql, execProc } = require('../db');

const result = await execProc('dbo.sp_CheckIn', [
  { name: 'MaHV', type: sql.Char(10), value: 'HV0002' },
  { name: 'MaCN', type: sql.Char(5), value: 'CN001' },
  { name: 'TGVao', type: sql.DateTime2, value: null },
  { name: 'CuaKiemSoat', type: sql.VarChar(10), value: 'GATE01' },
]);
```

### Gọi SP có Table-Valued Parameter (`dbo.TTp_ChiTietHoaDon`)
```js
const { sql, execProc, createChiTietHoaDonTVP } = require('../db');

const tvp = createChiTietHoaDonTVP([
  { maGoi: 'GOI001', soLuong: 1 },
  { maSP: 'SP001', soLuong: 2 },
]);

const result = await execProc('dbo.sp_LapHoaDon', [
  { name: 'MaHV', type: sql.Char(10), value: 'HV0002' },
  { name: 'MaNV', type: sql.Char(10), value: 'NV0001' },
  { name: 'MaCN', type: sql.Char(5), value: 'CN001' },
  { name: 'ChiTiet', value: tvp },
  { name: 'GiamGia', type: sql.Decimal(12, 0), value: 0 },
]);
```

### Bắt lỗi SQL `5xxxx`
Chỉ cần `try { ... } catch (err) { next(err); }` trong route; middleware `sqlErrorMiddleware` tự trích `sqlErrorNumber` (ví dụ `54001`, `53008`, `51001`) và trả về JSON:
```json
{
  "ok": false,
  "error": {
    "type": "SQL_BUSINESS_ERROR",
    "sqlErrorNumber": 54001,
    "message": "Không có gói đang hoạt động dùng được tại chi nhánh này",
    "procName": "sp_CheckIn"
  }
}
```
