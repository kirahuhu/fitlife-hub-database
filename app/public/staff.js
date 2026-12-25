/* ==================== TAB DIEU CHUYEN NHAN SU & LICH SU CONG TAC ==================== */
(function initStaffModule() {
  const panel = document.getElementById('panel-staff');
  if (!panel || typeof window.SearchableSelect !== 'function') return;

  const numFmt = new Intl.NumberFormat('vi-VN');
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

  function normalizeText(str) {
    return String(str || '')
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/đ/g, 'd')
      .trim();
  }

  async function fetchJson(url, options) {
    const res = await fetch(url, options);
    return res.json();
  }

  /* ---------- DOM ---------- */
  const btnReloadStaff = document.getElementById('btnReloadStaff');
  const kpiStaffTotal = document.getElementById('kpiStaffTotal');
  const kpiStaffConcurrent = document.getElementById('kpiStaffConcurrent');
  const kpiStaffBranches = document.getElementById('kpiStaffBranches');

  const staffTransferForm = document.getElementById('staffTransferForm');
  const staffCurrentInfo = document.getElementById('staffCurrentInfo');
  const staffNgayBD = document.getElementById('staffNgayBD');
  const staffLoaiPhanCong = document.getElementById('staffLoaiPhanCong');
  const staffModeHint = document.getElementById('staffModeHint');
  const btnSubmitTransfer = document.getElementById('btnSubmitTransfer');
  const staffResultBox = document.getElementById('staffResultBox');
  const staffResultTitle = document.getElementById('staffResultTitle');
  const staffResultCode = document.getElementById('staffResultCode');
  const staffResultMessage = document.getElementById('staffResultMessage');

  const staffDirectoryRole = document.getElementById('staffDirectoryRole');
  const staffDirectorySearch = document.getElementById('staffDirectorySearch');
  const staffDirectoryBody = document.getElementById('staffDirectoryBody');

  const histSearchInput = document.getElementById('histSearchInput');
  const btnClearHistSearch = document.getElementById('btnClearHistSearch');
  const histFilterBranch = document.getElementById('histFilterBranch');
  const histFilterType = document.getElementById('histFilterType');
  const histFilterStatus = document.getElementById('histFilterStatus');
  const histRoleChips = document.getElementById('histRoleChips');
  const staffHistoryCountBadge = document.getElementById('staffHistoryCountBadge');
  const staffHistoryScope = document.getElementById('staffHistoryScope');
  const staffHistoryBody = document.getElementById('staffHistoryBody');
  const staffHistPageInfo = document.getElementById('staffHistPageInfo');
  const btnStaffHistPrev = document.getElementById('btnStaffHistPrev');
  const btnStaffHistNext = document.getElementById('btnStaffHistNext');

  const staffState = {
    loadedOnce: false,
    rolesInitialized: false,
    staff: [],
    branches: [],
    chucVuList: [],
    dirQuery: '',
    dirRole: '',
    // Bottom history filters + pagination
    histQuery: '',
    histRole: '',
    histPage: 1,
    histPageSize: 15,
    histTotal: 0,
    histTotalPages: 1,
  };

  if (staffNgayBD && !staffNgayBD.value) {
    staffNgayBD.value = todayLocalIso();
  }

  const comboStaffMaNV = new window.SearchableSelect(document.getElementById('comboStaffMaNV'), {
    placeholder: 'Chọn nhân viên...',
    searchPlaceholder: 'Tìm tên, mã NV, chức vụ hoặc chi nhánh...',
    onChange: () => {
      renderSelectedStaffCurrentInfo();
      highlightDirectorySelection();
    },
  });

  const comboStaffMaCN = new window.SearchableSelect(document.getElementById('comboStaffMaCN'), {
    placeholder: 'Chọn chi nhánh mới...',
    searchPlaceholder: 'Tìm tên hoặc mã chi nhánh...',
  });

  function showStaffResult({ ok, title, codeText, message }) {
    staffResultBox.classList.remove('hidden', 'ok', 'error');
    staffResultBox.classList.add(ok ? 'ok' : 'error');
    staffResultTitle.textContent = title;
    staffResultCode.textContent = codeText || '';
    staffResultCode.classList.toggle('hidden', !codeText);
    staffResultMessage.textContent = message;
  }

  function updateModeHint() {
    if (!staffModeHint || !staffLoaiPhanCong) return;
    if (staffLoaiPhanCong.value === 'Kiêm nhiệm') {
      staffModeHint.textContent =
        'Phân công Kiêm nhiệm giữ nguyên công tác Chính hiện tại và bổ sung thêm chi nhánh hỗ trợ (không được trùng chi nhánh đang làm Chính).';
    } else {
      staffModeHint.textContent =
        'Điều chuyển Chính sẽ kết thúc đợt công tác Chính cũ vào ngày liền trước ngày bắt đầu mới và cập nhật chi nhánh quản lý nếu nhân viên là Quản lý chi nhánh.';
    }
  }

  function renderSelectedStaffCurrentInfo() {
    const maNV = comboStaffMaNV.getValue();
    const nv = staffState.staff.find((s) => s.MaNV === maNV);
    if (!nv) {
      staffCurrentInfo.textContent = 'Chọn nhân viên để xem chi nhánh công tác hiện tại.';
      return;
    }

    const head = el('div', 'member-name-cell', `${nv.HoTen} (${nv.MaNV}) · ${nv.ChucVu}`);
    const pills = el('div', 'assign-pills');
    const assigns = nv.CongTacHienTai || [];

    if (!assigns.length) {
      pills.append(el('span', 'status-badge status-inactive', 'Chưa có đợt công tác đang hiệu lực'));
    } else {
      for (const ct of assigns) {
        const isMain = ct.LoaiPhanCong === 'Chính';
        pills.append(
          el(
            'span',
            isMain ? 'status-badge status-active' : 'status-badge status-paused',
            `${ct.LoaiPhanCong}: ${ct.TenCN || ct.MaCN} (từ ${formatDate(ct.NgayBD)})`
          )
        );
      }
    }

    if (nv.LaQuanLyCN) {
      pills.append(el('span', 'tier-badge tier-gold', 'Quản lý CN'));
    }
    if (nv.LaHLV) {
      pills.append(el('span', 'tier-badge tier-platinum', `HLV · ${nv.ChuyenMon || 'PT'}`));
    }

    staffCurrentInfo.replaceChildren(head, pills);
  }

  function highlightDirectorySelection() {
    const selected = comboStaffMaNV.getValue();
    for (const tr of staffDirectoryBody.querySelectorAll('tr[data-manv]')) {
      tr.classList.toggle('is-selected', tr.dataset.manv === selected);
    }
  }

  function renderStaffDirectory() {
    const q = normalizeText(staffState.dirQuery);
    const list = staffState.staff.filter((s) => {
      if (staffState.dirRole && s.ChucVu !== staffState.dirRole) return false;
      if (!q) return true;
      return normalizeText(`${s.MaNV} ${s.HoTen} ${s.ChucVu} ${s.TenCNChinh || ''} ${s.MaCNChinh || ''}`).includes(q);
    });

    if (!list.length) {
      const tr = document.createElement('tr');
      const td = el('td', 'table-state', 'Không tìm thấy nhân viên phù hợp.');
      td.colSpan = 4;
      tr.append(td);
      staffDirectoryBody.replaceChildren(tr);
      return;
    }

    const selected = comboStaffMaNV.getValue();
    staffDirectoryBody.replaceChildren(
      ...list.map((s) => {
        const tr = document.createElement('tr');
        tr.className = `member-row${s.MaNV === selected ? ' is-selected' : ''}`;
        tr.tabIndex = 0;
        tr.dataset.manv = s.MaNV;

        const tdName = document.createElement('td');
        tdName.append(
          el('div', 'member-name-cell', s.HoTen),
          el('div', 'member-sub-cell', s.MaNV)
        );

        const tdRole = el('td', '', s.ChucVu);

        const tdMain = document.createElement('td');
        tdMain.append(
          el('div', 'member-name-cell', s.TenCNChinh || s.MaCNChinh || '—'),
          el('div', 'member-sub-cell', s.NgayBDChinh ? `Từ ${formatDate(s.NgayBDChinh)}` : '')
        );

        const tdConc = document.createElement('td');
        const concList = (s.CongTacHienTai || []).filter((c) => c.LoaiPhanCong === 'Kiêm nhiệm');
        if (concList.length) {
          tdConc.append(
            el(
              'span',
              'status-badge status-paused',
              concList.map((c) => c.MaCN).join(', ')
            )
          );
        } else {
          tdConc.textContent = '—';
        }

        const onSelect = () => {
          comboStaffMaNV.setValue(s.MaNV, true);
          if (histSearchInput) {
            histSearchInput.value = s.MaNV;
            btnClearHistSearch.classList.remove('hidden');
            staffState.histQuery = s.MaNV;
            staffState.histPage = 1;
            loadStaffHistory();
          }
        };
        tr.addEventListener('click', onSelect);
        tr.addEventListener('keydown', (e) => {
          if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            onSelect();
          }
        });

        tr.append(tdName, tdRole, tdMain, tdConc);
        return tr;
      })
    );
  }

  function createRoleChip(value, label, isActive) {
    const btn = el('button', `chip${isActive ? ' is-active' : ''}`, label);
    btn.type = 'button';
    btn.dataset.role = value;
    btn.addEventListener('click', () => {
      staffState.histRole = value;
      staffState.histPage = 1;
      for (const c of histRoleChips.querySelectorAll('.chip')) {
        c.classList.toggle('is-active', c.dataset.role === value);
      }
      loadStaffHistory();
    });
    return btn;
  }

  function populateFilters() {
    if (histFilterBranch) {
      const prev = histFilterBranch.value;
      const opts = [el('option', '', 'Tất cả chi nhánh')];
      opts[0].value = '';
      for (const b of staffState.branches) {
        const o = el('option', '', b.TenCN);
        o.value = b.MaCN;
        opts.push(o);
      }
      histFilterBranch.replaceChildren(...opts);
      histFilterBranch.value = prev;
    }

    if (staffDirectoryRole) {
      const prev = staffDirectoryRole.value;
      const opts = [el('option', '', 'Tất cả chức vụ')];
      opts[0].value = '';
      for (const role of staffState.chucVuList) {
        const o = el('option', '', role);
        o.value = role;
        opts.push(o);
      }
      staffDirectoryRole.replaceChildren(...opts);
      staffDirectoryRole.value = prev;
    }

    if (!staffState.rolesInitialized && histRoleChips && staffState.chucVuList.length) {
      staffState.rolesInitialized = true;
      const chips = [createRoleChip('', 'Tất cả chức vụ', true)];
      for (const role of staffState.chucVuList) {
        chips.push(createRoleChip(role, role, false));
      }
      histRoleChips.replaceChildren(...chips);
    }
  }

  function resetHistoryFilters() {
    staffState.histQuery = '';
    staffState.histRole = '';
    staffState.histPage = 1;
    if (histSearchInput) histSearchInput.value = '';
    if (btnClearHistSearch) btnClearHistSearch.classList.add('hidden');
    if (histFilterBranch) histFilterBranch.value = '';
    if (histFilterType) histFilterType.value = '';
    if (histFilterStatus) histFilterStatus.value = '';
    if (histRoleChips) {
      for (const c of histRoleChips.querySelectorAll('.chip')) {
        c.classList.toggle('is-active', c.dataset.role === '');
      }
    }
    loadStaffHistory();
  }

  async function loadStaffMeta() {
    try {
      const body = await fetchJson('/api/staff/meta');
      if (!body.ok) return;

      staffState.staff = body.data.staff || [];
      staffState.branches = body.data.branches || [];
      staffState.chucVuList = body.data.filters?.chucVuList || [];
      const sum = body.data.summary || {};

      kpiStaffTotal.textContent = numFmt.format(Number(sum.tongNhanVien || 0));
      kpiStaffConcurrent.textContent = numFmt.format(Number(sum.dangKiemNhiem || 0));
      kpiStaffBranches.textContent = numFmt.format(Number(sum.tongChiNhanh || 0));

      const prevNV = comboStaffMaNV.getValue();
      const prevCN = comboStaffMaCN.getValue();

      comboStaffMaNV.setOptions(
        staffState.staff.map((s) => ({
          value: s.MaNV,
          label: s.HoTen,
          triggerLabel: `${s.HoTen} (${s.MaNV} · ${s.ChucVu})`,
          sub: `${s.MaNV} · ${s.ChucVu} · Chính: ${s.TenCNChinh || s.MaCNChinh || '—'}`,
          badge: s.SoKiemNhiem > 0 ? `+${s.SoKiemNhiem} kiêm nhiệm` : s.MaCNChinh || '',
          badgeClass: s.SoKiemNhiem > 0 ? '' : 'is-accent',
          searchText: `${s.MaNV} ${s.HoTen} ${s.ChucVu} ${s.MaCNChinh || ''} ${s.TenCNChinh || ''}`,
        })),
        prevNV
      );

      comboStaffMaCN.setOptions(
        staffState.branches.map((b) => ({
          value: b.MaCN,
          label: b.TenCN,
          triggerLabel: `${b.TenCN} (${b.MaCN})`,
          sub: `${b.MaCN} · ${b.TrangThai}`,
          badge: b.TrangThai === 'Đang hoạt động' ? 'Hoạt động' : b.TrangThai,
          badgeClass: b.TrangThai === 'Đang hoạt động' ? 'is-accent' : 'is-muted',
          searchText: `${b.MaCN} ${b.TenCN}`,
        })),
        prevCN
      );

      populateFilters();
      renderSelectedStaffCurrentInfo();
      renderStaffDirectory();
    } catch {
      // Bo qua loi tam thoi
    }
  }

  async function loadStaffHistory() {
    const params = new URLSearchParams({
      page: String(staffState.histPage),
      pageSize: String(staffState.histPageSize),
    });
    if (staffState.histQuery) params.set('q', staffState.histQuery);
    if (staffState.histRole) params.set('chucVu', staffState.histRole);
    if (histFilterBranch?.value) params.set('maCN', histFilterBranch.value);
    if (histFilterType?.value) params.set('loaiPhanCong', histFilterType.value);
    if (histFilterStatus?.value) params.set('trangThai', histFilterStatus.value);

    try {
      const body = await fetchJson(`/api/staff/history?${params.toString()}`);
      if (!body.ok) return;
      const rows = body.data || [];
      const meta = body.meta || {};

      staffState.histTotal = Number(meta.total ?? rows.length);
      staffState.histPage = Number(meta.page || 1);
      staffState.histTotalPages = Number(meta.totalPages || 1);

      if (staffHistoryCountBadge) {
        staffHistoryCountBadge.textContent = `Hiển thị ${rows.length} / ${numFmt.format(staffState.histTotal)} bản ghi`;
      }
      if (staffHistoryScope) {
        const parts = [];
        if (staffState.histRole) parts.push(staffState.histRole);
        if (histFilterBranch?.value) parts.push(histFilterBranch.value);
        if (staffState.histQuery) parts.push(`"${staffState.histQuery}"`);
        staffHistoryScope.textContent = parts.length ? parts.join(' · ') : 'Toàn hệ thống';
      }
      if (staffHistPageInfo) {
        staffHistPageInfo.textContent = `Trang ${staffState.histPage} / ${staffState.histTotalPages} · Tổng ${numFmt.format(staffState.histTotal)} bản ghi`;
      }
      if (btnStaffHistPrev) btnStaffHistPrev.disabled = staffState.histPage <= 1;
      if (btnStaffHistNext) btnStaffHistNext.disabled = staffState.histPage >= staffState.histTotalPages;

      if (!rows.length) {
        const tr = document.createElement('tr');
        const td = el('td', 'table-state');
        td.colSpan = 7;

        const box = el('div', 'empty-state-box');
        box.append(
          el('strong', '', 'Không tìm thấy lịch sử công tác phù hợp'),
          el('p', '', 'Thử chọn chức vụ khác, đổi từ khóa hoặc xóa bộ lọc đang chọn.')
        );
        const resetBtn = el('button', 'btn btn-secondary btn-sm', 'Xóa bộ lọc');
        resetBtn.type = 'button';
        resetBtn.addEventListener('click', resetHistoryFilters);
        box.append(resetBtn);

        td.append(box);
        tr.append(td);
        staffHistoryBody.replaceChildren(tr);
        return;
      }

      staffHistoryBody.replaceChildren(
        ...rows.map((r) => {
          const tr = document.createElement('tr');

          const tdCode = document.createElement('td');
          tdCode.append(el('span', 'code-chip', r.MaNV));

          const tdName = el('td', 'member-name-cell', r.HoTen);
          const tdRole = el('td', '', r.ChucVu || '—');

          const tdBranch = document.createElement('td');
          tdBranch.append(
            el('div', 'member-name-cell', r.TenCN || r.MaCN),
            el('div', 'member-sub-cell', r.MaCN)
          );

          const tdType = document.createElement('td');
          const isMain = r.LoaiPhanCong === 'Chính';
          tdType.append(
            el('span', isMain ? 'tier-badge tier-platinum' : 'tier-badge tier-gold', r.LoaiPhanCong)
          );

          const tdStart = el('td', '', formatDate(r.NgayBD));

          const tdEnd = document.createElement('td');
          if (!r.NgayKT) {
            tdEnd.append(el('span', 'status-badge status-active', 'Đang công tác'));
          } else {
            tdEnd.textContent = formatDate(r.NgayKT);
          }

          tr.append(tdCode, tdName, tdRole, tdBranch, tdType, tdStart, tdEnd);
          return tr;
        })
      );
    } catch {
      // Bo qua loi tam thoi
    }
  }

  async function loadAllStaff() {
    await loadStaffMeta();
    await loadStaffHistory();
  }

  if (staffLoaiPhanCong) {
    staffLoaiPhanCong.addEventListener('change', updateModeHint);
    updateModeHint();
  }

  if (staffTransferForm) {
    staffTransferForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      btnSubmitTransfer.disabled = true;

      const payload = {
        maNV: comboStaffMaNV.getValue(),
        maCNMoi: comboStaffMaCN.getValue(),
        ngayBD: staffNgayBD.value,
        loaiPhanCong: staffLoaiPhanCong.value,
      };

      try {
        const body = await fetchJson('/api/staff/transfer', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload),
        });

        if (body.ok) {
          const d = body.data || {};
          const msg =
            d.LoaiPhanCong === 'Kiêm nhiệm'
              ? `Đã phân công kiêm nhiệm cho ${d.MaNV} tại ${d.MaCN_Moi} từ ${formatDate(d.NgayBD_Moi)} (giữ nguyên chi nhánh chính ${d.MaCN_Cu}).`
              : `Đã điều chuyển ${d.MaNV} từ ${d.MaCN_Cu} (kết thúc ${formatDate(d.NgayKT_Cu)}) sang ${d.MaCN_Moi} từ ${formatDate(d.NgayBD_Moi)}.`;

          showStaffResult({
            ok: true,
            title: 'Điều chuyển thành công',
            codeText: d.LoaiPhanCong || payload.loaiPhanCong,
            message: msg,
          });

          if (histSearchInput) {
            histSearchInput.value = payload.maNV;
            btnClearHistSearch.classList.remove('hidden');
          }
          staffState.histQuery = payload.maNV;
          staffState.histPage = 1;
          await loadAllStaff();
          window.dispatchEvent(new CustomEvent('fitlife:stafftransferred', { detail: d }));
          return;
        }

        const errCode = body.error?.sqlErrorNumber;
        showStaffResult({
          ok: false,
          title: 'Không thể điều chuyển nhân viên',
          codeText: errCode ? `Mã ${errCode}` : '',
          message: body.error?.message || 'Vui lòng kiểm tra lại thông tin điều chuyển.',
        });
      } catch (err) {
        showStaffResult({
          ok: false,
          title: 'Lỗi kết nối',
          codeText: '',
          message: err.message,
        });
      } finally {
        btnSubmitTransfer.disabled = false;
      }
    });
  }

  if (staffDirectorySearch) {
    staffDirectorySearch.addEventListener('input', () => {
      staffState.dirQuery = staffDirectorySearch.value.trim();
      renderStaffDirectory();
    });
  }
  if (staffDirectoryRole) {
    staffDirectoryRole.addEventListener('change', () => {
      staffState.dirRole = staffDirectoryRole.value;
      renderStaffDirectory();
    });
  }

  let histSearchTimer = null;
  if (histSearchInput) {
    histSearchInput.addEventListener('input', () => {
      const val = histSearchInput.value.trim();
      btnClearHistSearch.classList.toggle('hidden', val.length === 0);
      clearTimeout(histSearchTimer);
      histSearchTimer = setTimeout(() => {
        staffState.histQuery = val;
        staffState.histPage = 1;
        loadStaffHistory();
      }, 240);
    });
  }
  if (btnClearHistSearch) {
    btnClearHistSearch.addEventListener('click', () => {
      histSearchInput.value = '';
      btnClearHistSearch.classList.add('hidden');
      staffState.histQuery = '';
      staffState.histPage = 1;
      loadStaffHistory();
      histSearchInput.focus();
    });
  }

  for (const ctrl of [histFilterBranch, histFilterType, histFilterStatus]) {
    if (ctrl) {
      ctrl.addEventListener('change', () => {
        staffState.histPage = 1;
        loadStaffHistory();
      });
    }
  }

  if (btnStaffHistPrev) {
    btnStaffHistPrev.addEventListener('click', () => {
      if (staffState.histPage > 1) {
        staffState.histPage -= 1;
        loadStaffHistory();
      }
    });
  }
  if (btnStaffHistNext) {
    btnStaffHistNext.addEventListener('click', () => {
      if (staffState.histPage < staffState.histTotalPages) {
        staffState.histPage += 1;
        loadStaffHistory();
      }
    });
  }

  if (btnReloadStaff) {
    btnReloadStaff.addEventListener('click', loadAllStaff);
  }

  window.addEventListener('fitlife:tabchange', (e) => {
    if (e.detail?.tab === 'staff' && !staffState.loadedOnce) {
      staffState.loadedOnce = true;
      loadAllStaff();
    }
  });

  if (window.location.hash.replace('#', '') === 'staff') {
    staffState.loadedOnce = true;
    loadAllStaff();
  }
})();
