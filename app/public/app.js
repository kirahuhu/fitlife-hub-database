/* ==================== STATE ==================== */
const state = {
  activeTab: 'members',
  searchQuery: '',
  statusFilter: '',
  tierFilter: '',
  members: [],
  selectedMaHV: null,
  filtersInitialized: false,
};

/* ==================== DOM REFERENCES ==================== */
const navButtons = Array.from(document.querySelectorAll('.nav-item[data-tab]'));
const tabPanels = {
  members: document.getElementById('panel-members'),
  invoices: document.getElementById('panel-invoices'),
  checkin: document.getElementById('panel-checkin'),
  pt: document.getElementById('panel-pt'),
};

// Sidebar DB health
const dbStatusDot = document.getElementById('dbStatusDot');
const dbStatusLabel = document.getElementById('dbStatusLabel');
const dbMetaText = document.getElementById('dbMetaText');
const btnRefreshHealth = document.getElementById('btnRefreshHealth');

// Tab 1: Members
const kpiTotalMembers = document.getElementById('kpiTotalMembers');
const kpiActiveMembers = document.getElementById('kpiActiveMembers');
const kpiActivePackages = document.getElementById('kpiActivePackages');
const kpiTotalLoyalty = document.getElementById('kpiTotalLoyalty');
const memberSearchInput = document.getElementById('memberSearchInput');
const btnClearSearch = document.getElementById('btnClearSearch');
const tierFilterSelect = document.getElementById('tierFilter');
const statusChipsWrap = document.getElementById('statusChips');
const memberCountBadge = document.getElementById('memberCountBadge');
const membersTableBody = document.getElementById('membersTableBody');
const btnReloadMembers = document.getElementById('btnReloadMembers');

// Member detail panel
const memberDetailEmpty = document.getElementById('memberDetailEmpty');
const memberDetailContent = document.getElementById('memberDetailContent');
const detailAvatar = document.getElementById('detailAvatar');
const detailHoTen = document.getElementById('detailHoTen');
const detailTrangThai = document.getElementById('detailTrangThai');
const detailMaHV = document.getElementById('detailMaHV');
const detailHangTV = document.getElementById('detailHangTV');
const detailLoyalty = document.getElementById('detailLoyalty');
const detailChiTieu = document.getElementById('detailChiTieu');
const detailProfileGrid = document.getElementById('detailProfileGrid');
const detailPkgCount = document.getElementById('detailPkgCount');
const detailPackagesList = document.getElementById('detailPackagesList');
const detailInvCount = document.getElementById('detailInvCount');
const detailInvoicesList = document.getElementById('detailInvoicesList');
const detailCiCount = document.getElementById('detailCiCount');
const detailCheckinsList = document.getElementById('detailCheckinsList');
const btnQuickCheckIn = document.getElementById('btnQuickCheckIn');
const btnQuickInvoice = document.getElementById('btnQuickInvoice');
const invoiceSelectedHint = document.getElementById('invoiceSelectedHint');

// Tab 3: Check-in / Check-out
const checkinForm = document.getElementById('checkinForm');
const maHVInput = document.getElementById('maHV');
const maCNSelect = document.getElementById('maCN');
const cuaInput = document.getElementById('cuaKiemSoat');
const memberList = document.getElementById('memberList');
const btnCheckRight = document.getElementById('btnCheckRight');
const btnCheckOut = document.getElementById('btnCheckOut');
const resultBox = document.getElementById('resultBox');
const resultTitle = document.getElementById('resultTitle');
const resultCode = document.getElementById('resultCode');
const resultMessage = document.getElementById('resultMessage');
const resultJson = document.getElementById('resultJson');

/* ==================== HELPERS ==================== */
const numFmt = new Intl.NumberFormat('vi-VN');

function formatVnd(amount) {
  return `${numFmt.format(Number(amount || 0))} ₫`;
}

function formatDate(val) {
  if (!val) return '—';
  const d = new Date(val);
  if (Number.isNaN(d.getTime())) return String(val);
  return d.toLocaleDateString('vi-VN');
}

function formatDateTime(val) {
  if (!val) return '—';
  const d = new Date(val);
  if (Number.isNaN(d.getTime())) return String(val);
  return d.toLocaleString('vi-VN', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function getInitials(name) {
  const parts = String(name || '').trim().split(/\s+/).filter(Boolean);
  if (parts.length === 0) return 'HV';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
}

function statusBadgeClass(status) {
  const s = String(status || '').toLowerCase();
  if (s.includes('đang hoạt động') || s.includes('đã thanh toán')) return 'status-badge status-active';
  if (s.includes('tạm') || s.includes('chờ')) return 'status-badge status-paused';
  return 'status-badge status-inactive';
}

function tierBadgeClass(tier) {
  const t = String(tier || '').toLowerCase();
  if (t.includes('gold') || t.includes('vàng')) return 'tier-badge tier-gold';
  if (t.includes('plat') || t.includes('vip') || t.includes('kim')) return 'tier-badge tier-platinum';
  if (t.includes('silver') || t.includes('bạc')) return 'tier-badge tier-silver';
  return 'tier-badge';
}

async function fetchJson(url, options) {
  const res = await fetch(url, options);
  const body = await res.json();
  return { status: res.status, body };
}

function createEl(tag, className, text) {
  const el = document.createElement(tag);
  if (className) el.className = className;
  if (text !== undefined && text !== null) el.textContent = String(text);
  return el;
}

/* ==================== TAB NAVIGATION ==================== */
function switchTab(tabName) {
  if (!tabPanels[tabName]) return;
  state.activeTab = tabName;

  for (const btn of navButtons) {
    const active = btn.dataset.tab === tabName;
    btn.classList.toggle('is-active', active);
    btn.setAttribute('aria-selected', String(active));
  }

  for (const [name, panel] of Object.entries(tabPanels)) {
    const active = name === tabName;
    panel.classList.toggle('is-active', active);
    panel.hidden = !active;
  }

  if (window.location.hash !== `#${tabName}`) {
    window.history.replaceState(null, '', `#${tabName}`);
  }
}

navButtons.forEach((btn) => {
  btn.addEventListener('click', () => switchTab(btn.dataset.tab));
});

/* ==================== DB HEALTH ==================== */
async function loadHealth() {
  dbStatusDot.className = 'status-dot is-pending';
  dbStatusLabel.textContent = 'Đang kiểm tra DB...';
  try {
    const { status, body } = await fetchJson('/api/health');
    if (body.ok) {
      dbStatusDot.className = 'status-dot is-ok';
      dbStatusLabel.textContent = `Đã kết nối: ${body.data.DatabaseName}`;
      dbMetaText.textContent = `${body.data.ServerName} · ${body.data.LoginName} · ${body.data.SoChiNhanh} CN`;
    } else {
      dbStatusDot.className = 'status-dot is-err';
      dbStatusLabel.textContent = `Lỗi DB (HTTP ${status})`;
      dbMetaText.textContent = body.error?.message || 'Không kết nối được SQL Server.';
    }
  } catch (err) {
    dbStatusDot.className = 'status-dot is-err';
    dbStatusLabel.textContent = 'Mất kết nối server';
    dbMetaText.textContent = err.message;
  }
}

/* ==================== TAB 1: MEMBERS ==================== */
function populateFilterControls(filters) {
  if (state.filtersInitialized) return;
  state.filtersInitialized = true;

  // Status chips
  const chips = [createStatusChip('', 'Tất cả trạng thái', true)];
  for (const st of filters.trangThaiList || []) {
    chips.push(createStatusChip(st, st, false));
  }
  statusChipsWrap.replaceChildren(...chips);

  // Tier select
  const opts = [createEl('option', '', 'Tất cả hạng TV')];
  opts[0].value = '';
  for (const tier of filters.hangTVList || []) {
    const opt = createEl('option', '', `Hạng ${tier}`);
    opt.value = tier;
    opts.push(opt);
  }
  tierFilterSelect.replaceChildren(...opts);
}

function createStatusChip(value, label, isActive) {
  const btn = createEl('button', `chip${isActive ? ' is-active' : ''}`, label);
  btn.type = 'button';
  btn.dataset.status = value;
  btn.addEventListener('click', () => {
    state.statusFilter = value;
    for (const c of statusChipsWrap.querySelectorAll('.chip')) {
      c.classList.toggle('is-active', c.dataset.status === value);
    }
    loadMembers();
  });
  return btn;
}

function renderSummary(summary) {
  kpiTotalMembers.textContent = numFmt.format(Number(summary.TongHoiVien || 0));
  kpiActiveMembers.textContent = numFmt.format(Number(summary.DangHoatDong || 0));
  kpiActivePackages.textContent = numFmt.format(Number(summary.GoiDangHoatDong || 0));
  kpiTotalLoyalty.textContent = numFmt.format(Number(summary.TongDiemLoyalty || 0));
}

function renderMembersTable(members) {
  memberCountBadge.textContent = `Hiển thị ${members.length} hội viên`;

  if (!members.length) {
    const tr = document.createElement('tr');
    const td = createEl('td', 'table-state');
    td.colSpan = 7;

    const box = createEl('div', 'empty-state-box');
    box.append(
      createEl('strong', '', 'Không tìm thấy hội viên phù hợp'),
      createEl('p', '', 'Thử tìm theo mã như HV0002, số điện thoại khác hoặc xóa bộ lọc đang chọn.')
    );

    const resetBtn = createEl('button', 'btn btn-secondary btn-sm', 'Xóa bộ lọc');
    resetBtn.type = 'button';
    resetBtn.addEventListener('click', resetMemberFilters);
    box.append(resetBtn);

    td.append(box);
    tr.append(td);
    membersTableBody.replaceChildren(tr);
    return;
  }

  const rows = members.map((m) => {
    const tr = document.createElement('tr');
    tr.className = `member-row${state.selectedMaHV === m.MaHV ? ' is-selected' : ''}`;
    tr.tabIndex = 0;
    tr.dataset.mahv = m.MaHV;

    const tdCode = document.createElement('td');
    tdCode.append(createEl('code', 'code-chip', m.MaHV));

    const tdName = document.createElement('td');
    tdName.append(
      createEl('div', 'member-name-cell', m.HoTen),
      createEl('div', 'member-sub-cell', `Thẻ: ${m.MaThe || '—'}`)
    );

    const tdPhone = createEl('td', '', m.SoDT || '—');

    const tdTier = document.createElement('td');
    tdTier.append(createEl('span', tierBadgeClass(m.HangTV), m.HangTV));

    const tdLoyalty = createEl('td', 'num', numFmt.format(Number(m.DiemLoyalty || 0)));
    const tdPkg = createEl('td', 'num', String(m.SoGoiHoatDong || 0));

    const tdStatus = document.createElement('td');
    tdStatus.append(createEl('span', statusBadgeClass(m.TrangThai), m.TrangThai));

    tr.append(tdCode, tdName, tdPhone, tdTier, tdLoyalty, tdPkg, tdStatus);

    const onSelect = () => selectMember(m.MaHV);
    tr.addEventListener('click', onSelect);
    tr.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        onSelect();
      }
    });
    return tr;
  });

  membersTableBody.replaceChildren(...rows);
}

function resetMemberFilters() {
  state.searchQuery = '';
  state.statusFilter = '';
  state.tierFilter = '';
  memberSearchInput.value = '';
  btnClearSearch.classList.add('hidden');
  tierFilterSelect.value = '';
  for (const c of statusChipsWrap.querySelectorAll('.chip')) {
    c.classList.toggle('is-active', c.dataset.status === '');
  }
  loadMembers();
}

async function loadMembers() {
  const params = new URLSearchParams();
  if (state.searchQuery) params.set('q', state.searchQuery);
  if (state.statusFilter) params.set('trangThai', state.statusFilter);
  if (state.tierFilter) params.set('hangTV', state.tierFilter);

  try {
    const { body } = await fetchJson(`/api/members?${params.toString()}`);
    if (!body.ok) {
      membersTableBody.innerHTML = '';
      const tr = document.createElement('tr');
      const td = createEl('td', 'table-state', body.error?.message || 'Lỗi tải dữ liệu hội viên.');
      td.colSpan = 7;
      tr.append(td);
      membersTableBody.append(tr);
      return;
    }

    state.members = body.data.members || [];
    renderSummary(body.data.summary || {});
    populateFilterControls(body.data.filters || {});
    renderMembersTable(state.members);

    if (state.selectedMaHV) {
      const stillExists = state.members.some((m) => m.MaHV === state.selectedMaHV);
      if (stillExists) selectMember(state.selectedMaHV, false);
    } else if (state.members.length > 0) {
      selectMember(state.members[0].MaHV, false);
    }
  } catch (err) {
    const tr = document.createElement('tr');
    const td = createEl('td', 'table-state', `Lỗi kết nối: ${err.message}`);
    td.colSpan = 7;
    tr.append(td);
    membersTableBody.replaceChildren(tr);
  }
}

async function selectMember(maHV, scrollIntoView = false) {
  state.selectedMaHV = maHV;
  for (const row of membersTableBody.querySelectorAll('.member-row')) {
    row.classList.toggle('is-selected', row.dataset.mahv === maHV);
  }

  try {
    const { body } = await fetchJson(`/api/members/${encodeURIComponent(maHV)}`);
    if (!body.ok) return;
    renderMemberDetail(body.data);
    if (scrollIntoView) {
      memberDetailContent.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    }
  } catch {
    // Bo qua loi tam thoi
  }
}

function renderMemberDetail({ member, packages, invoices, checkins }) {
  memberDetailEmpty.classList.add('hidden');
  memberDetailContent.classList.remove('hidden');

  detailAvatar.textContent = getInitials(member.HoTen);
  detailHoTen.textContent = member.HoTen;
  detailTrangThai.className = statusBadgeClass(member.TrangThai);
  detailTrangThai.textContent = member.TrangThai;
  detailMaHV.textContent = member.MaHV;
  detailHangTV.className = tierBadgeClass(member.HangTV);
  detailHangTV.textContent = `Hạng ${member.HangTV}`;
  detailLoyalty.textContent = `${numFmt.format(Number(member.DiemLoyalty || 0))} điểm`;
  detailChiTieu.textContent = formatVnd(member.ChiTieuNam);

  // Profile fields
  const fields = [
    ['Số điện thoại', member.SoDT || '—'],
    ['Email', member.Email || '—'],
    ['Mã thẻ tập', member.MaThe || '—'],
    ['CCCD', member.CCCD || '—'],
    ['Giới tính / Ngày sinh', `${member.GioiTinh || '—'} · ${formatDate(member.NgaySinh)}`],
    ['Ngày đăng ký', formatDate(member.NgayDangKy)],
  ];

  detailProfileGrid.replaceChildren(
    ...fields.map(([label, val]) => {
      const wrap = createEl('div', 'profile-item');
      wrap.append(createEl('dt', '', label), createEl('dd', '', val));
      return wrap;
    })
  );

  // Packages
  detailPkgCount.textContent = String(packages.length);
  if (!packages.length) {
    detailPackagesList.replaceChildren(
      createEl(
        'p',
        'empty-note',
        'Chưa có gói dịch vụ nào. Nếu check-in ngay lúc này, SQL Server sẽ từ chối với mã 54001.'
      )
    );
  } else {
    detailPackagesList.replaceChildren(
      ...packages.map((p) => {
        const card = createEl('div', 'mini-card');
        const top = createEl('div', 'mini-card-top');
        top.append(
          createEl('span', '', `${p.TenGoi} (${p.LoaiGoi})`),
          createEl('span', statusBadgeClass(p.TrangThai), p.TrangThai)
        );
        const ptText = p.SoBuoiConLai !== null && p.SoBuoiConLai !== undefined
          ? ` · Còn ${p.SoBuoiConLai} buổi PT`
          : '';
        const sub = createEl(
          'div',
          'mini-card-sub',
          `${p.MaDKG} · ${formatDate(p.NgayBD)} → ${formatDate(p.NgayHetHan)}${ptText}`
        );
        card.append(top, sub);
        return card;
      })
    );
  }

  // Recent invoices
  detailInvCount.textContent = String(invoices.length);
  if (!invoices.length) {
    detailInvoicesList.replaceChildren(createEl('p', 'empty-note', 'Chưa có hóa đơn nào.'));
  } else {
    detailInvoicesList.replaceChildren(
      ...invoices.map((inv) => {
        const card = createEl('div', 'mini-card');
        const top = createEl('div', 'mini-card-top');
        top.append(
          createEl('span', '', `${inv.MaHD} · ${formatVnd(inv.TongTien)}`),
          createEl('span', statusBadgeClass(inv.TrangThai), inv.TrangThai)
        );
        const sub = createEl(
          'div',
          'mini-card-sub',
          `${inv.TenCN || inv.MaCN} · ${formatDateTime(inv.NgayLap)}${inv.HinhThucTT ? ` · ${inv.HinhThucTT}` : ''}`
        );
        card.append(top, sub);
        return card;
      })
    );
  }

  // Recent check-ins
  detailCiCount.textContent = String(checkins.length);
  if (!checkins.length) {
    detailCheckinsList.replaceChildren(createEl('p', 'empty-note', 'Chưa có lượt check-in nào.'));
  } else {
    detailCheckinsList.replaceChildren(
      ...checkins.map((ci) => {
        const card = createEl('div', 'mini-card');
        const top = createEl('div', 'mini-card-top');
        const isIn = !ci.TGRa;
        top.append(
          createEl('span', '', `${ci.TenCN || ci.MaCN} (${ci.CuaKiemSoat || '—'})`),
          createEl('span', isIn ? 'status-badge status-active' : 'status-badge status-paused', isIn ? 'Đang tập' : 'Đã ra')
        );
        const sub = createEl(
          'div',
          'mini-card-sub',
          `Vào: ${formatDateTime(ci.TGVao)}${ci.TGRa ? ` · Ra: ${formatDateTime(ci.TGRa)}` : ''}`
        );
        card.append(top, sub);
        return card;
      })
    );
  }
}

// Debounced live search
let searchTimer = null;
memberSearchInput.addEventListener('input', () => {
  const val = memberSearchInput.value.trim();
  btnClearSearch.classList.toggle('hidden', val.length === 0);
  clearTimeout(searchTimer);
  searchTimer = setTimeout(() => {
    state.searchQuery = val;
    loadMembers();
  }, 240);
});

btnClearSearch.addEventListener('click', () => {
  memberSearchInput.value = '';
  btnClearSearch.classList.add('hidden');
  state.searchQuery = '';
  loadMembers();
  memberSearchInput.focus();
});

tierFilterSelect.addEventListener('change', () => {
  state.tierFilter = tierFilterSelect.value;
  loadMembers();
});

btnReloadMembers.addEventListener('click', loadMembers);

btnQuickCheckIn.addEventListener('click', () => {
  if (state.selectedMaHV) {
    maHVInput.value = state.selectedMaHV;
  }
  switchTab('checkin');
});

btnQuickInvoice.addEventListener('click', () => {
  if (state.selectedMaHV) {
    invoiceSelectedHint.textContent = `Đang chọn sẵn hội viên ${state.selectedMaHV} (${detailHoTen.textContent}). Giao diện giỏ hàng TVP & thanh toán sẽ hoàn thiện ở Phần 2.2 và 2.3.`;
  }
  switchTab('invoices');
});

/* ==================== TAB 3: CHECK-IN / CHECK-OUT ==================== */
function showResult({ ok, title, codeText, message, payload }) {
  resultBox.classList.remove('hidden', 'ok', 'error');
  resultBox.classList.add(ok ? 'ok' : 'error');
  resultTitle.textContent = title;
  resultCode.textContent = codeText;
  resultMessage.textContent = message;
  resultJson.textContent = JSON.stringify(payload, null, 2);
}

async function loadCheckInMeta() {
  try {
    const { body } = await fetchJson('/api/checkin/meta');
    if (!body.ok) return;

    maCNSelect.replaceChildren(
      ...body.data.branches.map((b) => {
        const opt = document.createElement('option');
        opt.value = b.MaCN;
        opt.textContent = `${b.MaCN} — ${b.TenCN} (${b.TrangThai})`;
        return opt;
      })
    );

    memberList.replaceChildren(
      ...body.data.members.map((m) => {
        const opt = document.createElement('option');
        opt.value = m.MaHV;
        opt.label = `${m.HoTen} | ${m.SoDT} (${m.TrangThai})`;
        return opt;
      })
    );
  } catch {
    // Khong chan form neu meta loi
  }
}

function handleCheckInApiResponse(actionName, status, body) {
  if (body.ok) {
    showResult({
      ok: true,
      title: `${actionName} — Thành công`,
      codeText: `HTTP ${status}`,
      message: body.data?.LyDo
        ? `HasRight = ${body.data.HasRight} | Lý do: ${body.data.LyDo}`
        : 'Stored Procedure thực thi thành công.',
      payload: body,
    });
    return;
  }

  const sqlCode = body.error?.sqlErrorNumber;
  showResult({
    ok: false,
    title: `${actionName} — Bị từ chối`,
    codeText: sqlCode ? `SQL Error ${sqlCode} (HTTP ${status})` : `HTTP ${status}`,
    message: body.error?.message || 'Có lỗi xảy ra.',
    payload: body,
  });
}

checkinForm.addEventListener('submit', async (e) => {
  e.preventDefault();
  try {
    const { status, body } = await fetchJson('/api/checkin', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        maHV: maHVInput.value.trim(),
        maCN: maCNSelect.value.trim(),
        cuaKiemSoat: cuaInput.value.trim() || null,
      }),
    });
    handleCheckInApiResponse('sp_CheckIn', status, body);
  } catch (err) {
    showResult({
      ok: false,
      title: 'sp_CheckIn — Lỗi mạng',
      codeText: 'NETWORK',
      message: err.message,
      payload: { error: err.message },
    });
  }
});

btnCheckRight.addEventListener('click', async () => {
  const params = new URLSearchParams({
    maHV: maHVInput.value.trim(),
    maCN: maCNSelect.value.trim(),
  });
  try {
    const { status, body } = await fetchJson(`/api/checkin/right?${params}`);
    handleCheckInApiResponse('fn_KiemTraQuyenCheckIn', status, body);
  } catch (err) {
    showResult({
      ok: false,
      title: 'fn_KiemTraQuyenCheckIn — Lỗi mạng',
      codeText: 'NETWORK',
      message: err.message,
      payload: { error: err.message },
    });
  }
});

btnCheckOut.addEventListener('click', async () => {
  try {
    const { status, body } = await fetchJson('/api/checkin/checkout', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        maHV: maHVInput.value.trim(),
        maCN: maCNSelect.value.trim() || null,
      }),
    });
    handleCheckInApiResponse('sp_CheckOut', status, body);
  } catch (err) {
    showResult({
      ok: false,
      title: 'sp_CheckOut — Lỗi mạng',
      codeText: 'NETWORK',
      message: err.message,
      payload: { error: err.message },
    });
  }
});

btnRefreshHealth.addEventListener('click', loadHealth);

/* ==================== INIT ==================== */
const initialHash = window.location.hash.replace('#', '');
if (tabPanels[initialHash]) {
  switchTab(initialHash);
}

loadHealth();
loadMembers();
loadCheckInMeta();
