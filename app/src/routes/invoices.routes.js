const express = require('express');
const { sql, getPool, execProc, createChiTietHoaDonTVP, trimRow } = require('../db');

const router = express.Router();

// GET /api/invoices/catalog?maCN=CN001
// Nap danh muc goi dich vu, san pham (+ ton kho tai chi nhanh), chi nhanh, nhan vien, hoi vien
router.get('/catalog', async (req, res, next) => {
  try {
    const requestedCN = String(req.query.maCN || '').trim();
    const pool = await getPool();

    const branchesRes = await pool.request().query(`
      SELECT MaCN, TenCN, TrangThai, GioMo, GioDong
      FROM dbo.CHINHANH
      ORDER BY CASE WHEN TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, MaCN
    `);
    const branches = branchesRes.recordset.map(trimRow);
    const activeMaCN = requestedCN || branches[0]?.MaCN || 'CN001';

    const [membersRes, staffRes, packagesRes, productsRes] = await Promise.all([
      pool.request().query(`
        SELECT TOP (100) MaHV, HoTen, SoDT, TrangThai, HangTV, DiemLoyalty
        FROM dbo.HOIVIEN
        ORDER BY CASE WHEN TrangThai = N'Đang hoạt động' THEN 0 ELSE 1 END, MaHV
      `),
      pool
        .request()
        .input('MaCN', sql.Char(5), activeMaCN)
        .query(`
          SELECT
            nv.MaNV,
            nv.HoTen,
            nv.ChucVu,
            ct.MaCN AS MaCNHienTai,
            CASE WHEN ct.MaCN = @MaCN THEN 1 ELSE 0 END AS ThuocChiNhanhDangChon
          FROM dbo.NHANVIEN nv
          OUTER APPLY dbo.fn_LayChiNhanhTheoThoiDiem(nv.MaNV, CAST(SYSDATETIME() AS DATE)) ct
          ORDER BY
            CASE WHEN ct.MaCN = @MaCN THEN 0 ELSE 1 END,
            nv.MaNV
        `),
      pool.request().query(`
        SELECT
          g.MaGoi,
          g.TenGoi,
          g.LoaiGoi,
          g.ThoiHan,
          g.GiaTien,
          g.TrangThaiKD,
          p.SoBuoiPT
        FROM dbo.GOIDICHVU g
        LEFT JOIN dbo.GOIPT p ON p.MaGoi = g.MaGoi
        ORDER BY
          CASE WHEN g.TrangThaiKD = N'Đang kinh doanh' THEN 0 ELSE 1 END,
          g.LoaiGoi,
          g.GiaTien
      `),
      pool
        .request()
        .input('MaCN', sql.Char(5), activeMaCN)
        .query(`
          SELECT
            sp.MaSP,
            sp.TenSP,
            sp.LoaiSP,
            sp.GiaBan,
            sp.TrangThaiKD,
            ISNULL(tk.SoLuongTon, 0) AS SoLuongTon,
            ISNULL(tk.NguongTonToiThieu, 0) AS NguongTonToiThieu
          FROM dbo.SANPHAM sp
          LEFT JOIN dbo.TONKHO tk
                 ON tk.MaSP = sp.MaSP
                AND tk.MaCN = @MaCN
          ORDER BY
            CASE WHEN sp.TrangThaiKD = N'Đang kinh doanh' THEN 0 ELSE 1 END,
            sp.LoaiSP,
            sp.TenSP
        `),
    ]);

    res.json({
      ok: true,
      data: {
        activeMaCN,
        branches,
        members: membersRes.recordset.map(trimRow),
        staff: staffRes.recordset.map(trimRow),
        packages: packagesRes.recordset.map(trimRow),
        products: productsRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/invoices?trangThai=...&q=...
// Danh sach hoa don tu dbo.vw_HoaDon_ThanhToan
router.get('/', async (req, res, next) => {
  try {
    const trangThai = String(req.query.trangThai || '').trim();
    const q = String(req.query.q || '').trim();

    const pool = await getPool();
    const result = await pool
      .request()
      .input('TrangThai', sql.NVarChar(20), trangThai || null)
      .input('Q', sql.NVarChar(100), q ? `%${q}%` : null)
      .query(`
        SELECT TOP (50)
          v.MaHD,
          v.MaHV,
          v.HoTenHoiVien,
          v.MaNV,
          v.HoTenNhanVien,
          v.MaCN,
          v.TenCN,
          v.NgayLap,
          v.TongTien,
          v.GiamGia,
          v.HinhThucTT,
          v.TrangThai,
          v.DaTruKho,
          ISNULL(ct.SoDong, 0) AS SoDong
        FROM dbo.vw_HoaDon_ThanhToan v
        OUTER APPLY (
          SELECT COUNT(*) AS SoDong
          FROM dbo.CHITIETBANHANG c
          WHERE c.MaHD = v.MaHD
        ) ct
        WHERE (@TrangThai IS NULL OR v.TrangThai = @TrangThai)
          AND (@Q IS NULL
               OR v.MaHD LIKE @Q
               OR v.MaHV LIKE @Q
               OR v.HoTenHoiVien LIKE @Q)
        ORDER BY v.NgayLap DESC, v.MaHD DESC
      `);

    res.json({
      ok: true,
      data: result.recordset.map(trimRow),
    });
  } catch (err) {
    next(err);
  }
});

// GET /api/invoices/:maHD - Chi tiet 1 hoa don + dong CHITIETBANHANG + goi da kich hoat (neu co)
router.get('/:maHD', async (req, res, next) => {
  try {
    const maHD = String(req.params.maHD || '').trim();
    const pool = await getPool();

    const [headerRes, itemsRes, activatedRes] = await Promise.all([
      pool
        .request()
        .input('MaHD', sql.Char(10), maHD)
        .query(`
          SELECT
            MaHD, MaHV, HoTenHoiVien, MaNV, HoTenNhanVien,
            MaCN, TenCN, NgayLap, TongTien, GiamGia,
            HinhThucTT, TrangThai, DaTruKho
          FROM dbo.vw_HoaDon_ThanhToan
          WHERE MaHD = @MaHD
        `),
      pool
        .request()
        .input('MaHD', sql.Char(10), maHD)
        .query(`
          SELECT
            c.MaCTBH,
            c.MaSP,
            c.MaGoi,
            CASE WHEN c.MaGoi IS NOT NULL THEN N'Gói dịch vụ' ELSE N'Sản phẩm' END AS LoaiMuc,
            COALESCE(g.TenGoi, sp.TenSP) AS TenMuc,
            g.LoaiGoi,
            g.ThoiHan,
            c.SoLuong,
            c.DonGia,
            CAST(c.SoLuong AS DECIMAL(19,0)) * c.DonGia AS ThanhTien
          FROM dbo.CHITIETBANHANG c
          LEFT JOIN dbo.GOIDICHVU g ON g.MaGoi = c.MaGoi
          LEFT JOIN dbo.SANPHAM sp ON sp.MaSP = c.MaSP
          WHERE c.MaHD = @MaHD
          ORDER BY c.MaCTBH
        `),
      pool
        .request()
        .input('MaHD', sql.Char(10), maHD)
        .query(`
          SELECT
            k.MaDKG,
            k.MaGoi,
            g.TenGoi,
            g.LoaiGoi,
            g.ThoiHan,
            k.NgayBD,
            k.NgayHetHan,
            k.SoBuoiConLai,
            k.GiaBan,
            k.TrangThai
          FROM dbo.DANGKYGOI k
          JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
          WHERE k.MaHD = @MaHD
          ORDER BY k.MaDKG
        `),
    ]);

    if (!headerRes.recordset.length) {
      return res.status(404).json({
        ok: false,
        error: { type: 'NOT_FOUND', message: `Không tìm thấy hóa đơn ${maHD}.` },
      });
    }

    const invoice = trimRow(headerRes.recordset[0]);
    const memberRes = await pool
      .request()
      .input('MaHV', sql.Char(10), invoice.MaHV)
      .query(`
        SELECT MaHV, HoTen, HangTV, DiemLoyalty, ChiTieuNam, TrangThai
        FROM dbo.HOIVIEN
        WHERE MaHV = @MaHV
      `);

    res.json({
      ok: true,
      data: {
        invoice,
        items: itemsRes.recordset.map(trimRow),
        activatedPackages: activatedRes.recordset.map(trimRow),
        member: trimRow(memberRes.recordset[0] || null),
      },
    });
  } catch (err) {
    next(err);
  }
});

// POST /api/invoices - Goi dbo.sp_LapHoaDon voi TVP dbo.TTp_ChiTietHoaDon
router.post('/', async (req, res, next) => {
  try {
    const maHV = String(req.body?.maHV || '').trim();
    const maNV = String(req.body?.maNV || '').trim();
    const maCN = String(req.body?.maCN || '').trim();
    const rawGiamGia = req.body?.giamGia;
    const giamGia =
      rawGiamGia === undefined || rawGiamGia === null || rawGiamGia === ''
        ? 0
        : Number(rawGiamGia);
    const items = Array.isArray(req.body?.items) ? req.body.items : [];

    if (!Number.isFinite(giamGia)) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Giảm giá phải là số hợp lệ.' },
      });
    }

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

// POST /api/invoices/:maHD/pay - Goi dbo.sp_ThanhToanHoaDon
// Tra ve ket qua SP + danh sach goi vua kich hoat (DANGKYGOI) + diem Loyalty moi + ton kho sau tru
router.post('/:maHD/pay', async (req, res, next) => {
  try {
    const maHD = String(req.params.maHD || '').trim();
    const hinhThucTT = String(req.body?.hinhThucTT || '').trim();
    const rawSoTienNhan = req.body?.soTienNhan;
    const soTienNhan =
      rawSoTienNhan !== undefined && rawSoTienNhan !== null && String(rawSoTienNhan).trim() !== ''
        ? Number(rawSoTienNhan)
        : null;

    if (soTienNhan !== null && !Number.isFinite(soTienNhan)) {
      return res.status(400).json({
        ok: false,
        error: { type: 'VALIDATION_ERROR', message: 'Số tiền nhận phải là số hợp lệ.' },
      });
    }

    const pool = await getPool();
    const beforeMemberRes = await pool
      .request()
      .input('MaHD', sql.Char(10), maHD)
      .query(`
        SELECT h.HangTV, h.DiemLoyalty, h.ChiTieuNam
        FROM dbo.HOADON hd
        JOIN dbo.HOIVIEN h ON h.MaHV = hd.MaHV
        WHERE hd.MaHD = @MaHD
      `);
    const previousHangTV = beforeMemberRes.recordset[0]?.HangTV?.trim() || null;

    const result = await execProc('dbo.sp_ThanhToanHoaDon', [
      { name: 'MaHD', type: sql.Char(10), value: maHD },
      { name: 'HinhThucTT', type: sql.NVarChar(20), value: hinhThucTT },
      { name: 'SoTienNhan', type: sql.Decimal(15, 0), value: soTienNhan },
    ]);

    const payment = trimRow(result.recordset?.[0] || null);

    const [activatedRes, memberRes, stockRes] = await Promise.all([
      pool
        .request()
        .input('MaHD', sql.Char(10), maHD)
        .query(`
          SELECT
            k.MaDKG,
            k.MaGoi,
            g.TenGoi,
            g.LoaiGoi,
            g.ThoiHan,
            k.NgayBD,
            k.NgayHetHan,
            k.SoBuoiConLai,
            k.GiaBan,
            k.TrangThai
          FROM dbo.DANGKYGOI k
          JOIN dbo.GOIDICHVU g ON g.MaGoi = k.MaGoi
          WHERE k.MaHD = @MaHD
          ORDER BY k.MaDKG
        `),
      pool
        .request()
        .input('MaHD', sql.Char(10), maHD)
        .query(`
          SELECT h.MaHV, h.HoTen, h.HangTV, h.DiemLoyalty, h.ChiTieuNam, h.TrangThai
          FROM dbo.HOADON hd
          JOIN dbo.HOIVIEN h ON h.MaHV = hd.MaHV
          WHERE hd.MaHD = @MaHD
        `),
      pool
        .request()
        .input('MaHD', sql.Char(10), maHD)
        .query(`
          SELECT
            sp.MaSP,
            sp.TenSP,
            SUM(c.SoLuong) AS SoLuongDaTru,
            ISNULL(tk.SoLuongTon, 0) AS SoLuongTonHienTai
          FROM dbo.HOADON hd
          JOIN dbo.CHITIETBANHANG c ON c.MaHD = hd.MaHD AND c.MaSP IS NOT NULL
          JOIN dbo.SANPHAM sp ON sp.MaSP = c.MaSP
          LEFT JOIN dbo.TONKHO tk ON tk.MaCN = hd.MaCN AND tk.MaSP = c.MaSP
          WHERE hd.MaHD = @MaHD
          GROUP BY sp.MaSP, sp.TenSP, tk.SoLuongTon
          ORDER BY sp.MaSP
        `),
    ]);

    const updatedMember = trimRow(memberRes.recordset[0] || null);
    res.json({
      ok: true,
      data: {
        payment,
        previousHangTV,
        tierChanged: Boolean(previousHangTV && updatedMember?.HangTV && previousHangTV !== updatedMember.HangTV),
        activatedPackages: activatedRes.recordset.map(trimRow),
        member: updatedMember,
        stockAfter: stockRes.recordset.map(trimRow),
      },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
