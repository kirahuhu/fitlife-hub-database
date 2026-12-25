const express = require('express');
const { sql, getPool, execProc, trimRow } = require('../db');

const router = express.Router();

function parseDateOnly(raw) {
  const s = String(raw || '').trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return null;
  const [y, m, d] = s.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  if (
    Number.isNaN(dt.getTime()) ||
    dt.getUTCFullYear() !== y ||
    dt.getUTCMonth() !== m - 1 ||
    dt.getUTCDate() !== d
  ) {
    return null;
  }
  return dt;
}

// GET /api/staff/meta - Danh sach nhan vien (+ cong tac hien tai) & danh sach chi nhanh
router.get('/meta', async (_req, res, next) => {
  try {
    const pool = await getPool();
    const [branchesRes, staffRes, activeAssignRes] = await Promise.all([
      pool.request().query(`
        SELECT MaCN, TenCN, TrangThai
        FROM dbo.CHINHANH
        ORDER BY CASE WHEN TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, MaCN
      `),
      pool.request().query(`
        SELECT
          nv.MaNV,
          nv.HoTen,
          nv.ChucVu,
          nv.SoDT,
          nv.LuongCoBan,
          ctMain.MaCN AS MaCNChinh,
          cnMain.TenCN AS TenCNChinh,
          ctMain.NgayBD AS NgayBDChinh,
          CASE WHEN ql.MaNV IS NOT NULL THEN 1 ELSE 0 END AS LaQuanLyCN,
          CASE WHEN hl.MaNV IS NOT NULL THEN 1 ELSE 0 END AS LaHLV,
          hl.ChuyenMon,
          ISNULL(kn.SoKiemNhiem, 0) AS SoKiemNhiem
        FROM dbo.NHANVIEN nv
        OUTER APPLY (
          SELECT TOP (1) c.MaCN, c.NgayBD
          FROM dbo.CONGTAC c
          WHERE c.MaNV = nv.MaNV
            AND c.LoaiPhanCong = N'Chính'
            AND c.NgayKT IS NULL
          ORDER BY c.NgayBD DESC
        ) ctMain
        LEFT JOIN dbo.CHINHANH cnMain ON cnMain.MaCN = ctMain.MaCN
        LEFT JOIN dbo.QUANLYCN ql ON ql.MaNV = nv.MaNV
        LEFT JOIN dbo.HLV hl ON hl.MaNV = nv.MaNV
        OUTER APPLY (
          SELECT COUNT(*) AS SoKiemNhiem
          FROM dbo.CONGTAC c2
          WHERE c2.MaNV = nv.MaNV
            AND c2.LoaiPhanCong = N'Kiêm nhiệm'
            AND c2.NgayKT IS NULL
        ) kn
        ORDER BY nv.MaNV
      `),
      pool.request().query(`
        SELECT
          c.MaNV,
          c.MaCN,
          cn.TenCN,
          c.NgayBD,
          c.LoaiPhanCong
        FROM dbo.CONGTAC c
        LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = c.MaCN
        WHERE c.NgayKT IS NULL
        ORDER BY c.MaNV, CASE WHEN c.LoaiPhanCong = N'Chính' THEN 0 ELSE 1 END, c.NgayBD DESC
      `),
    ]);

    const activeByStaff = new Map();
    for (const row of activeAssignRes.recordset.map(trimRow)) {
      const list = activeByStaff.get(row.MaNV) || [];
      list.push({
        MaCN: row.MaCN,
        TenCN: row.TenCN,
        NgayBD: row.NgayBD,
        LoaiPhanCong: row.LoaiPhanCong,
      });
      activeByStaff.set(row.MaNV, list);
    }

    const staff = staffRes.recordset.map((r) => {
      const item = trimRow(r);
      item.CongTacHienTai = activeByStaff.get(item.MaNV) || [];
      return item;
    });

    const totalConcurrent = staff.filter((s) => Number(s.SoKiemNhiem || 0) > 0).length;
    const chucVuList = Array.from(new Set(staff.map((s) => s.ChucVu).filter(Boolean))).sort((a, b) =>
      a.localeCompare(b, 'vi')
    );

    res.json({
      ok: true,
      data: {
        branches: branchesRes.recordset.map(trimRow),
        staff,
        filters: {
          chucVuList,
        },
        summary: {
          tongNhanVien: staff.length,
          dangKiemNhiem: totalConcurrent,
          tongChiNhanh: branchesRes.recordset.length,
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/staff/history?q=&chucVu=&maNV=&maCN=&loaiPhanCong=&trangThai=&page=1&pageSize=15
// Doc lich su cong tac tu view dbo.vw_LichSuCongTac co loc va phan trang OFFSET/FETCH
router.get('/history', async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim();
    const chucVu = String(req.query.chucVu || '').trim() || null;
    const maNV = String(req.query.maNV || '').trim() || null;
    const maCN = String(req.query.maCN || '').trim() || null;
    const loaiPhanCong = String(req.query.loaiPhanCong || '').trim() || null;
    const trangThai = String(req.query.trangThai || '').trim(); // '' | 'active' | 'ended'
    const chiDangCongTac = String(req.query.chiDangCongTac || '0') === '1';
    const effectiveStatus = trangThai || (chiDangCongTac ? 'active' : '');
    const page = Math.max(1, Number.parseInt(req.query.page, 10) || 1);
    const pageSize = Math.min(100, Math.max(1, Number.parseInt(req.query.pageSize, 10) || 15));
    const offset = (page - 1) * pageSize;

    const pool = await getPool();
    const bindFilters = (r) =>
      r
        .input('Q', sql.NVarChar(100), q ? `%${q}%` : null)
        .input('ChucVu', sql.NVarChar(30), chucVu)
        .input('MaNV', sql.Char(10), maNV)
        .input('MaCN', sql.Char(5), maCN)
        .input('LoaiPhanCong', sql.NVarChar(20), loaiPhanCong)
        .input('TrangThai', sql.VarChar(10), effectiveStatus || null);

    const whereClause = `
      WHERE (@Q IS NULL
             OR v.MaNV LIKE @Q
             OR v.HoTen LIKE @Q
             OR nv.ChucVu LIKE @Q
             OR v.MaCN LIKE @Q
             OR v.TenCN LIKE @Q)
        AND (@ChucVu IS NULL OR nv.ChucVu = @ChucVu)
        AND (@MaNV IS NULL OR v.MaNV = @MaNV)
        AND (@MaCN IS NULL OR v.MaCN = @MaCN)
        AND (@LoaiPhanCong IS NULL OR v.LoaiPhanCong = @LoaiPhanCong)
        AND (
          @TrangThai IS NULL
          OR (@TrangThai = 'active' AND v.NgayKT IS NULL)
          OR (@TrangThai = 'ended' AND v.NgayKT IS NOT NULL)
        )
    `;

    const [listRes, countRes, rolesRes] = await Promise.all([
      bindFilters(pool.request())
        .input('Offset', sql.Int, offset)
        .input('PageSize', sql.Int, pageSize)
        .query(`
          SELECT
            v.MaNV,
            v.HoTen,
            nv.ChucVu,
            v.MaCN,
            v.TenCN,
            v.NgayBD,
            v.NgayKT,
            v.LoaiPhanCong
          FROM dbo.vw_LichSuCongTac v
          JOIN dbo.NHANVIEN nv ON nv.MaNV = v.MaNV
          ${whereClause}
          ORDER BY
            CASE WHEN v.NgayKT IS NULL THEN 0 ELSE 1 END,
            v.NgayBD DESC,
            v.MaNV,
            v.MaCN
          OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY
        `),
      bindFilters(pool.request()).query(`
        SELECT COUNT(*) AS Total
        FROM dbo.vw_LichSuCongTac v
        JOIN dbo.NHANVIEN nv ON nv.MaNV = v.MaNV
        ${whereClause}
      `),
      pool.request().query(`
        SELECT DISTINCT ChucVu
        FROM dbo.NHANVIEN
        ORDER BY ChucVu
      `),
    ]);

    const items = listRes.recordset.map(trimRow);
    const total = Number(countRes.recordset[0]?.Total || 0);
    const totalPages = Math.max(1, Math.ceil(total / pageSize));

    res.json({
      ok: true,
      data: items,
      meta: {
        total,
        page,
        pageSize,
        totalPages,
        chucVuList: rolesRes.recordset.map((r) => String(r.ChucVu).trim()),
      },
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/staff/transfer - Dieu chuyen / phan cong kiem nhiem qua dbo.sp_DieuChuyenNV (RB36-38, ma loi 64xxx)
router.post('/transfer', async (req, res, next) => {
  try {
    const maNV = String(req.body?.maNV || '').trim();
    const maCNMoi = String(req.body?.maCNMoi || '').trim();
    const loaiPhanCong = String(req.body?.loaiPhanCong || 'Chính').trim();
    const ngayBD = parseDateOnly(req.body?.ngayBD);

    if (!maNV || !maCNMoi) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Vui lòng chọn đầy đủ nhân viên và chi nhánh mới.' },
      });
    }

    if (!ngayBD) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Ngày bắt đầu không hợp lệ (định dạng YYYY-MM-DD).' },
      });
    }

    const result = await execProc('dbo.sp_DieuChuyenNV', [
      { name: 'MaNV', type: sql.Char(10), value: maNV },
      { name: 'MaCN_Moi', type: sql.Char(5), value: maCNMoi },
      { name: 'NgayBD', type: sql.Date, value: ngayBD },
      { name: 'LoaiPhanCong', type: sql.NVarChar(20), value: loaiPhanCong },
    ]);

    res.status(201).json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
