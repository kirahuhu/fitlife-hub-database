const express = require('express');
const { performance } = require('perf_hooks');
const { sql, getPool, trimRow } = require('../db');

const router = express.Router();

function parseDateParam(raw, fallbackIso) {
  const s = String(raw || '').trim() || fallbackIso;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) return null;
  const [y, m, d] = s.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  if (
    Number.isNaN(dt.getTime()) ||
    dt.getUTCFullYear() !== y ||
    dt.getUTCMonth() !== m - 1 ||
    dt.getUTCDate() !== d
  ) {
    return null;
  }
  return { iso: s, date: dt };
}

function roundMs(start) {
  return Math.round((performance.now() - start) * 10) / 10;
}

// GET /api/perf/meta - Thong tin quy mo bang hien tai va ngay da tong hop
router.get('/meta', async (_req, res, next) => {
  try {
    const pool = await getPool();
    const [countsRes, aggRangeRes] = await Promise.all([
      pool.request().query(`
        SELECT
          DB_NAME() AS DatabaseName,
          (SELECT COUNT(*) FROM dbo.HOIVIEN) AS SoHoiVien,
          (SELECT COUNT(*) FROM dbo.HOADON) AS SoHoaDon,
          (SELECT COUNT(*) FROM dbo.CHECKIN) AS SoCheckIn,
          (SELECT COUNT(*) FROM dbo.TONGHOP_CHECKIN_GIO) AS SoDongTongHopCheckIn
      `),
      pool.request().query(`
        SELECT
          MIN(Ngay) AS NgayTongHopMin,
          MAX(Ngay) AS NgayTongHopMax,
          (SELECT MIN(CAST(TGVao AS DATE)) FROM dbo.CHECKIN) AS CheckInMin,
          (SELECT MAX(CAST(TGVao AS DATE)) FROM dbo.CHECKIN) AS CheckInMax
        FROM dbo.TONGHOP_CHECKIN_GIO
      `),
    ]);

    res.json({
      ok: true,
      data: {
        counts: countsRes.recordset[0] || {},
        ranges: aggRangeRes.recordset[0] || {},
      },
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/perf/compare?bao_cao=doanhthu|checkin&maCN=&nam=2026&tuNgay=&denNgay=
// So sanh thoi gian chay giua truy van goc (khong toi uu) va giai phap toi uu (indexed view / bang tong hop)
router.get('/compare', async (req, res, next) => {
  try {
    const baoCao = String(req.query.bao_cao || 'doanhthu').trim().toLowerCase();
    const maCN = String(req.query.maCN || '').trim() || null;
    const nam = Number.parseInt(req.query.nam, 10) || 2026;
    const pool = await getPool();

    if (baoCao === 'doanhthu') {
      const tu = parseDateParam(req.query.tuNgay, `${nam}-01-01`);
      const den = parseDateParam(req.query.denNgay, `${nam}-12-31`);
      if (!tu || !den) {
        return res.status(400).json({
          ok: false,
          error: { type: 'VALIDATION_ERROR', message: 'Khoảng ngày không hợp lệ (YYYY-MM-DD).' },
        });
      }

      const denExclusive = new Date(den.date.getTime() + 86400000);

      // (A) Khong toi uu: GROUP BY truc tiep tren bang HOADON (chan optimizer tu dong dung indexed view)
      const tSlow = performance.now();
      const slowRes = await pool
        .request()
        .input('MaCN', sql.Char(5), maCN)
        .input('Tu', sql.DateTime2, tu.date)
        .input('DenEx', sql.DateTime2, denExclusive)
        .query(`
          SELECT
            h.MaCN,
            c.TenCN,
            YEAR(h.NgayLap) AS Nam,
            MONTH(h.NgayLap) AS Thang,
            SUM(h.TongTien) AS DoanhThu,
            COUNT(*) AS SoHoaDon
          FROM dbo.HOADON AS h
          JOIN dbo.CHINHANH AS c ON c.MaCN = h.MaCN
          WHERE h.TrangThai = N'Đã thanh toán'
            AND h.NgayLap >= @Tu
            AND h.NgayLap < @DenEx
            AND (@MaCN IS NULL OR h.MaCN = @MaCN)
          GROUP BY h.MaCN, c.TenCN, YEAR(h.NgayLap), MONTH(h.NgayLap)
          ORDER BY Nam, Thang, h.MaCN
          OPTION (EXPAND VIEWS, RECOMPILE)
        `);
      const slowMs = roundMs(tSlow);

      // (B) Co toi uu: doc indexed view dbo.vw_DoanhThu_CN_Ngay WITH (NOEXPAND)
      const tFast = performance.now();
      const fastRes = await pool
        .request()
        .input('MaCN', sql.Char(5), maCN)
        .input('TuNgay', sql.Date, tu.date)
        .input('DenNgay', sql.Date, den.date)
        .query(`
          SELECT
            v.MaCN,
            c.TenCN,
            YEAR(v.Ngay) AS Nam,
            MONTH(v.Ngay) AS Thang,
            SUM(v.DoanhThu) AS DoanhThu,
            CAST(SUM(v.SoHoaDon) AS INT) AS SoHoaDon
          FROM dbo.vw_DoanhThu_CN_Ngay AS v WITH (NOEXPAND)
          JOIN dbo.CHINHANH AS c ON c.MaCN = v.MaCN
          WHERE v.Ngay >= @TuNgay
            AND v.Ngay <= @DenNgay
            AND (@MaCN IS NULL OR v.MaCN = @MaCN)
          GROUP BY v.MaCN, c.TenCN, YEAR(v.Ngay), MONTH(v.Ngay)
          ORDER BY Nam, Thang, v.MaCN
          OPTION (RECOMPILE)
        `);
      const fastMs = roundMs(tFast);

      const slowRows = slowRes.recordset.map(trimRow);
      const fastRows = fastRes.recordset.map(trimRow);

      const sig = (rows) =>
        rows.map((r) => `${r.MaCN}|${r.Nam}|${r.Thang}|${Number(r.DoanhThu)}|${Number(r.SoHoaDon)}`).join(';');
      const resultsMatch = sig(slowRows) === sig(fastRows);
      const speedup = fastMs > 0 ? Math.round((slowMs / fastMs) * 10) / 10 : null;

      return res.json({
        ok: true,
        data: {
          baoCao: 'doanhthu',
          title: 'Báo cáo doanh thu theo chi nhánh & tháng',
          filterText: `${tu.iso} → ${den.iso}${maCN ? ` · ${maCN}` : ' · Toàn hệ thống'}`,
          resultsMatch,
          speedup,
          unoptimized: {
            label: 'Không tối ưu (Quét bảng hóa đơn gốc)',
            elapsedMs: slowMs,
            rowCount: slowRows.length,
            totalValue: slowRows.reduce((s, r) => s + Number(r.DoanhThu || 0), 0),
          },
          optimized: {
            label: 'Có tối ưu (Indexed View doanh thu theo ngày)',
            elapsedMs: fastMs,
            rowCount: fastRows.length,
            totalValue: fastRows.reduce((s, r) => s + Number(r.DoanhThu || 0), 0),
          },
          sampleRows: fastRows.slice(0, 15),
        },
      });
    }

    if (baoCao === 'checkin') {
      // Mac dinh chon khoang ngay da duoc tong hop trong TONGHOP_CHECKIN_GIO (neu khong truyen)
      let tu = parseDateParam(req.query.tuNgay, '');
      let den = parseDateParam(req.query.denNgay, '');

      if (!tu || !den) {
        const rangeRes = await pool.request().query(`
          SELECT MIN(Ngay) AS MinN, MAX(Ngay) AS MaxN FROM dbo.TONGHOP_CHECKIN_GIO
        `);
        const minN = rangeRes.recordset[0]?.MinN;
        const maxN = rangeRes.recordset[0]?.MaxN;
        if (minN && maxN) {
          tu = { iso: new Date(minN).toISOString().slice(0, 10), date: new Date(minN) };
          den = { iso: new Date(maxN).toISOString().slice(0, 10), date: new Date(maxN) };
        } else {
          tu = parseDateParam(`${nam}-01-01`, '2026-01-01');
          den = parseDateParam(`${nam}-12-31`, '2026-12-31');
        }
      }

      const denExclusive = new Date(den.date.getTime() + 86400000);

      // (A) Khong toi uu: GROUP BY truc tiep tren bang CHECKIN
      const tSlow = performance.now();
      const slowRes = await pool
        .request()
        .input('MaCN', sql.Char(5), maCN)
        .input('Tu', sql.DateTime2, tu.date)
        .input('DenEx', sql.DateTime2, denExclusive)
        .query(`
          SELECT
            CAST(ci.TGVao AS DATE) AS Ngay,
            ci.MaCN,
            DATEPART(HOUR, ci.TGVao) AS Gio,
            COUNT(*) AS SoLuotVao,
            COUNT(DISTINCT ci.MaHV) AS SoHoiVien
          FROM dbo.CHECKIN AS ci
          WHERE ci.TGVao >= @Tu
            AND ci.TGVao < @DenEx
            AND (@MaCN IS NULL OR ci.MaCN = @MaCN)
          GROUP BY CAST(ci.TGVao AS DATE), ci.MaCN, DATEPART(HOUR, ci.TGVao)
          ORDER BY Ngay, ci.MaCN, Gio
          OPTION (RECOMPILE)
        `);
      const slowMs = roundMs(tSlow);

      // (B) Co toi uu: doc bang tong hop TONGHOP_CHECKIN_GIO
      const tFast = performance.now();
      const fastRes = await pool
        .request()
        .input('MaCN', sql.Char(5), maCN)
        .input('TuNgay', sql.Date, tu.date)
        .input('DenNgay', sql.Date, den.date)
        .query(`
          SELECT
            t.Ngay,
            t.MaCN,
            CAST(t.Gio AS INT) AS Gio,
            t.SoLuotVao,
            t.SoHoiVien
          FROM dbo.TONGHOP_CHECKIN_GIO AS t
          WHERE t.Ngay >= @TuNgay
            AND t.Ngay <= @DenNgay
            AND (@MaCN IS NULL OR t.MaCN = @MaCN)
          ORDER BY t.Ngay, t.MaCN, t.Gio
          OPTION (RECOMPILE)
        `);
      const fastMs = roundMs(tFast);

      const slowRows = slowRes.recordset.map(trimRow);
      const fastRows = fastRes.recordset.map(trimRow);

      const sig = (rows) =>
        rows
          .map(
            (r) =>
              `${new Date(r.Ngay).toISOString().slice(0, 10)}|${r.MaCN}|${Number(r.Gio)}|${Number(r.SoLuotVao)}|${Number(r.SoHoiVien)}`
          )
          .join(';');
      const resultsMatch = sig(slowRows) === sig(fastRows);
      const speedup = fastMs > 0 ? Math.round((slowMs / fastMs) * 10) / 10 : null;

      return res.json({
        ok: true,
        data: {
          baoCao: 'checkin',
          title: 'Báo cáo lượt check-in theo khung giờ',
          filterText: `${tu.iso} → ${den.iso}${maCN ? ` · ${maCN}` : ' · Toàn hệ thống'}`,
          resultsMatch,
          speedup,
          note:
            fastRows.length === 0 && slowRows.length > 0
              ? 'Bảng tổng hợp chưa có dữ liệu cho các ngày này (cần chạy job tổng hợp cuối ngày cho các ngày đã kết thúc).'
              : null,
          unoptimized: {
            label: 'Không tối ưu (Quét bảng nhật ký check-in gốc)',
            elapsedMs: slowMs,
            rowCount: slowRows.length,
            totalValue: slowRows.reduce((s, r) => s + Number(r.SoLuotVao || 0), 0),
          },
          optimized: {
            label: 'Có tối ưu (Đọc bảng tổng hợp theo giờ)',
            elapsedMs: fastMs,
            rowCount: fastRows.length,
            totalValue: fastRows.reduce((s, r) => s + Number(r.SoLuotVao || 0), 0),
          },
          sampleRows: (fastRows.length ? fastRows : slowRows).slice(0, 15),
        },
      });
    }

    return res.status(400).json({
      ok: false,
      error: { type: 'VALIDATION_ERROR', message: 'Tham số bao_cao phải là doanhthu hoặc checkin.' },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
