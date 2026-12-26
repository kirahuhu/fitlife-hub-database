const express = require('express');
const { performance } = require('perf_hooks');
const { sql, getPool, execProc, trimRow } = require('../db');

const router = express.Router();

function parseDateParam(raw, fallbackIso) {
  const s = String(raw || '').trim() || fallbackIso;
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
  return { iso: s, date: dt };
}

function roundMs(start) {
  return Math.round((performance.now() - start) * 10) / 10;
}

// 1. GET /api/stats/revenue?maCN=&tuNgay=&denNgay=&nhom=THANG&gopToanHeThong=0
// Goi sp_BaoCao_DoanhThu (doc indexed view vw_DoanhThu_CN_Ngay WITH (NOEXPAND))
router.get('/revenue', async (req, res, next) => {
  try {
    const tu = parseDateParam(req.query.tuNgay, '2026-01-01');
    const den = parseDateParam(req.query.denNgay, '2026-12-31');
    const nhom = String(req.query.nhom || 'THANG').trim().toUpperCase();
    const maCN = String(req.query.maCN || '').trim() || null;
    const gopToanHeThong = String(req.query.gopToanHeThong || '0') === '1';

    if (!tu || !den) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Định dạng ngày phải là YYYY-MM-DD.' },
      });
    }

    const t0 = performance.now();
    const result = await execProc('dbo.sp_BaoCao_DoanhThu', [
      { name: 'TuNgay', type: sql.Date, value: tu.date },
      { name: 'DenNgay', type: sql.Date, value: den.date },
      { name: 'Nhom', type: sql.VarChar(5), value: nhom },
      { name: 'MaCN', type: sql.Char(5), value: maCN },
      { name: 'GopToanHeThong', type: sql.Bit, value: gopToanHeThong ? 1 : 0 },
    ]);
    const elapsedMs = roundMs(t0);

    const items = (result.recordset || []).map(trimRow);
    const totalRevenue = items.reduce((s, r) => s + Number(r.DoanhThu || 0), 0);
    const totalInvoices = items.reduce((s, r) => s + Number(r.SoHoaDon || 0), 0);

    // Tong hop theo chi nhanh cho che do so sanh 12 chi nhanh
    const byBranchMap = new Map();
    for (const r of items) {
      const key = r.MaCN || 'ALL';
      const cur = byBranchMap.get(key) || { MaCN: r.MaCN, TenCN: r.TenCN, DoanhThu: 0, SoHoaDon: 0 };
      cur.DoanhThu += Number(r.DoanhThu || 0);
      cur.SoHoaDon += Number(r.SoHoaDon || 0);
      byBranchMap.set(key, cur);
    }

    res.json({
      ok: true,
      data: {
        elapsedMs,
        nhom,
        gopToanHeThong,
        totalRevenue,
        totalInvoices,
        items,
        byBranch: Array.from(byBranchMap.values()).sort((a, b) => b.DoanhThu - a.DoanhThu),
      },
    });
  } catch (err) {
    next(err);
  }
});

// 2. GET /api/stats/checkin-hourly?maCN=&tuNgay=&denNgay=
// Goi sp_BaoCao_CheckInKhungGio (ket hop TONGHOP_CHECKIN_GIO + CHECKIN truc tiep)
router.get('/checkin-hourly', async (req, res, next) => {
  try {
    const now = new Date();
    const todayIso = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
    const tu = parseDateParam(req.query.tuNgay, todayIso);
    const den = parseDateParam(req.query.denNgay, tu ? tu.iso : todayIso);
    const maCN = String(req.query.maCN || '').trim() || null;

    if (!tu || !den) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Định dạng ngày phải là YYYY-MM-DD.' },
      });
    }

    const t0 = performance.now();
    const result = await execProc('dbo.sp_BaoCao_CheckInKhungGio', [
      { name: 'TuNgay', type: sql.Date, value: tu.date },
      { name: 'DenNgay', type: sql.Date, value: den.date },
      { name: 'MaCN', type: sql.Char(5), value: maCN },
    ]);
    const elapsedMs = roundMs(t0);

    const items = (result.recordset || []).map(trimRow);
    const hourly = Array.from({ length: 24 }, (_, h) => ({ Gio: h, SoLuotVao: 0 }));
    for (const r of items) {
      const h = Number(r.Gio);
      if (h >= 0 && h < 24) {
        hourly[h].SoLuotVao += Number(r.SoLuotVao || 0);
      }
    }

    const sources = Array.from(new Set(items.map((r) => r.Nguon).filter(Boolean)));
    const totalVisits = items.reduce((s, r) => s + Number(r.SoLuotVao || 0), 0);

    res.json({
      ok: true,
      data: {
        elapsedMs,
        totalVisits,
        sources,
        hourly,
        items: items.slice(0, 100).map((r) => ({
          Gio: r.Gio,
          MaCN: r.MaCN,
          TenCN: r.TenCN,
          SoLuotVao: r.SoLuotVao,
          SucChua: r.SucChua,
          TyLeLapDay: r.TyLeLapDay,
          Nguon: r.Nguon,
        })),
      },
    });
  } catch (err) {
    next(err);
  }
});

// 3. GET /api/stats/top-packages?maCN=&soThang=6&top=10
router.get('/top-packages', async (req, res, next) => {
  try {
    const maCN = String(req.query.maCN || '').trim() || null;
    const soThang = Math.min(36, Math.max(1, Number.parseInt(req.query.soThang, 10) || 6));
    const top = Math.min(20, Math.max(1, Number.parseInt(req.query.top, 10) || 10));

    const pool = await getPool();
    const t0 = performance.now();
    const result = await pool
      .request()
      .input('MaCN', sql.Char(5), maCN)
      .input('SoThang', sql.Int, soThang)
      .input('Top', sql.Int, top)
      .query(`
        SELECT TOP (@Top)
          g.MaGoi,
          g.TenGoi,
          g.LoaiGoi,
          g.ThoiHan,
          COUNT(DISTINCT hd.MaHD) AS SoHoaDon,
          SUM(ct.SoLuong) AS SoLuotMua,
          SUM(CAST(ct.SoLuong AS DECIMAL(19,0)) * ct.DonGia) AS DoanhThu
        FROM dbo.HOADON hd
        JOIN dbo.CHITIETBANHANG ct ON ct.MaHD = hd.MaHD AND ct.MaGoi IS NOT NULL
        JOIN dbo.GOIDICHVU g ON g.MaGoi = ct.MaGoi
        WHERE hd.TrangThai = N'Đã thanh toán'
          AND hd.NgayLap >= DATEADD(MONTH, -@SoThang, SYSDATETIME())
          AND (@MaCN IS NULL OR hd.MaCN = @MaCN)
        GROUP BY g.MaGoi, g.TenGoi, g.LoaiGoi, g.ThoiHan
        ORDER BY DoanhThu DESC, SoLuotMua DESC
      `);
    const elapsedMs = roundMs(t0);

    res.json({
      ok: true,
      data: {
        elapsedMs,
        soThang,
        items: result.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

// 4. GET /api/stats/tiers - Phan bo hang thanh vien (Silver / Gold / Platinum)
router.get('/tiers', async (_req, res, next) => {
  try {
    const pool = await getPool();
    const t0 = performance.now();
    const result = await pool.request().query(`
      SELECT
        HangTV,
        COUNT(*) AS SoHoiVien,
        SUM(CAST(ChiTieuNam AS DECIMAL(19,0))) AS TongChiTieuNam,
        SUM(CAST(DiemLoyalty AS BIGINT)) AS TongDiemLoyalty
      FROM dbo.HOIVIEN
      GROUP BY HangTV
      ORDER BY
        CASE HangTV
          WHEN 'Silver' THEN 1
          WHEN 'Gold' THEN 2
          WHEN 'Platinum' THEN 3
          ELSE 4
        END
    `);
    const elapsedMs = roundMs(t0);

    const items = result.recordset.map(trimRow);
    const totalMembers = items.reduce((s, r) => s + Number(r.SoHoiVien || 0), 0);

    res.json({
      ok: true,
      data: {
        elapsedMs,
        totalMembers,
        items: items.map((r) => ({
          ...r,
          TiLePhanTram: totalMembers > 0 ? Math.round((Number(r.SoHoiVien) * 1000) / totalMembers) / 10 : 0,
        })),
      },
    });
  } catch (err) {
    next(err);
  }
});

// 5. GET /api/stats/low-stock?maCN=&loaiSP=&q=&mucDo=&page=1&pageSize=10
router.get('/low-stock', async (req, res, next) => {
  try {
    const maCN = String(req.query.maCN || '').trim() || null;
    const loaiSP = String(req.query.loaiSP || '').trim() || null;
    const q = String(req.query.q || '').trim();
    const mucDo = String(req.query.mucDo || '').trim().toLowerCase(); // '' | 'out' | 'low'
    const page = Math.max(1, Number.parseInt(req.query.page, 10) || 1);
    const pageSize = Math.min(50, Math.max(1, Number.parseInt(req.query.pageSize, 10) || 10));
    const offset = (page - 1) * pageSize;

    const pool = await getPool();
    const bindFilters = (r) =>
      r
        .input('MaCN', sql.Char(5), maCN)
        .input('LoaiSP', sql.NVarChar(50), loaiSP)
        .input('Q', sql.NVarChar(100), q ? `%${q}%` : null)
        .input('MucDo', sql.VarChar(10), mucDo || null);

    const whereClause = `
      WHERE tk.SoLuongTon <= tk.NguongTonToiThieu
        AND (@MaCN IS NULL OR tk.MaCN = @MaCN)
        AND (@LoaiSP IS NULL OR sp.LoaiSP = @LoaiSP)
        AND (@Q IS NULL OR sp.TenSP LIKE @Q OR sp.MaSP LIKE @Q)
        AND (
          @MucDo IS NULL
          OR (@MucDo = 'out' AND tk.SoLuongTon = 0)
          OR (@MucDo = 'low' AND tk.SoLuongTon > 0)
        )
    `;

    const t0 = performance.now();
    const [listRes, countRes, catsRes] = await Promise.all([
      bindFilters(pool.request())
        .input('Offset', sql.Int, offset)
        .input('PageSize', sql.Int, pageSize)
        .query(`
          SELECT
            tk.MaCN,
            cn.TenCN,
            tk.MaSP,
            sp.TenSP,
            sp.LoaiSP,
            tk.SoLuongTon,
            tk.NguongTonToiThieu,
            tk.DaCanhBaoTonThap
          FROM dbo.TONKHO tk
          JOIN dbo.SANPHAM sp ON sp.MaSP = tk.MaSP
          JOIN dbo.CHINHANH cn ON cn.MaCN = tk.MaCN
          ${whereClause}
          ORDER BY tk.SoLuongTon ASC, tk.MaCN, tk.MaSP
          OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY
        `),
      bindFilters(pool.request()).query(`
        SELECT COUNT(*) AS Total
        FROM dbo.TONKHO tk
        JOIN dbo.SANPHAM sp ON sp.MaSP = tk.MaSP
        ${whereClause}
      `),
      pool.request().query(`
        SELECT DISTINCT LoaiSP FROM dbo.SANPHAM ORDER BY LoaiSP
      `),
    ]);
    const elapsedMs = roundMs(t0);

    const total = Number(countRes.recordset[0]?.Total || 0);
    const totalPages = Math.max(1, Math.ceil(total / pageSize));

    res.json({
      ok: true,
      data: {
        elapsedMs,
        total,
        page,
        pageSize,
        totalPages,
        filters: {
          loaiSPList: catsRes.recordset.map((r) => String(r.LoaiSP).trim()),
        },
        items: listRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

// 6. GET /api/stats/member-alerts?soNgayHetHan=7&soNgayLauTap=30
router.get('/member-alerts', async (req, res, next) => {
  try {
    const soNgayHetHan = Math.min(90, Math.max(1, Number.parseInt(req.query.soNgayHetHan, 10) || 7));
    const soNgayLauTap = Math.min(365, Math.max(1, Number.parseInt(req.query.soNgayLauTap, 10) || 30));

    const pool = await getPool();
    const t0 = performance.now();
    const [expiringRes, inactiveRes] = await Promise.all([
      pool
        .request()
        .input('SoNgay', sql.Int, soNgayHetHan)
        .query(`
          SELECT TOP (30)
            k.MaDKG,
            k.MaHV,
            h.HoTen,
            h.SoDT,
            g.TenGoi,
            k.NgayHetHan,
            DATEDIFF(DAY, CAST(SYSDATETIME() AS DATE), k.NgayHetHan) AS SoNgayConLai
          FROM dbo.DANGKYGOI k
          JOIN dbo.HOIVIEN h ON h.MaHV = k.MaHV
          JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
          WHERE k.TrangThai = N'Đang hoạt động'
            AND k.NgayHetHan >= CAST(SYSDATETIME() AS DATE)
            AND k.NgayHetHan <= DATEADD(DAY, @SoNgay, CAST(SYSDATETIME() AS DATE))
          ORDER BY k.NgayHetHan ASC, k.MaHV
        `),
      pool
        .request()
        .input('SoNgay', sql.Int, soNgayLauTap)
        .query(`
          SELECT TOP (30)
            h.MaHV,
            h.HoTen,
            h.SoDT,
            h.HangTV,
            lc.LanTapGanNhat,
            DATEDIFF(DAY, lc.LanTapGanNhat, SYSDATETIME()) AS SoNgayChuaTap
          FROM dbo.HOIVIEN h
          OUTER APPLY (
            SELECT MAX(c.TGVao) AS LanTapGanNhat
            FROM dbo.CHECKIN c
            WHERE c.MaHV = h.MaHV
          ) lc
          WHERE h.TrangThai = N'Đang hoạt động'
            AND EXISTS (
              SELECT 1 FROM dbo.DANGKYGOI k
              WHERE k.MaHV = h.MaHV
                AND k.TrangThai = N'Đang hoạt động'
                AND k.NgayHetHan >= CAST(SYSDATETIME() AS DATE)
            )
            AND (lc.LanTapGanNhat IS NULL OR lc.LanTapGanNhat < DATEADD(DAY, -@SoNgay, SYSDATETIME()))
          ORDER BY lc.LanTapGanNhat ASC, h.MaHV
        `),
    ]);
    const elapsedMs = roundMs(t0);

    res.json({
      ok: true,
      data: {
        elapsedMs,
        soNgayHetHan,
        soNgayLauTap,
        expiringSoon: expiringRes.recordset.map(trimRow),
        inactiveMembers: inactiveRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
