const express = require('express');

const router = express.Router();

/**
 * Khung API cho Task 3 (Khoi):
 * - POST /api/pt/bookings -> goi dbo.sp_DatLichPT(@MaDKG, @MaPT, @MaCN, @NgayGioTap, @ThoiLuongPhut)
 * - GET  /api/pt/reports/revenue -> truy van tu dbo.vw_HoaDon_ThanhToan / Scenario_10
 * - GET  /api/pt/reports/performance -> hieu suat PT
 *
 * Them route tai day de tranh conflict voi checkin.routes.js va invoices.routes.js.
 */
router.get('/status', (_req, res) => {
  res.json({
    ok: true,
    message: 'PT & Reports module placeholder (Task 3 - Khoi).',
  });
});

module.exports = router;
