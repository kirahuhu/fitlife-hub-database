/**
 * Script kiem thu nhanh Task 1 (khong lam ban du lieu DB):
 * 1. Ket noi SQL Server (FitLifeHub)
 * 2. Goi thu dbo.sp_CheckIn voi hoi vien chua co goi -> ky vong nhan ma loi 54001
 * 3. Goi thu dbo.sp_LapHoaDon voi TVP dbo.TTp_ChiTietHoaDon rong -> ky vong nhan ma loi 51001
 */
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const { sql, getPool, execProc, createChiTietHoaDonTVP, closePool } = require('./db');
const { parseSqlError } = require('./utils/sqlError');

async function run() {
  try {
    console.log('1) Kiem tra ket noi SQL Server...');
    const pool = await getPool();
    const info = await pool.request().query(`
      SELECT @@SERVERNAME AS ServerName, DB_NAME() AS DbName, SUSER_SNAME() AS LoginName
    `);
    console.log('   OK:', info.recordset[0]);

    console.log('2) Goi thu dbo.sp_CheckIn (HV0002, CN001) de kiem tra bat ma loi 5xxxx...');
    try {
      const ci = await execProc('dbo.sp_CheckIn', [
        { name: 'MaHV', type: sql.Char(10), value: 'HV0002' },
        { name: 'MaCN', type: sql.Char(5), value: 'CN001' },
        { name: 'TGVao', type: sql.DateTime2, value: null },
        { name: 'CuaKiemSoat', type: sql.VarChar(10), value: 'GATE01' },
      ]);
      console.log('   Check-in thanh cong:', ci.recordset[0]);
    } catch (err) {
      const parsed = parseSqlError(err);
      console.log(
        `   Bat duoc loi SQL ${parsed.payload.error.sqlErrorNumber} (HTTP ${parsed.httpStatus}): ${parsed.payload.error.message}`
      );
    }

    console.log('3) Goi thu dbo.sp_LapHoaDon voi TVP dbo.TTp_ChiTietHoaDon rong (verify TVP binding)...');
    try {
      const emptyTvp = createChiTietHoaDonTVP([]);
      await execProc('dbo.sp_LapHoaDon', [
        { name: 'MaHV', type: sql.Char(10), value: 'HV0002' },
        { name: 'MaNV', type: sql.Char(10), value: 'NV0001' },
        { name: 'MaCN', type: sql.Char(5), value: 'CN001' },
        { name: 'ChiTiet', value: emptyTvp },
        { name: 'GiamGia', type: sql.Decimal(12, 0), value: 0 },
      ]);
      console.log('   Unexpected success');
    } catch (err) {
      const parsed = parseSqlError(err);
      console.log(
        `   TVP hoat dong OK -> SQL tra loi ${parsed.payload.error.sqlErrorNumber}: ${parsed.payload.error.message}`
      );
    }
  } finally {
    await closePool();
  }
}

run().catch((err) => {
  console.error('TEST THAT BAI:', err.message);
  process.exit(1);
});
