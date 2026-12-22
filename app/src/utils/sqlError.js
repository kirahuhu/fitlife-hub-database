/**
 * Chuan hoa loi SQL Server (dac biet ma loi nghiep vu 5xxxx tu THROW trong SP/Trigger)
 * de tra JSON nhat quan cho giao dien web.
 */

const CONFLICT_SQL_CODES = new Set([53008, 53009, 54002, 54003]);

function parseSqlError(err) {
  const info = err?.originalError?.info || {};
  const sqlErrorNumber = err?.number ?? info.number ?? null;
  const sqlMessage = info.message || err?.message || 'Lỗi không xác định từ máy chủ.';
  const procName = err?.procName || info.procName || null;
  const lineNumber = err?.lineNumber ?? info.lineNumber ?? null;

  // Loi nghiep vu 50000-69999 do SP/Trigger THROW
  // (5xxxx: SP/trigger cot loi; 6xxxx: trigger 16, sp_HuyLichPT, sp_XacNhanHoanTap, sp_DieuChuyenNV, RB10)
  if (typeof sqlErrorNumber === 'number' && sqlErrorNumber >= 50000 && sqlErrorNumber <= 69999) {
    return {
      httpStatus: CONFLICT_SQL_CODES.has(sqlErrorNumber) ? 409 : 400,
      payload: {
        ok: false,
        error: {
          type: 'SQL_BUSINESS_ERROR',
          sqlErrorNumber,
          message: sqlMessage,
          procName,
          lineNumber,
        },
      },
    };
  }

  // Loi rang buoc CSDL (FK/CHECK 547, UNIQUE/PK 2627/2601)
  if (sqlErrorNumber === 547 || sqlErrorNumber === 2627 || sqlErrorNumber === 2601) {
    return {
      httpStatus: 400,
      payload: {
        ok: false,
        error: {
          type: 'SQL_CONSTRAINT_ERROR',
          sqlErrorNumber,
          message: sqlMessage,
          procName,
          lineNumber,
        },
      },
    };
  }

  // Loi ket noi SQL Server
  if (err?.code === 'ESOCKET' || err?.code === 'ELOGIN' || err?.code === 'ETIMEOUT') {
    return {
      httpStatus: 503,
      payload: {
        ok: false,
        error: {
          type: 'DB_CONNECTION_ERROR',
          sqlErrorNumber,
          code: err.code,
          message: `Không kết nối được SQL Server (${err.code}): ${sqlMessage}`,
        },
      },
    };
  }

  return {
    httpStatus: 500,
    payload: {
      ok: false,
      error: {
        type: 'INTERNAL_ERROR',
        sqlErrorNumber,
        message: sqlMessage,
      },
    },
  };
}

function sqlErrorMiddleware(err, _req, res, _next) {
  const { httpStatus, payload } = parseSqlError(err);
  if (httpStatus >= 500) {
    console.error('[SERVER ERROR]', err);
  }
  res.status(httpStatus).json(payload);
}

module.exports = {
  parseSqlError,
  sqlErrorMiddleware,
};
