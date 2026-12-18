const express = require('express');
const { sql, getPool, trimRow } = require('../db');

const router = express.Router();

// GET /api/members?q=...&trangThai=...&hangTV=...
// Tra cuu hoi vien theo MaHV / SoDT / HoTen / MaThe + KPI tom tat
router.get('/', async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim();
    const trangThai = String(req.query.trangThai || '').trim();
    const hangTV = String(req.query.hangTV || '').trim();

    const pool = await getPool();

    const listReq = pool
      .request()
      .input('Q', sql.NVarChar(100), q ? `%${q}%` : null)
      .input('TrangThai', sql.NVarChar(20), trangThai || null)
      .input('HangTV', sql.VarChar(10), hangTV || null);

    const [membersRes, summaryRes, filtersRes] = await Promise.all([
      listReq.query(`
        SELECT
          h.MaHV,
          h.HoTen,
          h.SoDT,
          h.Email,
          h.GioiTinh,
          h.NgaySinh,
          h.NgayDangKy,
          h.TrangThai,
          h.MaThe,
          h.HangTV,
          h.DiemLoyalty,
          h.ChiTieuNam,
          ISNULL(pk.SoGoiHoatDong, 0) AS SoGoiHoatDong,
          pk.NgayHetHanXaNhat
        FROM dbo.HOIVIEN h
        OUTER APPLY (
          SELECT
            COUNT(*) AS SoGoiHoatDong,
            MAX(k.NgayHetHan) AS NgayHetHanXaNhat
          FROM dbo.DANGKYGOI k
          WHERE k.MaHV = h.MaHV
            AND k.TrangThai = N'Đang hoạt động'
        ) pk
        WHERE (@Q IS NULL
               OR h.MaHV LIKE @Q
               OR h.HoTen LIKE @Q
               OR h.SoDT LIKE @Q
               OR h.MaThe LIKE @Q)
          AND (@TrangThai IS NULL OR h.TrangThai = @TrangThai)
          AND (@HangTV IS NULL OR h.HangTV = @HangTV)
        ORDER BY h.MaHV
      `),
      pool.request().query(`
        SELECT
          COUNT(*) AS TongHoiVien,
          SUM(CASE WHEN TrangThai = N'Đang hoạt động' THEN 1 ELSE 0 END) AS DangHoatDong,
          ISNULL(SUM(DiemLoyalty), 0) AS TongDiemLoyalty,
          (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE TrangThai = N'Đang hoạt động') AS GoiDangHoatDong,
          (SELECT COUNT(*) FROM dbo.CHECKIN WHERE TGRa IS NULL) AS DangTapTrongPhong
        FROM dbo.HOIVIEN
      `),
      pool.request().query(`
        SELECT DISTINCT TrangThai AS Value, 'trangThai' AS Kind FROM dbo.HOIVIEN
        UNION ALL
        SELECT DISTINCT CAST(HangTV AS NVARCHAR(20)) AS Value, 'hangTV' AS Kind FROM dbo.HOIVIEN
      `),
    ]);

    const trangThaiList = filtersRes.recordset
      .filter((r) => r.Kind === 'trangThai')
      .map((r) => String(r.Value).trim())
      .sort();
    const hangTVList = filtersRes.recordset
      .filter((r) => r.Kind === 'hangTV')
      .map((r) => String(r.Value).trim())
      .sort();

    res.json({
      ok: true,
      data: {
        summary: summaryRes.recordset[0] || {},
        filters: {
          trangThaiList,
          hangTVList,
        },
        members: membersRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/members/:maHV - Chi tiet 1 hoi vien + goi dich vu + hoa don & check-in gan day
router.get('/:maHV', async (req, res, next) => {
  try {
    const maHV = String(req.params.maHV || '').trim();
    if (!maHV) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Thiếu mã hội viên.' },
      });
    }

    const pool = await getPool();
    const memberRes = await pool
      .request()
      .input('MaHV', sql.Char(10), maHV)
      .query(`
        SELECT
          MaHV, HoTen, SoDT, Email, CCCD, GioiTinh,
          NgaySinh, NgayDangKy, TrangThai, MaThe,
          HangTV, DiemLoyalty, ChiTieuNam
        FROM dbo.HOIVIEN
        WHERE MaHV = @MaHV
      `);

    if (!memberRes.recordset.length) {
      return res.status(404).json({
        ok: false,
        error: { type: 'NOT_FOUND', message: `Không tìm thấy hội viên ${maHV}.` },
      });
    }

    const [packagesRes, invoicesRes, checkinsRes] = await Promise.all([
      pool
        .request()
        .input('MaHV', sql.Char(10), maHV)
        .query(`
          SELECT
            k.MaDKG,
            k.MaGoi,
            k.MaHD,
            g.TenGoi,
            g.LoaiGoi,
            g.ThoiHan,
            k.NgayBD,
            k.NgayHetHan,
            k.SoBuoiConLai,
            k.GiaBan,
            k.TrangThai
          FROM dbo.DANGKYGOI k
          JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
          WHERE k.MaHV = @MaHV
          ORDER BY
            CASE WHEN k.TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END,
            k.NgayBD DESC,
            k.MaDKG DESC
        `),
      pool
        .request()
        .input('MaHV', sql.Char(10), maHV)
        .query(`
          SELECT TOP (10)
            MaHD, MaCN, TenCN, NgayLap, TongTien, GiamGia, HinhThucTT, TrangThai
          FROM dbo.vw_HoaDon_ThanhToan
          WHERE MaHV = @MaHV
          ORDER BY NgayLap DESC
        `),
      pool
        .request()
        .input('MaHV', sql.Char(10), maHV)
        .query(`
          SELECT TOP (10)
            c.MaCheckIn,
            c.MaCN,
            cn.TenCN,
            c.TGVao,
            c.TGRa,
            c.CuaKiemSoat
          FROM dbo.CHECKIN c
          LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = c.MaCN
          WHERE c.MaHV = @MaHV
          ORDER BY c.TGVao DESC
        `),
    ]);

    res.json({
      ok: true,
      data: {
        member: trimRow(memberRes.recordset[0]),
        packages: packagesRes.recordset.map(trimRow),
        invoices: invoicesRes.recordset.map(trimRow),
        checkins: checkinsRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
