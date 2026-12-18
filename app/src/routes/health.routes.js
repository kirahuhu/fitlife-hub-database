const express = require('express');
const { getPool } = require('../db');

const router = express.Router();

// GET /api/health - Kiem tra ket noi SQL Server va thong tin co ban
router.get('/', async (_req, res, next) => {
  try {
    const pool = await getPool();
    const result = await pool.request().query(`
      SELECT
        @@SERVERNAME AS ServerName,
        DB_NAME() AS DatabaseName,
        SUSER_SNAME() AS LoginName,
        SYSDATETIME() AS ServerTime,
        (SELECT COUNT(*) FROM dbo.CHINHANH) AS SoChiNhanh,
        (SELECT COUNT(*) FROM dbo.HOIVIEN) AS SoHoiVien,
        (SELECT COUNT(*) FROM sys.procedures) AS SoStoredProcedure
    `);

    res.json({
      ok: true,
      data: result.recordset[0],
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
