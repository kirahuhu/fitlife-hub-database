const express = require('express');
const { sql, getPool, execProc, trimRow } = require('../db');

const router = express.Router();

// GET /api/checkin/meta - Lay danh sach chi nhanh & hoi vien de chon nhanh khi test
router.get('/meta', async (_req, res, next) => {
  try {
    const pool = await getPool();
    const [branchesRes, membersRes] = await Promise.all([
      pool.request().query(`
        SELECT MaCN, TenCN, TrangThai
        FROM dbo.CHINHANH
        ORDER BY MaCN
      `),
      pool.request().query(`
        SELECT TOP (20) MaHV, HoTen, SoDT, TrangThai
        FROM dbo.HOIVIEN
        ORDER BY MaHV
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
