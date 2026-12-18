const sql = require('mssql');

const dbConfig = {
  server: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT || 1433),
  database: process.env.DB_DATABASE || 'FitLifeHub',
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  pool: {
    max: 10,
    min: 0,
    idleTimeoutMillis: 30000,
  },
  options: {
    encrypt: String(process.env.DB_ENCRYPT || 'true').toLowerCase() === 'true',
    trustServerCertificate:
      String(process.env.DB_TRUST_SERVER_CERTIFICATE || 'true').toLowerCase() === 'true',
  },
};

let poolPromise = null;

/**
 * Lay connection pool dung chung cho toan bo app.
 */
async function getPool() {
  if (!dbConfig.user || !dbConfig.password) {
    throw new Error(
      'Thieu DB_USER hoac DB_PASSWORD trong app/.env. Hay copy app/.env.example thanh app/.env va dien thong tin ket noi.'
    );
  }
  if (!poolPromise) {
    poolPromise = new sql.ConnectionPool(dbConfig)
      .connect()
      .catch((err) => {
        poolPromise = null;
        throw err;
      });
  }
  return poolPromise;
}

/**
 * Helper goi Stored Procedure voi danh sach tham so co kieu ro rang.
 *
 * @param {string} procName - Ten SP, vi du: 'dbo.sp_CheckIn'
 * @param {Array<{name: string, type?: any, value: any}>} inputs
 *   - Tham so thuong: { name: 'MaHV', type: sql.Char(10), value: 'HV0001' }
 *   - Tham so TVP:    { name: 'ChiTiet', value: createChiTietHoaDonTVP(items) }
 */
async function execProc(procName, inputs = []) {
  const pool = await getPool();
  const request = pool.request();

  for (const param of inputs) {
    if (param.type) {
      request.input(param.name, param.type, param.value);
    } else {
      request.input(param.name, param.value);
    }
  }

  return request.execute(procName);
}

/**
 * Tao Table-Valued Parameter (TVP) khop chinh xac voi dbo.TTp_ChiTietHoaDon
 * (xem sql/04_Procedures_Functions_Triggers/01_TTp_ChiTietHoaDon.sql).
 *
 * @param {Array<{maSP?: string|null, maGoi?: string|null, soLuong: number}>} items
 * @returns {sql.Table}
 */
function createChiTietHoaDonTVP(items = []) {
  const table = new sql.Table('dbo.TTp_ChiTietHoaDon');
  table.columns.add('MaSP', sql.Char(10), { nullable: true });
  table.columns.add('MaGoi', sql.Char(10), { nullable: true });
  table.columns.add('SoLuong', sql.Int, { nullable: false });

  for (const item of items) {
    const maSP = item.maSP && String(item.maSP).trim() !== '' ? String(item.maSP).trim() : null;
    const maGoi = item.maGoi && String(item.maGoi).trim() !== '' ? String(item.maGoi).trim() : null;
    const soLuong = Number(item.soLuong);
    table.rows.add(maSP, maGoi, soLuong);
  }

  return table;
}

/**
 * Trim khoang trang du cua kieu CHAR(n) tra ve tu SQL Server.
 */
function trimRow(row) {
  if (!row || typeof row !== 'object') return row;
  const cleaned = {};
  for (const [k, v] of Object.entries(row)) {
    cleaned[k] = typeof v === 'string' ? v.trim() : v;
  }
  return cleaned;
}

async function closePool() {
  if (poolPromise) {
    const pool = await poolPromise;
    await pool.close();
    poolPromise = null;
  }
}

module.exports = {
  sql,
  getPool,
  execProc,
  createChiTietHoaDonTVP,
  trimRow,
  closePool,
};
