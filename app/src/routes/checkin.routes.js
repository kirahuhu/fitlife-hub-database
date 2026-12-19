const express = require('express');
const { sql, getPool, execProc, trimRow } = require('../db');

const router = express.Router();

// GET /api/checkin/meta - Danh sach chi nhanh & toan bo hoi vien (+ so goi hoat dong)
router.get('/meta', async (_req, res, next) => {
  try {
    const pool = await getPool();
    const [branchesRes, membersRes] = await Promise.all([
      pool.request().query(`
        SELECT MaCN, TenCN, TrangThai
        FROM dbo.CHINHANH
        ORDER BY CASE WHEN TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, MaCN
      `),
      pool.request().query(`
        SELECT
          h.MaHV,
          h.HoTen,
          h.SoDT,
          h.TrangThai,
          ISNULL(pk.SoGoiHoatDong, 0) AS SoGoiHoatDong
        FROM dbo.HOIVIEN h
        OUTER APPLY (
          SELECT COUNT(*) AS SoGoiHoatDong
          FROM dbo.DANGKYGOI k
          WHERE k.MaHV = h.MaHV
            AND k.TrangThai = N'Đang hoạt động'
        ) pk
        ORDER BY
          CASE WHEN ISNULL(pk.SoGoiHoatDong, 0) > 0 THEN 0 ELSE 1 END,
          h.MaHV
      `),
    ]);

    res.json({
      ok: true,
      data: {
        branches: branchesRes.recordset.map(trimRow),
        members: membersRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/checkin/active?maCN=CN001
// Danh sach cac luot dang tap chua check-out (TGRa IS NULL) + 20 luot gan nhat
router.get('/active', async (req, res, next) => {
  try {
    const maCN = String(req.query.maCN || '').trim() || null;
    const pool = await getPool();

    const [activeRes, recentRes] = await Promise.all([
      pool
        .request()
        .input('MaCN', sql.Char(5), maCN)
        .query(`
          SELECT
            c.MaCheckIn,
            c.MaHV,
            h.HoTen,
            h.SoDT,
            c.MaCN,
            cn.TenCN,
            c.TGVao,
            c.CuaKiemSoat,
            DATEDIFF(MINUTE, c.TGVao, SYSDATETIME()) AS PhutDaTap
          FROM dbo.CHECKIN c
          JOIN dbo.HOIVIEN h ON h.MaHV = c.MaHV
          LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = c.MaCN
          WHERE c.TGRa IS NULL
            AND (@MaCN IS NULL OR c.MaCN = @MaCN)
          ORDER BY c.TGVao DESC, c.MaCheckIn DESC
        `),
      pool
        .request()
        .input('MaCN', sql.Char(5), maCN)
        .query(`
          SELECT TOP (20)
            c.MaCheckIn,
            c.MaHV,
            h.HoTen,
            c.MaCN,
            cn.TenCN,
            c.TGVao,
            c.TGRa,
            c.CuaKiemSoat
          FROM dbo.CHECKIN c
          JOIN dbo.HOIVIEN h ON h.MaHV = c.MaHV
          LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = c.MaCN
          WHERE (@MaCN IS NULL OR c.MaCN = @MaCN)
          ORDER BY c.TGVao DESC, c.MaCheckIn DESC
        `),
    ]);

    res.json({
      ok: true,
      data: {
        active: activeRes.recordset.map(trimRow),
        recent: recentRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/checkin/right?maHV=HV0002&maCN=CN001
// Goi inline TVF fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, @ThoiDiem) - 3 tham so (sau PR #1)
router.get('/right', async (req, res, next) => {
  try {
    const maHV = String(req.query.maHV || '').trim();
    const maCN = req.query.maCN ? String(req.query.maCN).trim() : null;

    if (!maHV) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Vui lòng nhập MaHV.' },
      });
    }

    const pool = await getPool();
    const result = await pool
      .request()
      .input('MaHV', sql.Char(10), maHV)
      .input('MaCN', sql.Char(5), maCN || null)
      .query(`
        SELECT HasRight, MaDKG, MaGoi, LyDo
        FROM dbo.fn_KiemTraQuyenCheckIn(@MaHV, @MaCN, SYSDATETIME())
      `);

    res.json({
      ok: true,
      data: trimRow(result.recordset[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/checkin - Goi dbo.sp_CheckIn(@MaHV, @MaCN, @TGVao, @CuaKiemSoat)
router.post('/', async (req, res, next) => {
  try {
    const maHV = String(req.body?.maHV || '').trim();
    const maCN = String(req.body?.maCN || '').trim();
    const cuaKiemSoat = req.body?.cuaKiemSoat ? String(req.body.cuaKiemSoat).trim() : null;

    if (!maHV || !maCN) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Vui lòng nhập đầy đủ MaHV và MaCN.' },
      });
    }

    const result = await execProc('dbo.sp_CheckIn', [
      { name: 'MaHV', type: sql.Char(10), value: maHV },
      { name: 'MaCN', type: sql.Char(5), value: maCN },
      { name: 'TGVao', type: sql.DateTime2, value: null },
      { name: 'CuaKiemSoat', type: sql.VarChar(10), value: cuaKiemSoat },
    ]);

    res.status(201).json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/checkin/checkout - Goi dbo.sp_CheckOut(@MaHV, @MaCN, @TGRa)
router.post('/checkout', async (req, res, next) => {
  try {
    const maHV = String(req.body?.maHV || '').trim();
    const maCN = req.body?.maCN ? String(req.body.maCN).trim() : null;

    if (!maHV) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Vui lòng nhập MaHV để check-out.' },
      });
    }

    const result = await execProc('dbo.sp_CheckOut', [
      { name: 'MaHV', type: sql.Char(10), value: maHV },
      { name: 'MaCN', type: sql.Char(5), value: maCN },
      { name: 'TGRa', type: sql.DateTime2, value: null },
    ]);

    res.json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
