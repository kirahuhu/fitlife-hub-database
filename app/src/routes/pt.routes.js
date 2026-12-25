const express = require('express');
const { sql, getPool, execProc, trimRow } = require('../db');

const router = express.Router();
function parseSqlDateTime2(raw) {
    const str = String(raw || '').trim();
    const match = str.match(
        /^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?)?$/
    );
    if (!match) return null;

    const year = Number(match[1]);
    const month = Number(match[2]);
    const day = Number(match[3]);
    const hour = Number(match[4] ?? 0);
    const minute = Number(match[5] ?? 0);
    const second = Number(match[6] ?? 0);

    const date = new Date(Date.UTC(year, month - 1, day, hour, minute, second));
    if (
        Number.isNaN(date.getTime()) ||
        date.getUTCFullYear() !== year ||
        date.getUTCMonth() !== month - 1 ||
        date.getUTCDate() !== day ||
        date.getUTCHours() !== hour ||
        date.getUTCMinutes() !== minute ||
        date.getUTCSeconds() !== second
    ) {
        return null;
    }
    return date;
}
function parseOptionalDate(raw) {
    if (raw === undefined || raw === null || String(raw).trim() === '') {
        return { valid: true, value: null };
    }
    const str = String(raw).trim();
    if (!/^\d{4}-\d{2}-\d{2}$/.test(str)) {
        return { valid: false, value: null };
    }
    const date = parseSqlDateTime2(str);
    return date ? { valid: true, value: date } : { valid: false, value: null };
}

router.get('/status', (_req, res) => {
    res.json({
        ok: true,
        message: 'PT & Reports module is active (Task 3 - Khoi).',
    });
});

router.get('/meta', async (_req, res, next) => {
    try {
        const pool = await getPool();
        const [branchesRes, trainersRes, ptPackagesRes] = await Promise.all([
            pool.request().query(`
        SELECT
          MaCN,
          TenCN,
          CONVERT(VARCHAR(5), GioMo, 108) AS GioMo,
          CONVERT(VARCHAR(5), GioDong, 108) AS GioDong,
          TrangThai
        FROM dbo.CHINHANH
        ORDER BY CASE WHEN TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, MaCN
      `),
            pool.request().query(`
        SELECT
          hl.MaNV AS MaPT,
          nv.HoTen,
          nv.SoDT,
          hl.ChuyenMon,
          hl.TyLeHoaHong,
          ct.MaCN AS MaCNHienTai,
          cn.TenCN AS TenCNHienTai,
          ct.LoaiPhanCong
        FROM dbo.HLV hl
        JOIN dbo.NHANVIEN nv ON nv.MaNV = hl.MaNV
        OUTER APPLY (
          SELECT TOP (1) c.MaCN, c.LoaiPhanCong
          FROM dbo.CONGTAC c
          WHERE c.MaNV = hl.MaNV
            AND c.NgayKT IS NULL
          ORDER BY CASE WHEN c.LoaiPhanCong = N'Chính' THEN 0 ELSE 1 END, c.NgayBD DESC
        ) ct
        LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = ct.MaCN
        ORDER BY hl.MaNV
      `),
            pool.request().query(`
        SELECT
            k.MaDKG,
            k.MaHV,
            h.HoTen,
            h.SoDT,
            k.MaGoi,
            g.TenGoi,
            k.NgayBD,
            k.NgayHetHan,
            k.SoBuoiConLai,
            k.TrangThai
        FROM dbo.DANGKYGOI k
        JOIN dbo.HOIVIEN h ON h.MaHV = k.MaHV
        JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
        JOIN dbo.GOIPT gp ON gp.MaGoi = k.MaGoi
        ORDER BY
            CASE WHEN k.TrangThai = N'Đang hoạt động' AND ISNULL(k.SoBuoiConLai, 0) > 0 THEN 0 ELSE 1 END,
            k.NgayHetHan DESC,
            k.MaDKG DESC
      `),
        ]);

        res.json({
            ok: true,
            data: {
                branches: branchesRes.recordset.map(trimRow),
                trainers: trainersRes.recordset.map(trimRow),
                ptPackages: ptPackagesRes.recordset.map(trimRow),
            },
        });
    } catch (err) {
        next(err);
    }
});

router.get('/bookings', async (req, res, next) => {
    try {
        const maPT = String(req.query.maPT || '').trim() || null;
        const maCN = String(req.query.maCN || '').trim() || null;
        const trangThai = String(req.query.trangThai || '').trim() || null;

        const pool = await getPool();
        const [result, countRes] = await Promise.all([
            pool
                .request()
                .input('MaPT', sql.Char(10), maPT)
                .input('MaCN', sql.Char(5), maCN)
                .input('TrangThai', sql.NVarChar(20), trangThai)
                .query(`
        SELECT TOP (50)
          lh.MaLH,
          lh.MaDKG,
          dk.MaHV,
          hv.HoTen AS HoTenHoiVien,
          lh.MaPT,
          pt.HoTen AS TenPT,
          lh.MaCN,
          cn.TenCN,
          lh.NgayGioTap,
          lh.TrangThai,
          lh.DiemDanhGia,
          dk.SoBuoiConLai
        FROM dbo.LICHHENPT lh
        JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
        JOIN dbo.HOIVIEN hv ON hv.MaHV = dk.MaHV
        JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
        LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = lh.MaCN
        WHERE (@MaPT IS NULL OR lh.MaPT = @MaPT)
          AND (@MaCN IS NULL OR lh.MaCN = @MaCN)
          AND (@TrangThai IS NULL OR lh.TrangThai = @TrangThai)
        ORDER BY lh.NgayGioTap DESC, lh.MaLH DESC
      `),
            pool.request().query(`
        SELECT COUNT(*) AS TotalBooked
        FROM dbo.LICHHENPT
        WHERE TrangThai = N'Đã đặt'
      `),
        ]);

        res.json({
            ok: true,
            data: result.recordset.map(trimRow),
            totalBooked: Number(countRes.recordset[0]?.TotalBooked || 0),
        });
    } catch (err) {
        next(err);
    }
});

router.post('/bookings', async (req, res, next) => {
    try {
        const maDKG = String(req.body?.maDKG || '').trim();
        const maPT = String(req.body?.maPT || '').trim();
        const maCN = String(req.body?.maCN || '').trim();
        const ngayGioTapRaw = req.body?.ngayGioTap;
        const thoiLuongPhut =
            req.body?.thoiLuongPhut !== undefined && req.body?.thoiLuongPhut !== ''
                ? Number(req.body.thoiLuongPhut)
                : 60;

        if (!maDKG || !maPT || !maCN || !ngayGioTapRaw) {
            return res.status(400).json({
                ok: false,
                error: {
                    type: 'VALIDATION_ERROR',
                    message: 'Vui lòng nhập đầy đủ gói PT, HLV, chi nhánh và ngày giờ tập.',
                },
            });
        }

        const ngayGioTap = parseSqlDateTime2(ngayGioTapRaw);
        if (!ngayGioTap) {
            return res.status(400).json({
                ok: false,
                error: {
                    type: 'VALIDATION_ERROR',
                    message:
                        'Định dạng ngayGioTap không hợp lệ (dùng YYYY-MM-DDTHH:mm hoặc YYYY-MM-DD HH:mm:ss).',
                },
            });
        }

        if (!Number.isInteger(thoiLuongPhut) || thoiLuongPhut <= 0) {
            return res.status(400).json({
                ok: false,
                error: {
                    type: 'VALIDATION_ERROR',
                    message: 'Thời lượng buổi tập phải là số nguyên dương.',
                },
            });
        }

        const result = await execProc('dbo.sp_DatLichPT', [
            { name: 'MaDKG', type: sql.Char(10), value: maDKG },
            { name: 'MaPT', type: sql.Char(10), value: maPT },
            { name: 'MaCN', type: sql.Char(5), value: maCN },
            { name: 'NgayGioTap', type: sql.DateTime2, value: ngayGioTap },
            { name: 'ThoiLuongPhut', type: sql.Int, value: thoiLuongPhut },
        ]);

        res.status(201).json({
            ok: true,
            data: trimRow(result.recordset?.[0] || null),
        });
    } catch (err) {
        next(err);
    }
});

// POST /api/pt/bookings/:maLH/cancel - Huy lich PT qua dbo.sp_HuyLichPT (RB29, ma loi 62xxx)
router.post('/bookings/:maLH/cancel', async (req, res, next) => {
    try {
        const maLH = String(req.params.maLH || '').trim();
        if (!maLH) {
            return res.status(400).json({
                ok: false,
                error: { type: 'VALIDATION_ERROR', message: 'Thiếu mã lịch hẹn PT.' },
            });
        }

        const result = await execProc('dbo.sp_HuyLichPT', [
            { name: 'MaLH', type: sql.Char(10), value: maLH },
        ]);

        res.json({
            ok: true,
            data: trimRow(result.recordset?.[0] || null),
        });
    } catch (err) {
        next(err);
    }
});

// POST /api/pt/bookings/:maLH/complete - Xac nhan hoan thanh buoi PT qua dbo.sp_XacNhanHoanTap (RB30-31, ma loi 63xxx)
router.post('/bookings/:maLH/complete', async (req, res, next) => {
    try {
        const maLH = String(req.params.maLH || '').trim();
        const diemDanhGia = Number.parseInt(req.body?.diemDanhGia, 10);

        if (!maLH) {
            return res.status(400).json({
                ok: false,
                error: { type: 'VALIDATION_ERROR', message: 'Thiếu mã lịch hẹn PT.' },
            });
        }

        if (!Number.isInteger(diemDanhGia) || diemDanhGia < 1 || diemDanhGia > 5) {
            return res.status(400).json({
                ok: false,
                error: { type: 'VALIDATION_ERROR', message: 'Điểm đánh giá phải là số nguyên từ 1 đến 5.' },
            });
        }

        const result = await execProc('dbo.sp_XacNhanHoanTap', [
            { name: 'MaLH', type: sql.Char(10), value: maLH },
            { name: 'DiemDanhGia', type: sql.TinyInt, value: diemDanhGia },
        ]);

        res.json({
            ok: true,
            data: trimRow(result.recordset?.[0] || null),
        });
    } catch (err) {
        next(err);
    }
});

router.get('/reports/revenue', async (req, res, next) => {
    try {
        const maCN = String(req.query.maCN || '').trim() || null;
        const tuNgay = parseOptionalDate(req.query.tuNgay);
        const denNgay = parseOptionalDate(req.query.denNgay);

        if (!tuNgay.valid || !denNgay.valid) {
            return res.status(400).json({
                ok: false,
                error: {
                    type: 'VALIDATION_ERROR',
                    message: 'Tham số tuNgay / denNgay phải có định dạng YYYY-MM-DD.',
                },
            });
        }

        const pool = await getPool();
        const result = await pool
            .request()
            .input('MaCN', sql.Char(5), maCN)
            .input('TuNgay', sql.Date, tuNgay.value)
            .input('DenNgay', sql.Date, denNgay.value)
            .query(`
        SELECT
          MaCN,
          TenCN,
          YEAR(NgayLap) AS Nam,
          MONTH(NgayLap) AS Thang,
          COUNT(*) AS SoHoaDon,
          SUM(TongTien) AS DoanhThu,
          SUM(GiamGia) AS TongGiamGia
        FROM dbo.vw_HoaDon_ThanhToan
        WHERE TrangThai = N'Đã thanh toán'
          AND (@MaCN IS NULL OR MaCN = @MaCN)
          AND (@TuNgay IS NULL OR NgayLap >= @TuNgay)
          AND (@DenNgay IS NULL OR NgayLap < DATEADD(DAY, 1, @DenNgay))
        GROUP BY MaCN, TenCN, YEAR(NgayLap), MONTH(NgayLap)
        ORDER BY Nam DESC, Thang DESC, MaCN
      `);

        const items = result.recordset.map(trimRow);
        const summary = items.reduce(
            (acc, row) => ({
                tongHoaDon: acc.tongHoaDon + Number(row.SoHoaDon || 0),
                tongDoanhThu: acc.tongDoanhThu + Number(row.DoanhThu || 0),
                tongGiamGia: acc.tongGiamGia + Number(row.TongGiamGia || 0),
            }),
            { tongHoaDon: 0, tongDoanhThu: 0, tongGiamGia: 0 }
        );

        res.json({
            ok: true,
            data: {
                items,
                summary,
            },
        });
    } catch (err) {
        next(err);
    }
});

router.get('/reports/performance', async (req, res, next) => {
    try {
        const maPT = String(req.query.maPT || '').trim() || null;
        const maCN = String(req.query.maCN || '').trim() || null;
        const tuNgay = parseOptionalDate(req.query.tuNgay);
        const denNgay = parseOptionalDate(req.query.denNgay);

        if (!tuNgay.valid || !denNgay.valid) {
            return res.status(400).json({
                ok: false,
                error: {
                    type: 'VALIDATION_ERROR',
                    message: 'Tham số tuNgay / denNgay phải có định dạng YYYY-MM-DD.',
                },
            });
        }

        const pool = await getPool();
        const [summaryRes, byBranchRes] = await Promise.all([
            pool
                .request()
                .input('MaPT', sql.Char(10), maPT)
                .input('MaCN', sql.Char(5), maCN)
                .input('TuNgay', sql.Date, tuNgay.value)
                .input('DenNgay', sql.Date, denNgay.value)
                .query(`
          SELECT
            lh.MaPT,
            pt.HoTen AS TenPT,
            hl.ChuyenMon,
            hl.TyLeHoaHong,
            COUNT(*) AS SoBuoiHoanThanh,
            ROUND(AVG(CAST(lh.DiemDanhGia AS FLOAT)), 2) AS DiemTB,
            CAST(
              SUM(
                CASE
                  WHEN gp.SoBuoiPT > 0 THEN
                    dk.GiaBan * hl.TyLeHoaHong / 100.0 / gp.SoBuoiPT
                  ELSE 0
                END
              ) AS DECIMAL(15, 0)
            ) AS TongHoaHong
          FROM dbo.LICHHENPT lh
          JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
          JOIN dbo.HLV hl ON hl.MaNV = lh.MaPT
          JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
          LEFT JOIN dbo.GOIPT gp ON gp.MaGoi = dk.MaGoi
          OUTER APPLY dbo.fn_LayChiNhanhTheoThoiDiem(lh.MaPT, CAST(lh.NgayGioTap AS DATE)) ct
          WHERE lh.TrangThai = N'Đã hoàn thành'
            AND (@MaPT IS NULL OR lh.MaPT = @MaPT)
            AND (@MaCN IS NULL OR ct.MaCN = @MaCN)
            AND (@TuNgay IS NULL OR CAST(lh.NgayGioTap AS DATE) >= @TuNgay)
            AND (@DenNgay IS NULL OR CAST(lh.NgayGioTap AS DATE) <= @DenNgay)
          GROUP BY lh.MaPT, pt.HoTen, hl.ChuyenMon, hl.TyLeHoaHong
          ORDER BY TongHoaHong DESC, SoBuoiHoanThanh DESC, lh.MaPT
        `),
            pool
                .request()
                .input('MaPT', sql.Char(10), maPT)
                .input('MaCN', sql.Char(5), maCN)
                .input('TuNgay', sql.Date, tuNgay.value)
                .input('DenNgay', sql.Date, denNgay.value)
                .query(`
          SELECT
            lh.MaPT,
            pt.HoTen AS TenPT,
            ct.MaCN AS MaCN_CongTac,
            cn.TenCN AS TenCN_CongTac,
            COUNT(*) AS SoBuoiHoanThanh,
            ROUND(AVG(CAST(lh.DiemDanhGia AS FLOAT)), 2) AS DiemTB,
            CAST(
              SUM(
                CASE
                  WHEN gp.SoBuoiPT > 0 THEN
                    dk.GiaBan * hl.TyLeHoaHong / 100.0 / gp.SoBuoiPT
                  ELSE 0
                END
              ) AS DECIMAL(15, 0)
            ) AS TongHoaHong
          FROM dbo.LICHHENPT lh
          JOIN dbo.NHANVIEN pt ON pt.MaNV = lh.MaPT
          JOIN dbo.HLV hl ON hl.MaNV = lh.MaPT
          JOIN dbo.DANGKYGOI dk ON dk.MaDKG = lh.MaDKG
          LEFT JOIN dbo.GOIPT gp ON gp.MaGoi = dk.MaGoi
          OUTER APPLY dbo.fn_LayChiNhanhTheoThoiDiem(lh.MaPT, CAST(lh.NgayGioTap AS DATE)) ct
          LEFT JOIN dbo.CHINHANH cn ON cn.MaCN = ct.MaCN
          WHERE lh.TrangThai = N'Đã hoàn thành'
            AND (@MaPT IS NULL OR lh.MaPT = @MaPT)
            AND (@MaCN IS NULL OR ct.MaCN = @MaCN)
            AND (@TuNgay IS NULL OR CAST(lh.NgayGioTap AS DATE) >= @TuNgay)
            AND (@DenNgay IS NULL OR CAST(lh.NgayGioTap AS DATE) <= @DenNgay)
          GROUP BY lh.MaPT, pt.HoTen, ct.MaCN, cn.TenCN
          ORDER BY lh.MaPT, ct.MaCN
        `),
        ]);

        res.json({
            ok: true,
            data: {
                summary: summaryRes.recordset.map(trimRow),
                byBranch: byBranchRes.recordset.map(trimRow),
            },
        });
    } catch (err) {
        next(err);
    }
});
module.exports = router;