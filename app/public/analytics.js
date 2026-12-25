/* ==================== TAB 5 (THONG KE) & TAB 6 (SO SANH HIEU NANG) ==================== */
(function initAnalyticsAndPerf() {
  const numFmt = new Intl.NumberFormat('vi-VN');
  const formatVnd = (n) => `${numFmt.format(Number(n || 0))} ₫`;
  const formatDate = (v) => {
    if (!v) return '—';
    const d = new Date(v);
    return Number.isNaN(d.getTime()) ? String(v) : d.toLocaleDateString('vi-VN', { timeZone: 'UTC' });
  };
  const todayLocalIso = () => {
    const d = new Date();
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  };

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) node.className = className;
    if (text !== undefined && text !== null) node.textContent = String(text);
    return node;
  }

  async function getJson(url) {
    const res = await fetch(url);
    return res.json();
  }

  /* ---------- DOM: Tab 5 (Stats) ---------- */
  const statsBranch = document.getElementById('statsBranch');
  const statsTuNgay = document.getElementById('statsTuNgay');
  const statsDenNgay = document.getElementById('statsDenNgay');
  const statsNhom = document.getElementById('statsNhom');
  const statsCheckInDate = document.getElementById('statsCheckInDate');
  const statsGopHeThong = document.getElementById('statsGopHeThong');
  const statsLastUpdated = document.getElementById('statsLastUpdated');
  const btnRunAllStats = document.getElementById('btnRunAllStats');

  const msRevBadge = document.getElementById('msRevBadge');
  const statsRevSub = document.getElementById('statsRevSub');
  const statsRevTableBody = document.getElementById('statsRevTableBody');
  const msCiBadge = document.getElementById('msCiBadge');
  const statsCiSub = document.getElementById('statsCiSub');
  const statsCiTableBody = document.getElementById('statsCiTableBody');
  const msTierBadge = document.getElementById('msTierBadge');
  const statsTierSub = document.getElementById('statsTierSub');
  const statsTierTableBody = document.getElementById('statsTierTableBody');
  const msTopPkgBadge = document.getElementById('msTopPkgBadge');
  const statsTopPkgBody = document.getElementById('statsTopPkgBody');
  const msStockBadge = document.getElementById('msStockBadge');
  const lowStockSearch = document.getElementById('lowStockSearch');
  const lowStockBranch = document.getElementById('lowStockBranch');
  const lowStockCategory = document.getElementById('lowStockCategory');
  const lowStockLevel = document.getElementById('lowStockLevel');
  const statsLowStockBody = document.getElementById('statsLowStockBody');
  const lowStockPageInfo = document.getElementById('lowStockPageInfo');
  const btnLowStockPrev = document.getElementById('btnLowStockPrev');
  const btnLowStockNext = document.getElementById('btnLowStockNext');
  const msAlertBadge = document.getElementById('msAlertBadge');
  const btnAlertExpiring = document.getElementById('btnAlertExpiring');
  const btnAlertInactive = document.getElementById('btnAlertInactive');
  const alertExpCount = document.getElementById('alertExpCount');
  const alertInactCount = document.getElementById('alertInactCount');
  const statsAlertHead = document.getElementById('statsAlertHead');
  const statsAlertBody = document.getElementById('statsAlertBody');

  /* ---------- DOM: Tab 6 (Perf) ---------- */
  const btnRunPerfCompare = document.getElementById('btnRunPerfCompare');
  const perfDbName = document.getElementById('perfDbName');
  const perfMembersCount = document.getElementById('perfMembersCount');
  const perfInvoicesCount = document.getElementById('perfInvoicesCount');
  const perfCheckInsCount = document.getElementById('perfCheckInsCount');
  const perfAggSub = document.getElementById('perfAggSub');
  const perfReportType = document.getElementById('perfReportType');
  const perfBranch = document.getElementById('perfBranch');
  const perfTuNgay = document.getElementById('perfTuNgay');
  const perfDenNgay = document.getElementById('perfDenNgay');
  const perfSlowLabel = document.getElementById('perfSlowLabel');
  const perfSlowMs = document.getElementById('perfSlowMs');
  const perfSlowRows = document.getElementById('perfSlowRows');
  const perfSlowTotal = document.getElementById('perfSlowTotal');
  const perfFastLabel = document.getElementById('perfFastLabel');
  const perfFastMs = document.getElementById('perfFastMs');
  const perfFastRows = document.getElementById('perfFastRows');
  const perfFastTotal = document.getElementById('perfFastTotal');
  const perfVerdictBanner = document.getElementById('perfVerdictBanner');
  const perfMatchBadge = document.getElementById('perfMatchBadge');
  const perfSpeedupText = document.getElementById('perfSpeedupText');
  const perfNoteText = document.getElementById('perfNoteText');
  const perfSampleScope = document.getElementById('perfSampleScope');
  const perfSampleHead = document.getElementById('perfSampleHead');
  const perfSampleBody = document.getElementById('perfSampleBody');

  const charts = { revenue: null, checkin: null, tiers: null };
  let alertMode = 'expiring';
  let alertData = { expiringSoon: [], inactiveMembers: [] };
  let lowStockPage = 1;
  const lowStockPageSize = 10;
  let lowStockTotalPages = 1;
  let lowStockCategoriesLoaded = false;
  let branchesLoaded = false;
  let statsLoadedOnce = false;
  let perfLoadedOnce = false;

  if (statsCheckInDate && !statsCheckInDate.value) {
    statsCheckInDate.value = todayLocalIso();
  }

  async function ensureBranches() {
    if (branchesLoaded) return;
    try {
      const body = await getJson('/api/checkin/meta');
      if (!body.ok) return;
      branchesLoaded = true;
      const branches = body.data.branches || [];
      for (const sel of [statsBranch, perfBranch, lowStockBranch]) {
        if (!sel) continue;
        const firstLabel =
          sel === statsBranch ? 'Toàn hệ thống (12 chi nhánh)' : sel === lowStockBranch ? 'Tất cả chi nhánh' : 'Toàn hệ thống';
        const opts = [el('option', '', firstLabel)];
        opts[0].value = '';
        for (const b of branches) {
          const opt = el('option', '', `${b.MaCN} — ${b.TenCN}`);
          opt.value = b.MaCN;
          opts.push(opt);
        }
        sel.replaceChildren(...opts);
      }
    } catch {
      // ignore
    }
  }

  function formatPeriod(isoDate, nhom) {
    if (!isoDate) return '—';
    const d = new Date(isoDate);
    if (Number.isNaN(d.getTime())) return String(isoDate);
    const y = d.getUTCFullYear();
    const m = d.getUTCMonth() + 1;
    const day = d.getUTCDate();
    if (nhom === 'NAM') return `Năm ${y}`;
    if (nhom === 'QUY') return `Q${Math.floor((m - 1) / 3) + 1}/${y}`;
    if (nhom === 'THANG') return `${String(m).padStart(2, '0')}/${y}`;
    return `${String(day).padStart(2, '0')}/${String(m).padStart(2, '0')}/${y}`;
  }

  function renderChart(key, canvasId, config) {
    if (typeof window.Chart === 'undefined') return;
    const canvas = document.getElementById(canvasId);
    if (!canvas) return;
    if (charts[key]) {
      charts[key].destroy();
    }
    charts[key] = new window.Chart(canvas, config);
  }

  async function loadStatsRevenue() {
    const params = new URLSearchParams({
      tuNgay: statsTuNgay.value || '2026-01-01',
      denNgay: statsDenNgay.value || '2026-12-31',
      nhom: statsNhom.value || 'THANG',
      gopToanHeThong: statsGopHeThong.checked ? '1' : '0',
    });
    if (statsBranch.value) params.set('maCN', statsBranch.value);

    const body = await getJson(`/api/stats/revenue?${params.toString()}`);
    if (!body.ok) return;
    const d = body.data;
    msRevBadge.textContent = `${d.elapsedMs} ms`;
    statsRevSub.textContent = `Tổng doanh thu: ${formatVnd(d.totalRevenue)} · ${numFmt.format(d.totalInvoices)} hóa đơn`;

    const isBranchCompare = !statsBranch.value && !statsGopHeThong.checked && d.byBranch.length > 1;
    const labels = isBranchCompare
      ? d.byBranch.map((r) => r.TenCN || r.MaCN)
      : d.items.map((r) => formatPeriod(r.KyBatDau, d.nhom));
    const values = isBranchCompare
      ? d.byBranch.map((r) => Number(r.DoanhThu || 0))
      : d.items.map((r) => Number(r.DoanhThu || 0));

    renderChart('revenue', 'chartRevenue', {
      type: 'bar',
      data: {
        labels,
        datasets: [
          {
            label: 'Doanh thu (VNĐ)',
            data: values,
            backgroundColor: '#F97316',
            borderRadius: 5,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: { legend: { display: false } },
        scales: {
          x: { ticks: { color: '#CBD5E1', font: { size: 11 } }, grid: { display: false } },
          y: { ticks: { color: '#CBD5E1', font: { size: 11 } }, grid: { color: 'rgba(148,163,184,0.15)' } },
        },
      },
    });

    if (!d.items.length) {
      const tr = document.createElement('tr');
      const td = el('td', 'table-state', 'Chưa có doanh thu trong khoảng thời gian đã chọn.');
      td.colSpan = 4;
      tr.append(td);
      statsRevTableBody.replaceChildren(tr);
      return;
    }

    statsRevTableBody.replaceChildren(
      ...d.items.slice(0, 40).map((r) => {
        const tr = document.createElement('tr');
        tr.append(
          el('td', '', formatPeriod(r.KyBatDau, d.nhom)),
          el('td', '', r.TenCN || r.MaCN || 'Toàn hệ thống'),
          el('td', 'num', numFmt.format(Number(r.SoHoaDon || 0))),
          el('td', 'num', formatVnd(r.DoanhThu))
        );
        return tr;
      })
    );
  }

  async function loadStatsCheckIn() {
    const day = statsCheckInDate.value || todayLocalIso();
    const params = new URLSearchParams({ tuNgay: day, denNgay: day });
    if (statsBranch.value) params.set('maCN', statsBranch.value);

    const body = await getJson(`/api/stats/checkin-hourly?${params.toString()}`);
    if (!body.ok) return;
    const d = body.data;
    msCiBadge.textContent = `${d.elapsedMs} ms`;
    const srcText = d.sources?.length ? ` · Nguồn: ${d.sources.join(', ')}` : '';
    statsCiSub.textContent = `Tổng lượt: ${numFmt.format(d.totalVisits)} (${formatDate(day)})${srcText}`;

    renderChart('checkin', 'chartCheckInHourly', {
      type: 'bar',
      data: {
        labels: d.hourly.map((h) => `${h.Gio}h`),
        datasets: [
          {
            label: 'Lượt vào',
            data: d.hourly.map((h) => h.SoLuotVao),
            backgroundColor: '#22C55E',
            borderRadius: 4,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: { legend: { display: false } },
        scales: {
          x: { ticks: { color: '#CBD5E1', font: { size: 10 } }, grid: { display: false } },
          y: { beginAtZero: true, ticks: { color: '#CBD5E1', precision: 0 }, grid: { color: 'rgba(148,163,184,0.15)' } },
        },
      },
    });

    if (!d.items.length) {
      const tr = document.createElement('tr');
      const td = el('td', 'table-state', 'Chưa có lượt check-in trong ngày đã chọn.');
      td.colSpan = 3;
      tr.append(td);
      statsCiTableBody.replaceChildren(tr);
      return;
    }

    statsCiTableBody.replaceChildren(
      ...d.items.slice(0, 30).map((r) => {
        const tr = document.createElement('tr');
        tr.append(
          el('td', '', `${String(r.Gio).padStart(2, '0')}:00`),
          el('td', '', r.TenCN || r.MaCN),
          el('td', 'num', numFmt.format(Number(r.SoLuotVao || 0)))
        );
        return tr;
      })
    );
  }

  async function loadStatsTiers() {
    const body = await getJson('/api/stats/tiers');
    if (!body.ok) return;
    const d = body.data;
    msTierBadge.textContent = `${d.elapsedMs} ms`;
    statsTierSub.textContent = `Tổng ${numFmt.format(d.totalMembers)} hội viên`;

    const colorMap = { Silver: '#94A3B8', Gold: '#FACC15', Platinum: '#38BDF8' };
    renderChart('tiers', 'chartTiers', {
      type: 'doughnut',
      data: {
        labels: d.items.map((r) => r.HangTV),
        datasets: [
          {
            data: d.items.map((r) => Number(r.SoHoiVien || 0)),
            backgroundColor: d.items.map((r) => colorMap[r.HangTV] || '#F97316'),
            borderColor: '#1F2937',
            borderWidth: 2,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { position: 'right', labels: { color: '#F8FAFC', font: { size: 12 } } },
        },
      },
    });

    statsTierTableBody.replaceChildren(
      ...d.items.map((r) => {
        const tr = document.createElement('tr');
        tr.append(
          el('td', '', r.HangTV),
          el('td', 'num', numFmt.format(Number(r.SoHoiVien || 0))),
          el('td', 'num', `${r.TiLePhanTram}%`),
          el('td', 'num', formatVnd(r.TongChiTieuNam))
        );
        return tr;
      })
    );
  }

  async function loadStatsTopPackages() {
    const params = new URLSearchParams({ soThang: '6', top: '10' });
    if (statsBranch.value) params.set('maCN', statsBranch.value);

    const body = await getJson(`/api/stats/top-packages?${params.toString()}`);
    if (!body.ok) return;
    const d = body.data;
    msTopPkgBadge.textContent = `${d.elapsedMs} ms`;

    if (!d.items.length) {
      const tr = document.createElement('tr');
      const td = el('td', 'table-state', 'Chưa có giao dịch gói dịch vụ trong 6 tháng qua.');
      td.colSpan = 4;
      tr.append(td);
      statsTopPkgBody.replaceChildren(tr);
      return;
    }

    statsTopPkgBody.replaceChildren(
      ...d.items.map((r) => {
        const tr = document.createElement('tr');
        tr.append(
          el('td', '', r.TenGoi),
          el('td', '', r.LoaiGoi),
          el('td', 'num', numFmt.format(Number(r.SoLuotMua || 0))),
          el('td', 'num', formatVnd(r.DoanhThu))
        );
        return tr;
      })
    );
  }

  async function loadStatsLowStock() {
    const params = new URLSearchParams({
      page: String(lowStockPage),
      pageSize: String(lowStockPageSize),
    });
    const branchVal = lowStockBranch?.value || '';
    if (branchVal) params.set('maCN', branchVal);
    if (lowStockCategory?.value) params.set('loaiSP', lowStockCategory.value);
    if (lowStockSearch?.value.trim()) params.set('q', lowStockSearch.value.trim());
    if (lowStockLevel?.value) params.set('mucDo', lowStockLevel.value);

    const body = await getJson(`/api/stats/low-stock?${params.toString()}`);
    if (!body.ok) return;
    const d = body.data;
    msStockBadge.textContent = `${d.elapsedMs} ms`;
    lowStockPage = Number(d.page || 1);
    lowStockTotalPages = Number(d.totalPages || 1);
    const total = Number(d.total ?? d.items.length);

    if (!lowStockCategoriesLoaded && lowStockCategory && Array.isArray(d.filters?.loaiSPList)) {
      lowStockCategoriesLoaded = true;
      const opts = [el('option', '', 'Tất cả loại SP')];
      opts[0].value = '';
      for (const cat of d.filters.loaiSPList) {
        const opt = el('option', '', cat);
        opt.value = cat;
        opts.push(opt);
      }
      lowStockCategory.replaceChildren(...opts);
    }

    if (lowStockPageInfo) {
      lowStockPageInfo.textContent = `Trang ${lowStockPage} / ${lowStockTotalPages} · Tổng ${numFmt.format(total)} sản phẩm`;
    }
    if (btnLowStockPrev) btnLowStockPrev.disabled = lowStockPage <= 1;
    if (btnLowStockNext) btnLowStockNext.disabled = lowStockPage >= lowStockTotalPages;

    if (!d.items.length) {
      const tr = document.createElement('tr');
      const td = el('td', 'table-state', 'Không có sản phẩm tồn thấp phù hợp bộ lọc.');
      td.colSpan = 4;
      tr.append(td);
      statsLowStockBody.replaceChildren(tr);
      return;
    }

    statsLowStockBody.replaceChildren(
      ...d.items.map((r) => {
        const tr = document.createElement('tr');
        const prodCell = document.createElement('td');
        prodCell.append(
          el('div', 'member-name-cell', r.TenSP),
          el('div', 'member-sub-cell', `${r.MaSP} · ${r.LoaiSP}`)
        );
        tr.append(
          el('td', '', r.TenCN || r.MaCN),
          prodCell,
          el('td', 'num text-primary', String(r.SoLuongTon)),
          el('td', 'num', String(r.NguongTonToiThieu))
        );
        return tr;
      })
    );
  }

  function renderMemberAlertTable() {
    if (alertMode === 'expiring') {
      statsAlertHead.innerHTML =
        '<tr><th>Hội viên</th><th>Gói tập</th><th>Hết hạn</th><th class="num">Còn lại</th></tr>';
      const rows = alertData.expiringSoon || [];
      if (!rows.length) {
        statsAlertBody.innerHTML =
          '<tr><td colspan="4" class="table-state">Không có hội viên nào sắp hết hạn trong 7 ngày tới.</td></tr>';
        return;
      }
      statsAlertBody.replaceChildren(
        ...rows.map((r) => {
          const tr = document.createElement('tr');
          tr.append(
            el('td', '', `${r.HoTen} (${r.SoDT})`),
            el('td', '', r.TenGoi),
            el('td', '', formatDate(r.NgayHetHan)),
            el('td', 'num text-primary', `${r.SoNgayConLai} ngày`)
          );
          return tr;
        })
      );
    } else {
      statsAlertHead.innerHTML =
        '<tr><th>Hội viên</th><th>Hạng</th><th>Lần tập gần nhất</th><th class="num">Số ngày</th></tr>';
      const rows = alertData.inactiveMembers || [];
      if (!rows.length) {
        statsAlertBody.innerHTML =
          '<tr><td colspan="4" class="table-state">Không có hội viên đang có gói nào nghỉ quá 30 ngày.</td></tr>';
        return;
      }
      statsAlertBody.replaceChildren(
        ...rows.map((r) => {
          const tr = document.createElement('tr');
          tr.append(
            el('td', '', `${r.HoTen} (${r.SoDT})`),
            el('td', '', r.HangTV),
            el('td', '', r.LanTapGanNhat ? formatDate(r.LanTapGanNhat) : 'Chưa từng check-in'),
            el('td', 'num', r.SoNgayChuaTap !== null && r.SoNgayChuaTap !== undefined ? `${r.SoNgayChuaTap} ngày` : '—')
          );
          return tr;
        })
      );
    }
  }

  async function loadStatsMemberAlerts() {
    const body = await getJson('/api/stats/member-alerts?soNgayHetHan=7&soNgayLauTap=30');
    if (!body.ok) return;
    const d = body.data;
    msAlertBadge.textContent = `${d.elapsedMs} ms`;
    alertData = {
      expiringSoon: d.expiringSoon || [],
      inactiveMembers: d.inactiveMembers || [],
    };
    alertExpCount.textContent = String(alertData.expiringSoon.length);
    alertInactCount.textContent = String(alertData.inactiveMembers.length);
    renderMemberAlertTable();
  }

  async function loadAllStats() {
    await ensureBranches();
    lowStockPage = 1;
    if (lowStockBranch && statsBranch) {
      lowStockBranch.value = statsBranch.value;
    }
    statsLastUpdated.textContent = 'Đang chạy thống kê...';
    await Promise.all([
      loadStatsRevenue(),
      loadStatsCheckIn(),
      loadStatsTiers(),
      loadStatsTopPackages(),
      loadStatsLowStock(),
      loadStatsMemberAlerts(),
    ]);
    statsLastUpdated.textContent = `Cập nhật lúc ${new Date().toLocaleTimeString('vi-VN')}`;
  }

  if (btnRunAllStats) btnRunAllStats.addEventListener('click', loadAllStats);

  let lowStockSearchTimer = null;
  if (lowStockSearch) {
    lowStockSearch.addEventListener('input', () => {
      clearTimeout(lowStockSearchTimer);
      lowStockSearchTimer = setTimeout(() => {
        lowStockPage = 1;
        loadStatsLowStock();
      }, 240);
    });
  }
  for (const sel of [lowStockBranch, lowStockCategory, lowStockLevel]) {
    if (sel) {
      sel.addEventListener('change', () => {
        lowStockPage = 1;
        loadStatsLowStock();
      });
    }
  }
  if (btnLowStockPrev) {
    btnLowStockPrev.addEventListener('click', () => {
      if (lowStockPage > 1) {
        lowStockPage -= 1;
        loadStatsLowStock();
      }
    });
  }
  if (btnLowStockNext) {
    btnLowStockNext.addEventListener('click', () => {
      if (lowStockPage < lowStockTotalPages) {
        lowStockPage += 1;
        loadStatsLowStock();
      }
    });
  }
  if (btnAlertExpiring) {
    btnAlertExpiring.addEventListener('click', () => {
      alertMode = 'expiring';
      btnAlertExpiring.classList.add('is-active');
      btnAlertInactive.classList.remove('is-active');
      renderMemberAlertTable();
    });
  }
  if (btnAlertInactive) {
    btnAlertInactive.addEventListener('click', () => {
      alertMode = 'inactive';
      btnAlertInactive.classList.add('is-active');
      btnAlertExpiring.classList.remove('is-active');
      renderMemberAlertTable();
    });
  }

  /* ---------- TAB 6: PERF COMPARISON ---------- */
  async function loadPerfMeta() {
    await ensureBranches();
    const body = await getJson('/api/perf/meta');
    if (!body.ok) return;
    const c = body.data.counts || {};
    const r = body.data.ranges || {};

    perfDbName.textContent = c.DatabaseName || 'FitLifeHub';
    perfMembersCount.textContent = numFmt.format(Number(c.SoHoiVien || 0));
    perfInvoicesCount.textContent = numFmt.format(Number(c.SoHoaDon || 0));
    perfCheckInsCount.textContent = numFmt.format(Number(c.SoCheckIn || 0));
    perfAggSub.textContent = `Bảng tổng hợp: ${numFmt.format(Number(c.SoDongTongHopCheckIn || 0))} dòng`;

    if (r.NgayTongHopMax && perfReportType.value === 'checkin') {
      const maxIso = new Date(r.NgayTongHopMax).toISOString().slice(0, 10);
      const minIso = new Date(r.NgayTongHopMin).toISOString().slice(0, 10);
      perfTuNgay.value = minIso;
      perfDenNgay.value = maxIso;
    }
  }

  async function runPerfCompare() {
    if (btnRunPerfCompare) btnRunPerfCompare.disabled = true;
    perfSlowMs.textContent = '...';
    perfFastMs.textContent = '...';

    try {
      const params = new URLSearchParams({
        bao_cao: perfReportType.value || 'doanhthu',
        tuNgay: perfTuNgay.value || '2026-01-01',
        denNgay: perfDenNgay.value || '2026-12-31',
      });
      if (perfBranch.value) params.set('maCN', perfBranch.value);

      const body = await getJson(`/api/perf/compare?${params.toString()}`);
      if (!body.ok) {
        perfSlowMs.textContent = 'Lỗi';
        perfFastMs.textContent = 'Lỗi';
        return;
      }

      const d = body.data;
      const isMoney = d.baoCao === 'doanhthu';
      const fmtTotal = (v) => (isMoney ? formatVnd(v) : `${numFmt.format(Number(v || 0))} lượt`);

      perfSlowLabel.textContent = d.unoptimized.label;
      perfSlowMs.textContent = `${d.unoptimized.elapsedMs} ms`;
      perfSlowRows.textContent = numFmt.format(d.unoptimized.rowCount);
      perfSlowTotal.textContent = fmtTotal(d.unoptimized.totalValue);

      perfFastLabel.textContent = d.optimized.label;
      perfFastMs.textContent = `${d.optimized.elapsedMs} ms`;
      perfFastRows.textContent = numFmt.format(d.optimized.rowCount);
      perfFastTotal.textContent = fmtTotal(d.optimized.totalValue);

      perfVerdictBanner.classList.remove('hidden');
      perfMatchBadge.className = d.resultsMatch
        ? 'status-badge status-active'
        : 'status-badge status-paused';
      perfMatchBadge.textContent = d.resultsMatch
        ? 'Kết quả 2 phương án trùng khớp 100%'
        : 'Số dòng khác nhau (xem ghi chú)';

      if (d.speedup === null || d.speedup === undefined) {
        perfSpeedupText.textContent = `${d.unoptimized.elapsedMs} ms → ${d.optimized.elapsedMs} ms`;
      } else if (d.speedup > 1) {
        perfSpeedupText.textContent = `Phương án tối ưu nhanh hơn ${d.speedup}× (${d.unoptimized.elapsedMs} ms → ${d.optimized.elapsedMs} ms)`;
      } else if (d.speedup === 1) {
        perfSpeedupText.textContent = `Thời gian tương đương 1× (${d.unoptimized.elapsedMs} ms → ${d.optimized.elapsedMs} ms)`;
      } else {
        perfSpeedupText.textContent = `Chưa nhanh hơn ở tập dữ liệu hiện tại (tỷ lệ ${d.speedup}× · ${d.unoptimized.elapsedMs} ms → ${d.optimized.elapsedMs} ms)`;
      }
      perfNoteText.textContent = d.note || `Phạm vi đo: ${d.filterText}`;
      perfSampleScope.textContent = d.filterText;

      if (isMoney) {
        perfSampleHead.innerHTML =
          '<tr><th>Chi nhánh</th><th>Tháng / Năm</th><th class="num">Số hóa đơn</th><th class="num">Doanh thu</th></tr>';
        if (!d.sampleRows.length) {
          perfSampleBody.innerHTML =
            '<tr><td colspan="4" class="table-state">Chưa có dữ liệu hóa đơn trong khoảng thời gian này.</td></tr>';
        } else {
          perfSampleBody.replaceChildren(
            ...d.sampleRows.map((row) => {
              const tr = document.createElement('tr');
              tr.append(
                el('td', '', row.TenCN || row.MaCN),
                el('td', '', `${String(row.Thang).padStart(2, '0')}/${row.Nam}`),
                el('td', 'num', numFmt.format(Number(row.SoHoaDon || 0))),
                el('td', 'num', formatVnd(row.DoanhThu))
              );
              return tr;
            })
          );
        }
      } else {
        perfSampleHead.innerHTML =
          '<tr><th>Ngày</th><th>Chi nhánh</th><th class="num">Giờ</th><th class="num">Số lượt vào</th></tr>';
        if (!d.sampleRows.length) {
          perfSampleBody.innerHTML =
            '<tr><td colspan="4" class="table-state">Chưa có dữ liệu check-in trong khoảng ngày này.</td></tr>';
        } else {
          perfSampleBody.replaceChildren(
            ...d.sampleRows.map((row) => {
              const tr = document.createElement('tr');
              tr.append(
                el('td', '', formatDate(row.Ngay)),
                el('td', '', row.MaCN),
                el('td', 'num', `${String(row.Gio).padStart(2, '0')}:00`),
                el('td', 'num', numFmt.format(Number(row.SoLuotVao || 0)))
              );
              return tr;
            })
          );
        }
      }
    } finally {
      if (btnRunPerfCompare) btnRunPerfCompare.disabled = false;
    }
  }

  if (btnRunPerfCompare) btnRunPerfCompare.addEventListener('click', runPerfCompare);
  if (perfReportType) {
    perfReportType.addEventListener('change', async () => {
      await loadPerfMeta();
      runPerfCompare();
    });
  }

  window.addEventListener('fitlife:tabchange', (e) => {
    const tab = e.detail?.tab;
    if (tab === 'stats' && !statsLoadedOnce) {
      statsLoadedOnce = true;
      loadAllStats();
    } else if (tab === 'perf' && !perfLoadedOnce) {
      perfLoadedOnce = true;
      loadPerfMeta().then(runPerfCompare);
    }
  });

  // Neu nguoi dung mo thang bang hash #stats hoac #perf
  const hash = window.location.hash.replace('#', '');
  if (hash === 'stats') {
    statsLoadedOnce = true;
    loadAllStats();
  } else if (hash === 'perf') {
    perfLoadedOnce = true;
    loadPerfMeta().then(runPerfCompare);
  }
})();
