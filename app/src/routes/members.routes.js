const express = require('express');
const { sql, getPool, execProc, trimRow } = require('../db');

const router = express.Router();

function parseOptionalDateOnly(raw) {
  if (raw === undefined || raw === null || String(raw).trim() === '') return null;
  const s = String(raw).trim();
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return undefined;
  const [y, m, d] = s.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  if (
    Number.isNaN(dt.getTime()) ||
    dt.getUTCFullYear() !== y ||
    dt.getUTCMonth() !== m - 1 ||
    dt.getUTCDate() !== d
  ) {
    return undefined;
  }
  return dt;
}

// GET /api/members?q=&maCN=&hang=&trangThai=&page=1&pageSize=20
// Tra cuu hoi vien co phan trang OFFSET/FETCH (phu hop DB 100k+ dong)
router.get('/', async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim();
    const trangThai = String(req.query.trangThai || '').trim();
    const hangTV = String(req.query.hang || req.query.hangTV || '').trim();
    const maCN = String(req.query.maCN || '').trim();
    const page = Math.max(1, Number.parseInt(req.query.page, 10) || 1);
    const pageSize = Math.min(100, Math.max(1, Number.parseInt(req.query.pageSize, 10) || 20));
    const offset = (page - 1) * pageSize;

    const pool = await getPool();

    const bindFilters = (r) =>
      r
        .input('Q', sql.NVarChar(100), q ? `%${q}%` : null)
        .input('TrangThai', sql.NVarChar(20), trangThai || null)
        .input('HangTV', sql.VarChar(10), hangTV || null)
        .input('MaCN', sql.Char(5), maCN || null);

    const whereClause = `
      WHERE (@Q IS NULL
             OR h.MaHV LIKE @Q
             OR h.HoTen LIKE @Q
             OR h.SoDT LIKE @Q
             OR h.MaThe LIKE @Q)
        AND (@TrangThai IS NULL OR h.TrangThai = @TrangThai)
        AND (@HangTV IS NULL OR h.HangTV = @HangTV)
        AND (@MaCN IS NULL
             OR EXISTS (SELECT 1 FROM dbo.HOADON hd WHERE hd.MaHV = h.MaHV AND hd.MaCN = @MaCN)
             OR EXISTS (SELECT 1 FROM dbo.CHECKIN ci WHERE ci.MaHV = h.MaHV AND ci.MaCN = @MaCN))
    `;

    const listReq = bindFilters(pool.request())
      .input('Offset', sql.Int, offset)
      .input('PageSize', sql.Int, pageSize);

    const countReq = bindFilters(pool.request());

    const [membersRes, countRes, summaryRes, filtersRes, branchesRes] = await Promise.all([
      listReq.query(`
        WITH PageRows AS (
          SELECT
            h.MaHV, h.HoTen, h.SoDT, h.Email, h.CCCD, h.GioiTinh,
            h.NgaySinh, h.NgayDangKy, h.TrangThai, h.MaThe,
            h.HangTV, h.DiemLoyalty, h.ChiTieuNam
          FROM dbo.HOIVIEN h
          ${whereClause}
          ORDER BY h.MaHV
          OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY
        )
        SELECT
          p.*,
          ISNULL(pk.SoGoiHoatDong, 0) AS SoGoiHoatDong,
          pk.NgayHetHanXaNhat
        FROM PageRows p
        OUTER APPLY (
          SELECT
            COUNT(*) AS SoGoiHoatDong,
            MAX(k.NgayHetHan) AS NgayHetHanXaNhat
          FROM dbo.DANGKYGOI k
          WHERE k.MaHV = p.MaHV
            AND k.TrangThai = N'Đang hoạt động'
        ) pk
        ORDER BY p.MaHV
      `),
      countReq.query(`
        SELECT COUNT(*) AS Total
        FROM dbo.HOIVIEN h
        ${whereClause}
      `),
      pool.request().query(`
        SELECT
          COUNT(*) AS TongHoiVien,
          SUM(CASE WHEN TrangThai = N'Đang hoạt động' THEN 1 ELSE 0 END) AS DangHoatDong,
          ISNULL(SUM(CAST(DiemLoyalty AS BIGINT)), 0) AS TongDiemLoyalty,
          (SELECT COUNT(*) FROM dbo.DANGKYGOI WHERE TrangThai = N'Đang hoạt động') AS GoiDangHoatDong,
          (SELECT COUNT(*) FROM dbo.CHECKIN WHERE TGRa IS NULL) AS DangTapTrongPhong
        FROM dbo.HOIVIEN
      `),
      pool.request().query(`
        SELECT DISTINCT TrangThai AS Value, 'trangThai' AS Kind FROM dbo.HOIVIEN
        UNION ALL
        SELECT DISTINCT CAST(HangTV AS NVARCHAR(20)) AS Value, 'hangTV' AS Kind FROM dbo.HOIVIEN
      `),
      pool.request().query(`
        SELECT MaCN, TenCN, TrangThai
        FROM dbo.CHINHANH
        ORDER BY MaCN
      `),
    ]);

    const items = membersRes.recordset.map(trimRow);
    const total = Number(countRes.recordset[0]?.Total || 0);
    const totalPages = Math.max(1, Math.ceil(total / pageSize));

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
        items,
        members: items,
        total,
        page,
        pageSize,
        totalPages,
        summary: summaryRes.recordset[0] || {},
        filters: {
          trangThaiList,
          hangTVList,
          branches: branchesRes.recordset.map(trimRow),
        },
      },
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/members - Them hoi vien moi qua dbo.sp_ThemHoiVien (RB01-RB04, ma loi 67xxx)
router.post('/', async (req, res, next) => {
  try {
    const hoTen = req.body?.hoTen ?? '';
    const soDT = req.body?.soDT ?? '';
    const cccd = req.body?.cccd ?? '';
    const ngaySinh = parseOptionalDateOnly(req.body?.ngaySinh);
    const email = req.body?.email ? String(req.body.email).trim() : null;
    const gioiTinh = req.body?.gioiTinh ? String(req.body.gioiTinh).trim() : null;
    const maThe = req.body?.maThe ? String(req.body.maThe).trim() : null;

    if (ngaySinh === undefined) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Ngày sinh không đúng định dạng YYYY-MM-DD.' },
      });
    }

    const result = await execProc('dbo.sp_ThemHoiVien', [
      { name: 'HoTen', type: sql.NVarChar(100), value: hoTen },
      { name: 'SoDT', type: sql.VarChar(10), value: soDT },
      { name: 'CCCD', type: sql.Char(12), value: cccd },
      { name: 'NgaySinh', type: sql.Date, value: ngaySinh },
      { name: 'Email', type: sql.VarChar(100), value: email },
      { name: 'GioiTinh', type: sql.NVarChar(5), value: gioiTinh },
      { name: 'MaThe', type: sql.VarChar(20), value: maThe },
    ]);

    res.status(201).json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

// PUT /api/members/:maHV - Cap nhat thong tin ca nhan / trang thai qua dbo.sp_CapNhatHoiVien
router.put('/:maHV', async (req, res, next) => {
  try {
    const maHV = String(req.params.maHV || '').trim();
    const hasField = (k) => Object.prototype.hasOwnProperty.call(req.body || {}, k);

    const ngaySinh = hasField('ngaySinh') ? parseOptionalDateOnly(req.body.ngaySinh) : null;
    if (ngaySinh === undefined) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Ngày sinh không đúng định dạng YYYY-MM-DD.' },
      });
    }

    const result = await execProc('dbo.sp_CapNhatHoiVien', [
      { name: 'MaHV', type: sql.Char(10), value: maHV },
      { name: 'HoTen', type: sql.NVarChar(100), value: hasField('hoTen') ? req.body.hoTen : null },
      { name: 'SoDT', type: sql.VarChar(10), value: hasField('soDT') ? req.body.soDT : null },
      { name: 'Email', type: sql.VarChar(100), value: hasField('email') ? req.body.email ?? '' : null },
      { name: 'CCCD', type: sql.Char(12), value: hasField('cccd') ? req.body.cccd : null },
      { name: 'GioiTinh', type: sql.NVarChar(5), value: hasField('gioiTinh') ? req.body.gioiTinh ?? '' : null },
      { name: 'NgaySinh', type: sql.Date, value: ngaySinh },
      { name: 'MaThe', type: sql.VarChar(20), value: hasField('maThe') ? req.body.maThe : null },
      { name: 'TrangThai', type: sql.NVarChar(20), value: hasField('trangThai') ? req.body.trangThai : null },
    ]);

    res.json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

// DELETE /api/members/:maHV - Xoa mem hoi vien qua dbo.sp_NgungHoiVien
router.delete('/:maHV', async (req, res, next) => {
  try {
    const maHV = String(req.params.maHV || '').trim();
    const result = await execProc('dbo.sp_NgungHoiVien', [
      { name: 'MaHV', type: sql.Char(10), value: maHV },
    ]);

    res.json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/members/lookup?q=&maHV=&limit=30&includePackages=0|1
// Tim kiem hoi vien truc tiep tu server cho o chon o trang Hoa don va Check-in
router.get('/lookup', async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim();
    const maHV = String(req.query.maHV || '').trim();
    const includePackages = String(req.query.includePackages || '0') === '1';
    const limit = Math.min(50, Math.max(1, Number.parseInt(req.query.limit, 10) || 30));

    const pool = await getPool();
    const request = pool
      .request()
      .input('Limit', sql.Int, limit)
      .input('MaHV', sql.Char(10), maHV || null)
      .input('Q', sql.NVarChar(100), q ? `%${q}%` : null);

    const baseQuery = includePackages
      ? `
        WITH Matched AS (
          SELECT TOP (@Limit)
            h.MaHV, h.HoTen, h.SoDT, h.TrangThai, h.HangTV, h.DiemLoyalty, h.MaThe
          FROM dbo.HOIVIEN h
          WHERE (@MaHV IS NOT NULL AND h.MaHV = @MaHV)
             OR (
               @MaHV IS NULL AND (
                 @Q IS NULL
                 OR h.MaHV LIKE @Q
                 OR h.HoTen LIKE @Q
                 OR h.SoDT LIKE @Q
                 OR h.MaThe LIKE @Q
               )
             )
          ORDER BY CASE WHEN h.TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, h.MaHV
        )
        SELECT
          m.*,
          ISNULL(pk.SoGoiHoatDong, 0) AS SoGoiHoatDong
        FROM Matched m
        OUTER APPLY (
          SELECT COUNT(*) AS SoGoiHoatDong
          FROM dbo.DANGKYGOI k
          WHERE k.MaHV = m.MaHV
            AND k.TrangThai = N'Đang hoạt động'
        ) pk
        ORDER BY CASE WHEN m.TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, m.MaHV
      `
      : `
        SELECT TOP (@Limit)
          h.MaHV, h.HoTen, h.SoDT, h.TrangThai, h.HangTV, h.DiemLoyalty, h.MaThe
        FROM dbo.HOIVIEN h
        WHERE (@MaHV IS NOT NULL AND h.MaHV = @MaHV)
           OR (
             @MaHV IS NULL AND (
               @Q IS NULL
               OR h.MaHV LIKE @Q
               OR h.HoTen LIKE @Q
               OR h.SoDT LIKE @Q
               OR h.MaThe LIKE @Q
             )
           )
        ORDER BY CASE WHEN h.TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, h.MaHV
      `;

    const result = await request.query(baseQuery);
    res.json({
      ok: true,
      data: result.recordset.map(trimRow),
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
