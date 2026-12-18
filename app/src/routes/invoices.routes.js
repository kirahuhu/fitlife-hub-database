const express = require('express');
const { sql, execProc, createChiTietHoaDonTVP, trimRow } = require('../db');

const router = express.Router();

/**
 * Khung API Hoa don & Thanh toan cho Task 2 (Duy).
 * Mau goi Stored Procedure nhan TVP dbo.TTp_ChiTietHoaDon:
 *
 * POST /api/invoices
 * Body:
 * {
 *   "maHV": "HV0002",
 *   "maNV": "NV0001",
 *   "maCN": "CN001",
 *   "giamGia": 0,
 *   "items": [
 *     { "maGoi": "GOI001", "soLuong": 1 },
 *     { "maSP": "SP001", "soLuong": 2 }
 *   ]
 * }
 */
router.post('/', async (req, res, next) => {
  try {
    const maHV = String(req.body?.maHV || '').trim();
    const maNV = String(req.body?.maNV || '').trim();
    const maCN = String(req.body?.maCN || '').trim();
    const giamGia = Number(req.body?.giamGia || 0);
    const items = Array.isArray(req.body?.items) ? req.body.items : [];

    const tvp = createChiTietHoaDonTVP(items);

    const result = await execProc('dbo.sp_LapHoaDon', [
      { name: 'MaHV', type: sql.Char(10), value: maHV },
      { name: 'MaNV', type: sql.Char(10), value: maNV },
      { name: 'MaCN', type: sql.Char(5), value: maCN },
      { name: 'ChiTiet', value: tvp },
      { name: 'GiamGia', type: sql.Decimal(12, 0), value: giamGia },
    ]);

    res.status(201).json({
      ok: true,
      data: trimRow(result.recordset?.[0] || null),
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/invoices/:maHD/pay - Goi dbo.sp_ThanhToanHoaDon (hoan thien UI o Task 2)
router.post('/:maHD/pay', async (req, res, next) => {
  try {
    const maHD = String(req.params.maHD || '').trim();
    const hinhThucTT = String(req.body?.hinhThucTT || '').trim();
    const soTienNhan =
      req.body?.soTienNhan !== undefined && req.body?.soTienNhan !== null && req.body?.soTienNhan !== ''
        ? Number(req.body.soTienNhan)
        : null;

    const result = await execProc('dbo.sp_ThanhToanHoaDon', [
      { name: 'MaHD', type: sql.Char(10), value: maHD },
      { name: 'HinhThucTT', type: sql.NVarChar(20), value: hinhThucTT },
      { name: 'SoTienNhan', type: sql.Decimal(15, 0), value: soTienNhan },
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
