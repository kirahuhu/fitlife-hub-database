/* ==================== STATE ==================== */
const state = {
  activeTab: 'members',
  searchQuery: '',
  statusFilter: '',
  tierFilter: '',
  branchFilter: '',
  memberPage: 1,
  memberPageSize: 20,
  memberTotal: 0,
  memberTotalPages: 1,
  members: [],
  selectedMaHV: null,
  selectedMemberData: null,
  memberModalMode: 'create',
  filtersInitialized: false,

  // Tab 2: Invoices
  catalog: {
    activeMaCN: 'CN001',
    branches: [],
    members: [],
    staff: [],
    packages: [],
    products: [],
  },
  pickerKind: 'package', // 'package' | 'product'
  showStoppedItems: false,
  cart: [], // [{ kind, code, name, sub, unitPrice, qty, stock }]
  invoiceStatusFilter: '',
  invoiceSearchQuery: '',
  invoices: [],
  selectedMaHD: null,
  selectedInvoiceData: null,

  // Tab 3: Check-in / Check-out
  checkInBranchFilter: '',
};

/* ==================== HELPERS ==================== */
const numFmt = new Intl.NumberFormat('vi-VN');

function normalizeText(str) {
  return String(str || '')
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/g, 'd')
    .trim();
}

function formatVnd(amount) {
  return `${numFmt.format(Number(amount || 0))} ₫`;
}

function formatDate(val) {
  if (!val) return '—';
  const d = new Date(val);
  if (Number.isNaN(d.getTime())) return String(val);
  // SQL Server tra gio dia phuong nhung driver gan nhan UTC -> hien thi theo UTC de khong bi lech +7h
  return d.toLocaleDateString('vi-VN', { timeZone: 'UTC' });
}

function formatDateTime(val) {
  if (!val) return '—';
  const d = new Date(val);
  if (Number.isNaN(d.getTime())) return String(val);
  return d.toLocaleString('vi-VN', {
    timeZone: 'UTC',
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

/* ==================== SEARCHABLE COMBOBOX COMPONENT ==================== */
const allCombos = [];

class SearchableSelect {
  constructor(
    container,
    {
      placeholder = 'Chọn...',
      searchPlaceholder = 'Gõ để tìm...',
      onChange = null,
      remoteSearch = null,
      allowEmpty = false,
    } = {}
  ) {
    this.container = container;
    this.allowEmpty = allowEmpty;
    this.placeholder = placeholder;
    this.searchPlaceholder = searchPlaceholder;
    this.onChange = onChange;
    this.remoteSearch = remoteSearch;
    this.options = [];
    this.filtered = [];
    this.value = '';
    this.selectedOption = null;
    this.isOpen = false;
    this.highlightIndex = -1;
    this._searchTimer = null;
    this._searchSeq = 0;

    this._buildDom();
    allCombos.push(this);
  }

  _normalizeOption(o) {
    return {
      ...o,
      _search: normalizeText(`${o.label || ''} ${o.sub || ''} ${o.badge || ''} ${o.searchText || ''} ${o.value || ''}`),
    };
  }

  _buildDom() {
    this.trigger = createEl('button', 'combo-trigger');
    this.trigger.type = 'button';
    this.trigger.setAttribute('aria-haspopup', 'listbox');
    this.trigger.setAttribute('aria-expanded', 'false');

    this.triggerText = createEl('span', 'combo-trigger-text combo-trigger-placeholder', this.placeholder);
    const chevron = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    chevron.setAttribute('class', 'combo-chevron');
    chevron.setAttribute('viewBox', '0 0 24 24');
    chevron.setAttribute('width', '16');
    chevron.setAttribute('height', '16');
    chevron.setAttribute('fill', 'none');
    chevron.setAttribute('stroke', 'currentColor');
    chevron.setAttribute('stroke-width', '2.2');
    chevron.setAttribute('aria-hidden', 'true');
    const poly = document.createElementNS('http://www.w3.org/2000/svg', 'polyline');
    poly.setAttribute('points', '6 9 12 15 18 9');
    chevron.append(poly);

    this.trigger.append(this.triggerText, chevron);

    this.popover = createEl('div', 'combo-popover hidden');
    const searchWrap = createEl('div', 'combo-search-wrap');
    searchWrap.innerHTML =
      '<svg class="combo-search-icon" viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>';

    this.searchInput = createEl('input', 'combo-search-input');
    this.searchInput.type = 'search';
    this.searchInput.placeholder = this.searchPlaceholder;
    this.searchInput.autocomplete = 'off';
    searchWrap.append(this.searchInput);

    this.listEl = createEl('div', 'combo-list');
    this.listEl.setAttribute('role', 'listbox');

    this.popover.append(searchWrap, this.listEl);
    this.container.replaceChildren(this.trigger, this.popover);

    this.trigger.addEventListener('click', () => {
      if (this.isOpen) this.close();
      else this.open();
    });

    this.searchInput.addEventListener('input', () => {
      this._filter(this.searchInput.value);
    });

    this.searchInput.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown') {
        e.preventDefault();
        if (this.filtered.length) {
          this.highlightIndex = (this.highlightIndex + 1) % this.filtered.length;
          this._updateHighlight();
        }
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        if (this.filtered.length) {
          this.highlightIndex = (this.highlightIndex - 1 + this.filtered.length) % this.filtered.length;
          this._updateHighlight();
        }
      } else if (e.key === 'Enter') {
        e.preventDefault();
        if (this.filtered[this.highlightIndex]) {
          this._choose(this.filtered[this.highlightIndex].value, true);
        } else if (this.filtered.length === 1) {
          this._choose(this.filtered[0].value, true);
        }
      } else if (e.key === 'Escape') {
        e.preventDefault();
        this.close();
        this.trigger.focus();
      }
    });
  }

  setOptions(options, preferredValue = null) {
    this.options = options.map((o) => this._normalizeOption(o));

    const candidate = preferredValue !== null ? preferredValue : this.value;
    const matchInList = this.options.find((o) => o.value === candidate);
    if (matchInList) {
      this.value = candidate;
      this.selectedOption = matchInList;
    } else if (candidate && this.selectedOption && this.selectedOption.value === candidate) {
      this.value = candidate;
      this.options.unshift(this.selectedOption);
    } else if (this.options.length > 0 && !this.allowEmpty) {
      this.value = this.options[0].value;
      this.selectedOption = this.options[0];
    } else {
      this.value = '';
      this.selectedOption = null;
    }

    this._renderTrigger();
    if (this.isOpen) {
      this._filter(this.searchInput.value);
    }
  }

  selectOption(opt, triggerChange = false) {
    if (!opt || opt.value === undefined || opt.value === null) return false;
    const norm = this._normalizeOption(opt);
    const changed = norm.value !== this.value;
    this.value = norm.value;
    this.selectedOption = norm;

    const existingIdx = this.options.findIndex((o) => o.value === norm.value);
    if (existingIdx >= 0) {
      this.options[existingIdx] = norm;
    } else {
      this.options.unshift(norm);
    }

    this._renderTrigger();
    if (triggerChange && changed && this.onChange) {
      this.onChange(this.value);
    }
    return true;
  }

  setValue(val, triggerChange = false) {
    const found = this.options.find((o) => o.value === val);
    if (!found) return false;
    const changed = val !== this.value;
    this.value = val;
    this.selectedOption = found;
    this._renderTrigger();
    if (triggerChange && changed && this.onChange) {
      this.onChange(this.value);
    }
    return true;
  }

  getValue() {
    return this.value;
  }

  open() {
    for (const other of allCombos) {
      if (other !== this && other.isOpen) other.close();
    }
    this.isOpen = true;
    this.container.classList.add('is-open');
    this.popover.classList.remove('hidden');
    this.trigger.setAttribute('aria-expanded', 'true');
    this.searchInput.value = '';
    this._filter('');
    setTimeout(() => this.searchInput.focus(), 0);
  }

  close() {
    this.isOpen = false;
    clearTimeout(this._searchTimer);
    this.container.classList.remove('is-open');
    this.popover.classList.add('hidden');
    this.trigger.setAttribute('aria-expanded', 'false');
  }

  _filter(rawQuery) {
    const trimmed = String(rawQuery || '').trim();
    clearTimeout(this._searchTimer);

    if (this.remoteSearch) {
      const seq = ++this._searchSeq;
      if (!trimmed && this.options.length > 0) {
        this.filtered = [...this.options];
        const selectedIdx = this.filtered.findIndex((o) => o.value === this.value);
        this.highlightIndex = selectedIdx >= 0 ? selectedIdx : this.filtered.length ? 0 : -1;
        this._renderList();
        return;
      }

      this.listEl.replaceChildren(createEl('div', 'combo-empty', 'Đang tìm kiếm trên hệ thống...'));
      this._searchTimer = setTimeout(async () => {
        try {
          const remoteList = await this.remoteSearch(trimmed);
          if (seq !== this._searchSeq || !this.isOpen) return;
          this.filtered = (remoteList || []).map((o) => this._normalizeOption(o));
          const selectedIdx = this.filtered.findIndex((o) => o.value === this.value);
          this.highlightIndex = selectedIdx >= 0 ? selectedIdx : this.filtered.length ? 0 : -1;
          this._renderList();
        } catch {
          if (seq !== this._searchSeq || !this.isOpen) return;
          this.filtered = [];
          this.listEl.replaceChildren(createEl('div', 'combo-empty', 'Không thể tải kết quả tìm kiếm.'));
        }
      }, 220);
      return;
    }

    const q = normalizeText(trimmed);
    this.filtered = q ? this.options.filter((o) => o._search.includes(q)) : [...this.options];
    const selectedIdx = this.filtered.findIndex((o) => o.value === this.value);
    this.highlightIndex = selectedIdx >= 0 ? selectedIdx : this.filtered.length ? 0 : -1;
    this._renderList();
  }

  _renderList() {
    if (!this.filtered.length) {
      this.listEl.replaceChildren(createEl('div', 'combo-empty', 'Không tìm thấy kết quả phù hợp'));
      return;
    }

    const nodes = this.filtered.map((opt, idx) => {
      const btn = createEl(
        'button',
        `combo-option${opt.value === this.value ? ' is-selected' : ''}${idx === this.highlightIndex ? ' is-highlighted' : ''}`
      );
      btn.type = 'button';
      btn.setAttribute('role', 'option');
      btn.setAttribute('aria-selected', String(opt.value === this.value));

      const top = createEl('div', 'combo-opt-top');
      top.append(createEl('span', 'combo-opt-label', opt.label));
      if (opt.badge) {
        top.append(createEl('span', `combo-opt-badge ${opt.badgeClass || ''}`.trim(), opt.badge));
      }
      btn.append(top);

      if (opt.sub) {
        btn.append(createEl('div', 'combo-opt-sub', opt.sub));
      }

      btn.addEventListener('click', () => this._choose(opt.value, true));
      return btn;
    });

    this.listEl.replaceChildren(...nodes);
  }

  _updateHighlight() {
    const btns = this.listEl.querySelectorAll('.combo-option');
    btns.forEach((b, i) => {
      const active = i === this.highlightIndex;
      b.classList.toggle('is-highlighted', active);
      if (active) b.scrollIntoView({ block: 'nearest' });
    });
  }

  _choose(val, emitChange) {
    const changed = val !== this.value;
    const picked =
      this.filtered.find((o) => o.value === val) ||
      this.options.find((o) => o.value === val) ||
      this.selectedOption;
    this.value = val;
    if (picked) {
      this.selectedOption = picked;
      if (!this.options.some((o) => o.value === picked.value)) {
        this.options.unshift(picked);
      }
    }
    this._renderTrigger();
    this.close();
    this.trigger.focus();
    if (emitChange && changed && this.onChange) {
      this.onChange(this.value);
    }
  }

  _renderTrigger() {
    const found =
      this.options.find((o) => o.value === this.value) ||
      (this.selectedOption && this.selectedOption.value === this.value ? this.selectedOption : null);
    if (!found) {
      this.triggerText.textContent = this.placeholder;
      this.triggerText.classList.add('combo-trigger-placeholder');
      return;
    }
    this.triggerText.textContent = found.triggerLabel || found.label;
    this.triggerText.classList.remove('combo-trigger-placeholder');
  }
}

window.SearchableSelect = SearchableSelect;

document.addEventListener('click', (e) => {
  for (const combo of allCombos) {
    if (combo.isOpen && !combo.container.contains(e.target)) {
      combo.close();
    }
  }
});

/* ==================== DOM REFERENCES ==================== */
const navButtons = Array.from(document.querySelectorAll('.nav-item[data-tab]'));
const tabPanels = {
  members: document.getElementById('panel-members'),
  invoices: document.getElementById('panel-invoices'),
  checkin: document.getElementById('panel-checkin'),
  pt: document.getElementById('panel-pt'),
  staff: document.getElementById('panel-staff'),
  stats: document.getElementById('panel-stats'),
  perf: document.getElementById('panel-perf'),
};

// Sidebar status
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
const memberBranchFilter = document.getElementById('memberBranchFilter');
const tierFilterSelect = document.getElementById('tierFilter');
const statusChipsWrap = document.getElementById('statusChips');
const memberCountBadge = document.getElementById('memberCountBadge');
const membersTableBody = document.getElementById('membersTableBody');
const memberPageInfo = document.getElementById('memberPageInfo');
const btnMembersPrev = document.getElementById('btnMembersPrev');
const btnMembersNext = document.getElementById('btnMembersNext');
const btnOpenAddMember = document.getElementById('btnOpenAddMember');
const btnReloadMembers = document.getElementById('btnReloadMembers');

// Member detail panel & CRUD modal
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
const btnEditMember = document.getElementById('btnEditMember');
const btnDeactivateMember = document.getElementById('btnDeactivateMember');
const memberModal = document.getElementById('memberModal');
const memberModalForm = document.getElementById('memberModalForm');
const memberModalTitle = document.getElementById('memberModalTitle');
const btnCloseMemberModal = document.getElementById('btnCloseMemberModal');
const btnCancelMemberModal = document.getElementById('btnCancelMemberModal');
const btnSaveMemberModal = document.getElementById('btnSaveMemberModal');
const mHoTen = document.getElementById('mHoTen');
const mSoDT = document.getElementById('mSoDT');
const mCCCD = document.getElementById('mCCCD');
const mNgaySinh = document.getElementById('mNgaySinh');
const mEmail = document.getElementById('mEmail');
const mGioiTinh = document.getElementById('mGioiTinh');
const mMaThe = document.getElementById('mMaThe');
const mTrangThaiField = document.getElementById('mTrangThaiField');
const mTrangThai = document.getElementById('mTrangThai');
const memberModalError = document.getElementById('memberModalError');
const memberModalErrorCode = document.getElementById('memberModalErrorCode');
const memberModalErrorMsg = document.getElementById('memberModalErrorMsg');

// Tab 2: Invoices
const btnReloadInvoices = document.getElementById('btnReloadInvoices');
const invBranchStockTag = document.getElementById('invBranchStockTag');
const invGiamGiaInput = document.getElementById('invGiamGia');
const btnPickPackage = document.getElementById('btnPickPackage');
const btnPickProduct = document.getElementById('btnPickProduct');
const chkShowStopped = document.getElementById('chkShowStopped');
const invItemLabel = document.getElementById('invItemLabel');
const invItemQtyInput = document.getElementById('invItemQty');
const btnAddCartItem = document.getElementById('btnAddCartItem');
const invSelectedItemNote = document.getElementById('invSelectedItemNote');
const cartCountBadge = document.getElementById('cartCountBadge');
const cartTableBody = document.getElementById('cartTableBody');
const cartSubtotalEl = document.getElementById('cartSubtotal');
const cartDiscountEl = document.getElementById('cartDiscount');
const cartGrandTotalEl = document.getElementById('cartGrandTotal');
const btnSubmitInvoice = document.getElementById('btnSubmitInvoice');
const btnClearCart = document.getElementById('btnClearCart');
const invoiceResultBox = document.getElementById('invoiceResultBox');
const invoiceResultTitle = document.getElementById('invoiceResultTitle');
const invoiceResultCode = document.getElementById('invoiceResultCode');
const invoiceResultMessage = document.getElementById('invoiceResultMessage');
const invoiceStatusChips = document.getElementById('invoiceStatusChips');
const invoiceSearchInput = document.getElementById('invoiceSearchInput');
const invoiceCountBadge = document.getElementById('invoiceCountBadge');
const invoicesTableBody = document.getElementById('invoicesTableBody');
const invoiceDetailEmpty = document.getElementById('invoiceDetailEmpty');
const invoiceDetailContent = document.getElementById('invoiceDetailContent');
const invDetMaHD = document.getElementById('invDetMaHD');
const invDetHoiVien = document.getElementById('invDetHoiVien');
const invDetStatus = document.getElementById('invDetStatus');
const invDetMeta = document.getElementById('invDetMeta');
const invDetItemCount = document.getElementById('invDetItemCount');
const invDetItemsList = document.getElementById('invDetItemsList');
const payInvoiceSection = document.getElementById('payInvoiceSection');
const payInvoiceForm = document.getElementById('payInvoiceForm');
const payMethodSelect = document.getElementById('payMethod');
const payAmountDisplay = document.getElementById('payAmountDisplay');
const btnPayInvoice = document.getElementById('btnPayInvoice');
const payErrorBox = document.getElementById('payErrorBox');
const payErrorTitle = document.getElementById('payErrorTitle');
const payErrorCode = document.getElementById('payErrorCode');
const payErrorMessage = document.getElementById('payErrorMessage');
const payActivationSection = document.getElementById('payActivationSection');
const payEarnedBadge = document.getElementById('payEarnedBadge');
const payMemberTier = document.getElementById('payMemberTier');
const payMemberLoyalty = document.getElementById('payMemberLoyalty');
const payMemberSpend = document.getElementById('payMemberSpend');
const payPkgCount = document.getElementById('payPkgCount');
const payActivatedPackages = document.getElementById('payActivatedPackages');
const payStockWrap = document.getElementById('payStockWrap');
const payStockList = document.getElementById('payStockList');
const btnGoCheckInAfterPay = document.getElementById('btnGoCheckInAfterPay');

// Tab 3: Check-in / Check-out
const btnReloadCheckIn = document.getElementById('btnReloadCheckIn');
const kpiInGymCount = document.getElementById('kpiInGymCount');
const kpiRecentCheckInCount = document.getElementById('kpiRecentCheckInCount');
const kpiCheckInBranchLabel = document.getElementById('kpiCheckInBranchLabel');
const activeCheckInsBody = document.getElementById('activeCheckInsBody');
const recentCheckInsBody = document.getElementById('recentCheckInsBody');
const recentCheckInBadge = document.getElementById('recentCheckInBadge');
const checkinForm = document.getElementById('checkinForm');
const cuaInput = document.getElementById('cuaKiemSoat');
const btnCheckRight = document.getElementById('btnCheckRight');
const btnCheckOut = document.getElementById('btnCheckOut');
const resultBox = document.getElementById('resultBox');
const resultTitle = document.getElementById('resultTitle');
const resultCode = document.getElementById('resultCode');
const resultMessage = document.getElementById('resultMessage');

/* ==================== MEMBER LOOKUP HELPERS (SERVER-SIDE) ==================== */
function mapInvoiceMemberOption(m) {
  return {
    value: m.MaHV,
    label: m.HoTen || m.MaHV,
    triggerLabel: m.SoDT ? `${m.HoTen} (${m.SoDT})` : `${m.HoTen || m.MaHV} (${m.MaHV})`,
    sub: `${m.MaHV}${m.SoDT ? ` · SĐT: ${m.SoDT}` : ''}${m.HangTV ? ` · Hạng ${m.HangTV}` : ''}`,
    badge: m.TrangThai === 'Đang hoạt động' ? 'Hoạt động' : m.TrangThai || '',
    badgeClass: m.TrangThai === 'Đang hoạt động' ? 'is-accent' : 'is-muted',
    searchText: `${m.MaHV} ${m.HoTen || ''} ${m.SoDT || ''} ${m.MaThe || ''}`,
  };
}

function mapCheckInMemberOption(m) {
  const pkgCount = Number(m.SoGoiHoatDong || 0);
  const hasPkgInfo = m.SoGoiHoatDong !== undefined && m.SoGoiHoatDong !== null;
  return {
    value: m.MaHV,
    label: m.HoTen || m.MaHV,
    triggerLabel: m.SoDT ? `${m.HoTen} (${m.SoDT})` : `${m.HoTen || m.MaHV} (${m.MaHV})`,
    sub: `${m.MaHV}${m.SoDT ? ` · SĐT: ${m.SoDT}` : ''}`,
    badge: hasPkgInfo ? (pkgCount > 0 ? `${pkgCount} gói` : 'Chưa có gói') : m.TrangThai || '',
    badgeClass: hasPkgInfo ? (pkgCount > 0 ? 'is-accent' : 'is-muted') : m.TrangThai === 'Đang hoạt động' ? 'is-accent' : 'is-muted',
    searchText: `${m.MaHV} ${m.HoTen || ''} ${m.SoDT || ''} ${m.MaThe || ''}`,
  };
}

async function lookupMembersFromServer(query, { includePackages = false, maHV = '', limit = 30 } = {}) {
  const params = new URLSearchParams({ limit: String(limit) });
  if (maHV) params.set('maHV', maHV);
  else if (query) params.set('q', query);
  if (includePackages) params.set('includePackages', '1');
  const { body } = await fetchJson(`/api/members/lookup?${params.toString()}`);
  return body.ok ? body.data || [] : [];
}

async function selectMemberInCombo(combo, maHV, knownMember = null, mode = 'invoice') {
  if (!maHV) return;
  const mapper = mode === 'checkin' ? mapCheckInMemberOption : mapInvoiceMemberOption;

  if (knownMember && knownMember.MaHV === maHV) {
    combo.selectOption(mapper(knownMember));
  } else if (!combo.setValue(maHV)) {
    // Khong giu nguoi cu trong khi doi server tra ve
    combo.selectOption({
      value: maHV,
      label: maHV,
      triggerLabel: `${maHV} (Đang tải...)`,
      sub: maHV,
    });
  }

  try {
    const rows = await lookupMembersFromServer('', {
      maHV,
      includePackages: mode === 'checkin',
      limit: 1,
    });
    if (rows[0]) {
      combo.selectOption(mapper(rows[0]));
    }
  } catch {
    // Giu lua chon hien tai neu mang tam loi
  }
}

/* ==================== INIT SEARCHABLE SELECTS ==================== */
const comboInvMaHV = new SearchableSelect(document.getElementById('comboInvMaHV'), {
  placeholder: 'Gõ tên hoặc SĐT để chọn hội viên...',
  searchPlaceholder: 'Gõ tên, SĐT, mã HV hoặc mã thẻ để tìm...',
  allowEmpty: true,
  remoteSearch: async (q) => {
    const rows = await lookupMembersFromServer(q, { includePackages: false, limit: 30 });
    return rows.map(mapInvoiceMemberOption);
  },
});

const comboInvMaCN = new SearchableSelect(document.getElementById('comboInvMaCN'), {
  placeholder: 'Chọn chi nhánh...',
  searchPlaceholder: 'Tìm tên hoặc mã chi nhánh...',
  onChange: (maCN) => loadInvoiceCatalog(maCN),
});

const comboInvMaNV = new SearchableSelect(document.getElementById('comboInvMaNV'), {
  placeholder: 'Chọn nhân viên...',
  searchPlaceholder: 'Tìm tên, chức vụ hoặc mã NV...',
});

const comboInvItem = new SearchableSelect(document.getElementById('comboInvItem'), {
  placeholder: 'Chọn gói dịch vụ hoặc sản phẩm...',
  searchPlaceholder: 'Tìm tên gói, sản phẩm hoặc mã...',
  onChange: () => updateSelectedItemNote(),
});

const comboCiMaHV = new SearchableSelect(document.getElementById('comboCiMaHV'), {
  placeholder: 'Gõ tên hoặc SĐT để chọn hội viên...',
  searchPlaceholder: 'Gõ tên, SĐT, mã HV hoặc mã thẻ để tìm...',
  allowEmpty: true,
  remoteSearch: async (q) => {
    const rows = await lookupMembersFromServer(q, { includePackages: true, limit: 30 });
    return rows.map(mapCheckInMemberOption);
  },
});

const comboCiMaCN = new SearchableSelect(document.getElementById('comboCiMaCN'), {
  placeholder: 'Chọn chi nhánh...',
  searchPlaceholder: 'Tìm tên hoặc mã chi nhánh...',
});

const comboActiveBranch = new SearchableSelect(document.getElementById('comboActiveBranch'), {
  placeholder: 'Tất cả chi nhánh',
  searchPlaceholder: 'Tìm chi nhánh cần lọc...',
  onChange: (val) => {
    state.checkInBranchFilter = val;
    loadActiveCheckIns();
  },
});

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

  window.dispatchEvent(new CustomEvent('fitlife:tabchange', { detail: { tab: tabName } }));
}

navButtons.forEach((btn) => {
  btn.addEventListener('click', () => switchTab(btn.dataset.tab));
});

/* ==================== SYSTEM STATUS ==================== */
async function loadHealth() {
  dbStatusDot.className = 'status-dot is-pending';
  dbStatusLabel.textContent = 'Đang kiểm tra...';
  try {
    const { body } = await fetchJson('/api/health');
    if (body.ok) {
      dbStatusDot.className = 'status-dot is-ok';
      dbStatusLabel.textContent = 'Hệ thống sẵn sàng';
      dbMetaText.textContent = `${body.data.SoChiNhanh} chi nhánh · ${body.data.SoHoiVien} hội viên`;
    } else {
      dbStatusDot.className = 'status-dot is-err';
      dbStatusLabel.textContent = 'Mất kết nối dữ liệu';
      dbMetaText.textContent = 'Vui lòng kiểm tra lại dịch vụ hệ thống';
    }
  } catch {
    dbStatusDot.className = 'status-dot is-err';
    dbStatusLabel.textContent = 'Mất kết nối máy chủ';
    dbMetaText.textContent = 'Không thể liên lạc tới máy chủ';
  }
}

/* ==================== TAB 1: MEMBERS ==================== */
function populateFilterControls(filters) {
  if (state.filtersInitialized) return;
  state.filtersInitialized = true;

  const chips = [createStatusChip('', 'Tất cả trạng thái', true)];
  for (const st of filters.trangThaiList || []) {
    chips.push(createStatusChip(st, st, false));
  }
  statusChipsWrap.replaceChildren(...chips);

  const opts = [createEl('option', '', 'Tất cả hạng TV')];
  opts[0].value = '';
  for (const tier of filters.hangTVList || []) {
    const opt = createEl('option', '', `Hạng ${tier}`);
    opt.value = tier;
    opts.push(opt);
  }
  tierFilterSelect.replaceChildren(...opts);

  if (memberBranchFilter && Array.isArray(filters.branches)) {
    const bOpts = [createEl('option', '', 'Tất cả chi nhánh')];
    bOpts[0].value = '';
    for (const b of filters.branches) {
      const opt = createEl('option', '', b.TenCN);
      opt.value = b.MaCN;
      bOpts.push(opt);
    }
    memberBranchFilter.replaceChildren(...bOpts);
  }
}

function createStatusChip(value, label, isActive) {
  const btn = createEl('button', `chip${isActive ? ' is-active' : ''}`, label);
  btn.type = 'button';
  btn.dataset.status = value;
  btn.addEventListener('click', () => {
    state.statusFilter = value;
    state.memberPage = 1;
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
  memberCountBadge.textContent = `Hiển thị ${members.length} / ${numFmt.format(state.memberTotal)} hội viên`;
  if (memberPageInfo) {
    memberPageInfo.textContent = `Trang ${state.memberPage} / ${state.memberTotalPages} · Tổng ${numFmt.format(state.memberTotal)} hội viên`;
  }
  if (btnMembersPrev) btnMembersPrev.disabled = state.memberPage <= 1;
  if (btnMembersNext) btnMembersNext.disabled = state.memberPage >= state.memberTotalPages;

  if (!members.length) {
    const tr = document.createElement('tr');
    const td = createEl('td', 'table-state');
    td.colSpan = 7;

    const box = createEl('div', 'empty-state-box');
    box.append(
      createEl('strong', '', 'Không tìm thấy hội viên phù hợp'),
      createEl('p', '', 'Thử tìm theo tên khác, số điện thoại hoặc xóa bộ lọc đang chọn.')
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
    tdCode.append(createEl('span', 'code-chip', m.MaHV));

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
  state.branchFilter = '';
  state.memberPage = 1;
  memberSearchInput.value = '';
  btnClearSearch.classList.add('hidden');
  tierFilterSelect.value = '';
  if (memberBranchFilter) memberBranchFilter.value = '';
  for (const c of statusChipsWrap.querySelectorAll('.chip')) {
    c.classList.toggle('is-active', c.dataset.status === '');
  }
  loadMembers();
}

async function loadMembers() {
  const params = new URLSearchParams();
  if (state.searchQuery) params.set('q', state.searchQuery);
  if (state.statusFilter) params.set('trangThai', state.statusFilter);
  if (state.tierFilter) params.set('hang', state.tierFilter);
  if (state.branchFilter) params.set('maCN', state.branchFilter);
  params.set('page', String(state.memberPage));
  params.set('pageSize', String(state.memberPageSize));

  try {
    const { body } = await fetchJson(`/api/members?${params.toString()}`);
    if (!body.ok) {
      const tr = document.createElement('tr');
      const td = createEl('td', 'table-state', body.error?.message || 'Lỗi tải dữ liệu hội viên.');
      td.colSpan = 7;
      tr.append(td);
      membersTableBody.replaceChildren(tr);
      return;
    }

    state.members = body.data.items || body.data.members || [];
    state.memberTotal = Number(body.data.total ?? state.members.length);
    state.memberPage = Number(body.data.page || 1);
    state.memberTotalPages = Number(body.data.totalPages || 1);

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
    const td = createEl('td', 'table-state', `Không thể tải dữ liệu: ${err.message}`);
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
    state.selectedMemberData = body.data.member;
    renderMemberDetail(body.data);
    if (scrollIntoView) {
      memberDetailContent.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    }
  } catch {
    // Bo qua loi tam thoi
  }
}

function openMemberModal(mode) {
  state.memberModalMode = mode;
  memberModalError.classList.add('hidden');

  if (mode === 'create') {
    memberModalTitle.textContent = 'Thêm hội viên mới';
    btnSaveMemberModal.textContent = 'Thêm hội viên';
    mHoTen.value = '';
    mSoDT.value = '';
    mCCCD.value = '';
    mNgaySinh.value = '1998-01-01';
    mEmail.value = '';
    mGioiTinh.value = '';
    mMaThe.value = '';
    mMaThe.placeholder = 'Tự động cấp khi để trống';
    mTrangThaiField.classList.add('hidden');
  } else {
    const m = state.selectedMemberData;
    if (!m) return;
    memberModalTitle.textContent = `Cập nhật hồ sơ — ${m.MaHV}`;
    btnSaveMemberModal.textContent = 'Lưu thay đổi';
    mHoTen.value = m.HoTen || '';
    mSoDT.value = m.SoDT || '';
    mCCCD.value = m.CCCD || '';
    mNgaySinh.value = m.NgaySinh ? new Date(m.NgaySinh).toISOString().slice(0, 10) : '';
    mEmail.value = m.Email || '';
    mGioiTinh.value = m.GioiTinh || '';
    mMaThe.value = m.MaThe || '';
    mMaThe.placeholder = 'Mã thẻ thành viên';
    mTrangThai.value = m.TrangThai || 'Đang hoạt động';
    mTrangThaiField.classList.remove('hidden');
  }

  memberModal.showModal();
  mHoTen.focus();
}

function closeMemberModal() {
  if (memberModal.open) memberModal.close();
}

if (btnOpenAddMember) {
  btnOpenAddMember.addEventListener('click', () => openMemberModal('create'));
}
if (btnEditMember) {
  btnEditMember.addEventListener('click', () => openMemberModal('edit'));
}
if (btnCloseMemberModal) btnCloseMemberModal.addEventListener('click', closeMemberModal);
if (btnCancelMemberModal) btnCancelMemberModal.addEventListener('click', closeMemberModal);

if (memberModalForm) {
  memberModalForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    memberModalError.classList.add('hidden');
    btnSaveMemberModal.disabled = true;

    const payload = {
      hoTen: mHoTen.value.trim(),
      soDT: mSoDT.value.trim(),
      cccd: mCCCD.value.trim(),
      ngaySinh: mNgaySinh.value.trim(),
      email: mEmail.value.trim(),
      gioiTinh: mGioiTinh.value,
      maThe: mMaThe.value.trim(),
    };

    const isEdit = state.memberModalMode === 'edit' && state.selectedMaHV;
    if (isEdit) {
      payload.trangThai = mTrangThai.value;
    }

    try {
      const url = isEdit ? `/api/members/${encodeURIComponent(state.selectedMaHV)}` : '/api/members';
      const { body } = await fetchJson(url, {
        method: isEdit ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });

      if (!body.ok) {
        const errCode = body.error?.sqlErrorNumber;
        memberModalError.classList.remove('hidden');
        memberModalErrorCode.textContent = errCode ? `Mã ${errCode}` : '';
        memberModalErrorCode.classList.toggle('hidden', !errCode);
        memberModalErrorMsg.textContent = body.error?.message || 'Không thể lưu hồ sơ hội viên.';
        return;
      }

      const savedMaHV = body.data?.MaHV || state.selectedMaHV;
      closeMemberModal();
      state.selectedMaHV = savedMaHV;
      await Promise.all([loadMembers(), loadInvoiceCatalog(comboInvMaCN.getValue()), loadCheckInMeta()]);
      if (savedMaHV) await selectMember(savedMaHV, false);
    } catch (err) {
      memberModalError.classList.remove('hidden');
      memberModalErrorCode.classList.add('hidden');
      memberModalErrorMsg.textContent = err.message;
    } finally {
      btnSaveMemberModal.disabled = false;
    }
  });
}

if (btnDeactivateMember) {
  btnDeactivateMember.addEventListener('click', async () => {
    const m = state.selectedMemberData;
    if (!m) return;
    const confirmed = window.confirm(
      `Xác nhận chuyển hội viên ${m.HoTen} (${m.MaHV}) sang trạng thái Ngưng hoạt động?\nLịch sử hóa đơn, gói tập và check-in vẫn được giữ nguyên.`
    );
    if (!confirmed) return;

    btnDeactivateMember.disabled = true;
    try {
      const { body } = await fetchJson(`/api/members/${encodeURIComponent(m.MaHV)}`, {
        method: 'DELETE',
      });
      if (!body.ok) {
        window.alert(body.error?.message || 'Không thể ngưng hoạt động hội viên.');
        return;
      }
      await Promise.all([loadMembers(), loadInvoiceCatalog(comboInvMaCN.getValue()), loadCheckInMeta()]);
      await selectMember(m.MaHV, false);
    } catch (err) {
      window.alert(`Lỗi kết nối: ${err.message}`);
    } finally {
      btnDeactivateMember.disabled = false;
    }
  });
}

if (memberBranchFilter) {
  memberBranchFilter.addEventListener('change', () => {
    state.branchFilter = memberBranchFilter.value;
    state.memberPage = 1;
    loadMembers();
  });
}

if (btnMembersPrev) {
  btnMembersPrev.addEventListener('click', () => {
    if (state.memberPage > 1) {
      state.memberPage -= 1;
      loadMembers();
    }
  });
}

if (btnMembersNext) {
  btnMembersNext.addEventListener('click', () => {
    if (state.memberPage < state.memberTotalPages) {
      state.memberPage += 1;
      loadMembers();
    }
  });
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
  if (btnDeactivateMember) {
    btnDeactivateMember.classList.toggle('hidden', member.TrangThai === 'Ngưng hoạt động');
  }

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

  detailPkgCount.textContent = String(packages.length);
  if (!packages.length) {
    detailPackagesList.replaceChildren(
      createEl('p', 'empty-note', 'Chưa có gói dịch vụ nào đang hoạt động.')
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
        const ptText =
          p.SoBuoiConLai !== null && p.SoBuoiConLai !== undefined
            ? ` · Còn ${p.SoBuoiConLai} buổi PT`
            : '';
        const sub = createEl(
          'div',
          'mini-card-sub',
          `Hiệu lực: ${formatDate(p.NgayBD)} → ${formatDate(p.NgayHetHan)}${ptText}`
        );
        card.append(top, sub);
        return card;
      })
    );
  }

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

let searchTimer = null;
memberSearchInput.addEventListener('input', () => {
  const val = memberSearchInput.value.trim();
  btnClearSearch.classList.toggle('hidden', val.length === 0);
  clearTimeout(searchTimer);
  searchTimer = setTimeout(() => {
    state.searchQuery = val;
    state.memberPage = 1;
    loadMembers();
  }, 240);
});

btnClearSearch.addEventListener('click', () => {
  memberSearchInput.value = '';
  btnClearSearch.classList.add('hidden');
  state.searchQuery = '';
  state.memberPage = 1;
  loadMembers();
  memberSearchInput.focus();
});

tierFilterSelect.addEventListener('change', () => {
  state.tierFilter = tierFilterSelect.value;
  state.memberPage = 1;
  loadMembers();
});

btnReloadMembers.addEventListener('click', loadMembers);

btnQuickCheckIn.addEventListener('click', () => {
  if (state.selectedMaHV) {
    selectMemberInCombo(comboCiMaHV, state.selectedMaHV, state.selectedMemberData, 'checkin');
  }
  switchTab('checkin');
});

btnQuickInvoice.addEventListener('click', () => {
  if (state.selectedMaHV) {
    selectMemberInCombo(comboInvMaHV, state.selectedMaHV, state.selectedMemberData, 'invoice');
  }
  switchTab('invoices');
});

/* ==================== TAB 2: INVOICES ==================== */
function showInvoiceResult({ ok, title, codeText, message }) {
  invoiceResultBox.classList.remove('hidden', 'ok', 'error');
  invoiceResultBox.classList.add(ok ? 'ok' : 'error');
  invoiceResultTitle.textContent = title;
  invoiceResultCode.textContent = codeText || '';
  invoiceResultCode.classList.toggle('hidden', !codeText);
  invoiceResultMessage.textContent = message;
}

async function loadInvoiceCatalog(requestedMaCN = '') {
  const prevMaHV = comboInvMaHV.getValue() || '';
  const prevMaNV = comboInvMaNV.getValue() || '';
  const query = requestedMaCN ? `?maCN=${encodeURIComponent(requestedMaCN)}` : '';

  try {
    const { body } = await fetchJson(`/api/invoices/catalog${query}`);
    if (!body.ok) return;

    state.catalog = body.data;
    const activeBranch = state.catalog.branches.find((b) => b.MaCN === state.catalog.activeMaCN);
    invBranchStockTag.textContent = activeBranch ? activeBranch.TenCN : state.catalog.activeMaCN;

    comboInvMaCN.setOptions(
      state.catalog.branches.map((b) => ({
        value: b.MaCN,
        label: b.TenCN,
        triggerLabel: b.TenCN,
        sub: `${b.MaCN} · ${b.TrangThai}`,
        badge: b.TrangThai === 'Đang hoạt động' ? 'Hoạt động' : b.TrangThai,
        badgeClass: b.TrangThai === 'Đang hoạt động' ? 'is-accent' : 'is-muted',
        searchText: `${b.MaCN} ${b.TenCN}`,
      })),
      state.catalog.activeMaCN
    );

    comboInvMaHV.setOptions(
      state.catalog.members.map(mapInvoiceMemberOption),
      prevMaHV
    );

    comboInvMaNV.setOptions(
      state.catalog.staff.map((nv) => ({
        value: nv.MaNV,
        label: nv.HoTen,
        triggerLabel: `${nv.HoTen} (${nv.ChucVu})`,
        sub: `${nv.MaNV} · ${nv.ChucVu}`,
        badge: nv.ThuocChiNhanhDangChon ? 'Tại chi nhánh này' : nv.MaCNHienTai || '',
        badgeClass: nv.ThuocChiNhanhDangChon ? 'is-accent' : 'is-muted',
        searchText: `${nv.MaNV} ${nv.HoTen} ${nv.ChucVu}`,
      })),
      prevMaNV
    );

    for (const row of state.cart) {
      if (row.kind === 'product') {
        const prod = state.catalog.products.find((p) => p.MaSP === row.code);
        if (prod) row.stock = prod.SoLuongTon;
      }
    }

    renderItemPickerOptions();
    renderCart();
  } catch {
    // Bo qua loi tam thoi
  }
}

function getVisiblePickerItems() {
  const list = state.pickerKind === 'package' ? state.catalog.packages : state.catalog.products;
  if (state.showStoppedItems) return list;
  return list.filter((it) => it.TrangThaiKD === 'Đang kinh doanh');
}

function renderItemPickerOptions() {
  const isPkg = state.pickerKind === 'package';
  const activeBranch = state.catalog.branches.find((b) => b.MaCN === state.catalog.activeMaCN);
  const branchName = activeBranch ? activeBranch.TenCN : state.catalog.activeMaCN;
  invItemLabel.textContent = isPkg ? 'Chọn gói dịch vụ' : `Chọn sản phẩm (Kho ${branchName})`;

  const items = getVisiblePickerItems();
  const options = items.map((it) => {
    if (isPkg) {
      const ptPart = it.SoBuoiPT ? ` · ${it.SoBuoiPT} buổi PT` : '';
      return {
        value: it.MaGoi,
        label: it.TenGoi,
        triggerLabel: `${it.TenGoi} — ${formatVnd(it.GiaTien)}`,
        sub: `${it.LoaiGoi} · ${it.ThoiHan} ngày${ptPart} · ${it.TrangThaiKD}`,
        badge: formatVnd(it.GiaTien),
        badgeClass: it.TrangThaiKD === 'Đang kinh doanh' ? '' : 'is-muted',
        searchText: `${it.MaGoi} ${it.TenGoi} ${it.LoaiGoi}`,
      };
    }
    return {
      value: it.MaSP,
      label: it.TenSP,
      triggerLabel: `${it.TenSP} — ${formatVnd(it.GiaBan)}`,
      sub: `${it.LoaiSP} · Tồn kho: ${it.SoLuongTon} · ${it.TrangThaiKD}`,
      badge: formatVnd(it.GiaBan),
      badgeClass: it.SoLuongTon > 0 ? 'is-accent' : 'is-muted',
      searchText: `${it.MaSP} ${it.TenSP} ${it.LoaiSP}`,
    };
  });

  comboInvItem.setOptions(options);
  updateSelectedItemNote();
}

function updateSelectedItemNote() {
  const code = comboInvItem.getValue();
  if (!code) {
    invSelectedItemNote.textContent = 'Chọn gói dịch vụ hoặc sản phẩm rồi bấm Thêm vào giỏ.';
    return;
  }

  if (state.pickerKind === 'package') {
    const pkg = state.catalog.packages.find((p) => p.MaGoi === code);
    if (!pkg) return;
    const ptPart = pkg.SoBuoiPT ? ` · Gồm ${pkg.SoBuoiPT} buổi PT 1-1` : '';
    invSelectedItemNote.textContent = `Gói ${pkg.LoaiGoi} · Thời hạn ${pkg.ThoiHan} ngày${ptPart} · ${pkg.TrangThaiKD}`;
  } else {
    const sp = state.catalog.products.find((p) => p.MaSP === code);
    if (!sp) return;
    invSelectedItemNote.textContent = `Loại: ${sp.LoaiSP} · Tồn kho hiện tại: ${sp.SoLuongTon} · ${sp.TrangThaiKD}`;
  }
}

function addSelectedItemToCart() {
  const code = comboInvItem.getValue();
  const qty = Number.parseInt(invItemQtyInput.value, 10);
  if (!code) return;
  if (!Number.isFinite(qty) || qty <= 0) {
    showInvoiceResult({
      ok: false,
      title: 'Không thể thêm vào giỏ',
      codeText: '',
      message: 'Số lượng phải là số nguyên lớn hơn 0.',
    });
    return;
  }

  const existing = state.cart.find((c) => c.kind === state.pickerKind && c.code === code);
  if (existing) {
    existing.qty += qty;
  } else if (state.pickerKind === 'package') {
    const pkg = state.catalog.packages.find((p) => p.MaGoi === code);
    if (!pkg) return;
    state.cart.push({
      kind: 'package',
      code: pkg.MaGoi,
      name: pkg.TenGoi,
      sub: `${pkg.LoaiGoi} · ${pkg.ThoiHan} ngày`,
      unitPrice: Number(pkg.GiaTien || 0),
      qty,
      stock: null,
    });
  } else {
    const sp = state.catalog.products.find((p) => p.MaSP === code);
    if (!sp) return;
    state.cart.push({
      kind: 'product',
      code: sp.MaSP,
      name: sp.TenSP,
      sub: `${sp.LoaiSP} · Tồn kho: ${sp.SoLuongTon}`,
      unitPrice: Number(sp.GiaBan || 0),
      qty,
      stock: sp.SoLuongTon,
    });
  }

  invItemQtyInput.value = '1';
  renderCart();
}

function renderCart() {
  cartCountBadge.textContent = `${state.cart.length} mục`;

  if (!state.cart.length) {
    const tr = document.createElement('tr');
    const td = createEl(
      'td',
      'table-state',
      'Chưa có mặt hàng nào trong giỏ. Chọn gói tập hoặc sản phẩm bên trái để thêm.'
    );
    td.colSpan = 5;
    tr.append(td);
    cartTableBody.replaceChildren(tr);
  } else {
    const rows = state.cart.map((item, idx) => {
      const tr = document.createElement('tr');

      const tdItem = document.createElement('td');
      const topLine = createEl('div', 'member-name-cell');
      topLine.append(
        createEl('span', item.kind === 'package' ? 'tier-badge tier-gold' : 'tier-badge tier-platinum', item.kind === 'package' ? 'Gói' : 'SP'),
        document.createTextNode(` ${item.name}`)
      );
      const stockWarn =
        item.kind === 'product' && item.stock !== null && item.qty > item.stock
          ? ` · Vượt tồn kho hiện tại (còn ${item.stock})`
          : '';
      tdItem.append(topLine, createEl('div', 'member-sub-cell', `${item.sub}${stockWarn}`));

      const tdPrice = createEl('td', 'num', formatVnd(item.unitPrice));

      const tdQty = createEl('td', 'num');
      const ctrl = createEl('div', 'qty-control');
      const btnDec = createEl('button', 'qty-btn', '-');
      btnDec.type = 'button';
      btnDec.setAttribute('aria-label', 'Giảm số lượng');
      btnDec.addEventListener('click', () => {
        if (item.qty > 1) item.qty -= 1;
        else state.cart.splice(idx, 1);
        renderCart();
      });

      const valSpan = createEl('span', 'qty-val', String(item.qty));

      const btnInc = createEl('button', 'qty-btn', '+');
      btnInc.type = 'button';
      btnInc.setAttribute('aria-label', 'Tăng số lượng');
      btnInc.addEventListener('click', () => {
        item.qty += 1;
        renderCart();
      });
      ctrl.append(btnDec, valSpan, btnInc);
      tdQty.append(ctrl);

      const tdLineTotal = createEl('td', 'num', formatVnd(item.unitPrice * item.qty));

      const tdRemove = document.createElement('td');
      const btnDel = createEl('button', 'btn-remove-row');
      btnDel.type = 'button';
      btnDel.setAttribute('aria-label', `Xóa ${item.name}`);
      btnDel.innerHTML =
        '<svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>';
      btnDel.addEventListener('click', () => {
        state.cart.splice(idx, 1);
        renderCart();
      });
      tdRemove.append(btnDel);

      tr.append(tdItem, tdPrice, tdQty, tdLineTotal, tdRemove);
      return tr;
    });

    cartTableBody.replaceChildren(...rows);
  }

  updateCartTotals();
}

function updateCartTotals() {
  const subtotal = state.cart.reduce((sum, item) => sum + item.unitPrice * item.qty, 0);
  const discount = Number(invGiamGiaInput.value || 0);
  const safeDiscount = Number.isFinite(discount) ? discount : 0;
  const grandTotal = subtotal - safeDiscount;

  cartSubtotalEl.textContent = formatVnd(subtotal);
  cartDiscountEl.textContent = formatVnd(safeDiscount);
  cartGrandTotalEl.textContent = formatVnd(grandTotal);
}

async function submitInvoice() {
  if (!comboInvMaHV.getValue()) {
    showInvoiceResult({
      ok: false,
      title: 'Chưa chọn hội viên',
      codeText: '',
      message: 'Vui lòng chọn hội viên cần lập hóa đơn trước khi xác nhận.',
    });
    return;
  }

  const payload = {
    maHV: comboInvMaHV.getValue(),
    maNV: comboInvMaNV.getValue(),
    maCN: comboInvMaCN.getValue(),
    giamGia: Number(invGiamGiaInput.value || 0),
    items: state.cart.map((c) =>
      c.kind === 'package'
        ? { maGoi: c.code, soLuong: c.qty }
        : { maSP: c.code, soLuong: c.qty }
    ),
  };

  try {
    const { body } = await fetchJson('/api/invoices', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });

    if (body.ok) {
      showInvoiceResult({
        ok: true,
        title: `Đã lập hóa đơn ${body.data.MaHD}`,
        codeText: 'Chờ thanh toán',
        message: `Hóa đơn gồm ${body.data.SoDong} mục · Tổng thanh toán: ${formatVnd(body.data.TongTien)}. Chọn hóa đơn ở danh sách bên dưới để thanh toán.`,
      });

      state.cart = [];
      invGiamGiaInput.value = '0';
      renderCart();

      await loadInvoices();
      if (body.data?.MaHD) {
        selectInvoice(body.data.MaHD);
      }
      loadMembers();
      return;
    }

    const errCode = body.error?.sqlErrorNumber;
    showInvoiceResult({
      ok: false,
      title: 'Không thể lập hóa đơn',
      codeText: errCode ? `Mã ${errCode}` : '',
      message: body.error?.message || 'Vui lòng kiểm tra lại thông tin hóa đơn.',
    });
  } catch (err) {
    showInvoiceResult({
      ok: false,
      title: 'Lỗi kết nối',
      codeText: '',
      message: err.message,
    });
  }
}

async function loadInvoices() {
  const params = new URLSearchParams();
  if (state.invoiceStatusFilter) params.set('trangThai', state.invoiceStatusFilter);
  if (state.invoiceSearchQuery) params.set('q', state.invoiceSearchQuery);

  try {
    const { body } = await fetchJson(`/api/invoices?${params.toString()}`);
    if (!body.ok) return;

    state.invoices = body.data || [];
    renderInvoicesTable(state.invoices);

    if (state.selectedMaHD && state.invoices.some((i) => i.MaHD === state.selectedMaHD)) {
      selectInvoice(state.selectedMaHD);
    }
  } catch {
    // Bo qua loi tam thoi
  }
}

function renderInvoicesTable(invoices) {
  invoiceCountBadge.textContent = `${invoices.length} hóa đơn`;

  if (!invoices.length) {
    const tr = document.createElement('tr');
    const td = createEl('td', 'table-state', 'Chưa có hóa đơn nào phù hợp. Hãy lập hóa đơn mới ở khung phía trên.');
    td.colSpan = 7;
    tr.append(td);
    invoicesTableBody.replaceChildren(tr);
    return;
  }

  const rows = invoices.map((inv) => {
    const tr = document.createElement('tr');
    tr.className = `member-row${state.selectedMaHD === inv.MaHD ? ' is-selected' : ''}`;
    tr.tabIndex = 0;
    tr.dataset.mahd = inv.MaHD;

    const tdCode = document.createElement('td');
    tdCode.append(createEl('span', 'code-chip', inv.MaHD));

    const tdMember = document.createElement('td');
    tdMember.append(
      createEl('div', 'member-name-cell', inv.HoTenHoiVien || inv.MaHV),
      createEl('div', 'member-sub-cell', inv.MaHV)
    );

    const tdBranch = createEl('td', '', inv.TenCN || inv.MaCN);
    const tdDate = createEl('td', '', formatDateTime(inv.NgayLap));
    const tdLines = createEl('td', 'num', String(inv.SoDong || 0));
    const tdTotal = createEl('td', 'num', formatVnd(inv.TongTien));

    const tdStatus = document.createElement('td');
    tdStatus.append(createEl('span', statusBadgeClass(inv.TrangThai), inv.TrangThai));

    tr.append(tdCode, tdMember, tdBranch, tdDate, tdLines, tdTotal, tdStatus);

    const onSelect = () => selectInvoice(inv.MaHD);
    tr.addEventListener('click', onSelect);
    tr.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        onSelect();
      }
    });
    return tr;
  });

  invoicesTableBody.replaceChildren(...rows);
}

async function selectInvoice(maHD, recentPayContext = null) {
  state.selectedMaHD = maHD;
  for (const row of invoicesTableBody.querySelectorAll('.member-row')) {
    row.classList.toggle('is-selected', row.dataset.mahd === maHD);
  }

  try {
    const { body } = await fetchJson(`/api/invoices/${encodeURIComponent(maHD)}`);
    if (!body.ok) return;
    state.selectedInvoiceData = body.data;
    renderInvoiceDetail(body.data, recentPayContext);
  } catch {
    // Bo qua loi tam thoi
  }
}

function renderActivationSummary({
  member,
  activatedPackages = [],
  payment = null,
  stockAfter = [],
  previousHangTV = null,
  tierChanged = false,
}) {
  payActivationSection.classList.remove('hidden');

  if (tierChanged && previousHangTV && member?.HangTV) {
    payEarnedBadge.textContent = `Lên hạng ${previousHangTV} → ${member.HangTV}${payment?.SoDiem ? ` · +${numFmt.format(Number(payment.SoDiem))} điểm` : ''}`;
    payEarnedBadge.classList.remove('hidden');
  } else if (payment && Number(payment.SoDiem || 0) > 0) {
    payEarnedBadge.textContent = `+${numFmt.format(Number(payment.SoDiem))} điểm Loyalty`;
    payEarnedBadge.classList.remove('hidden');
  } else if (payment) {
    payEarnedBadge.textContent = 'Đã thanh toán';
    payEarnedBadge.classList.remove('hidden');
  } else {
    payEarnedBadge.classList.add('hidden');
  }

  if (payMemberTier) {
    payMemberTier.textContent =
      tierChanged && previousHangTV && member?.HangTV
        ? `${previousHangTV} → ${member.HangTV}`
        : member?.HangTV || '—';
  }
  payMemberLoyalty.textContent = `${numFmt.format(Number(member?.DiemLoyalty || 0))} điểm`;
  payMemberSpend.textContent = formatVnd(member?.ChiTieuNam || 0);

  payPkgCount.textContent = String(activatedPackages.length);
  if (!activatedPackages.length) {
    payActivatedPackages.replaceChildren(
      createEl('p', 'empty-note', 'Hóa đơn này chỉ gồm sản phẩm, không có gói dịch vụ.')
    );
  } else {
    payActivatedPackages.replaceChildren(
      ...activatedPackages.map((p) => {
        const card = createEl('div', 'mini-card');
        const top = createEl('div', 'mini-card-top');
        top.append(
          createEl('span', '', `${p.TenGoi} (${p.LoaiGoi})`),
          createEl('span', statusBadgeClass(p.TrangThai), p.TrangThai)
        );
        const ptInfo =
          p.SoBuoiConLai !== null && p.SoBuoiConLai !== undefined
            ? ` · ${p.SoBuoiConLai} buổi PT`
            : '';
        const dateLine = createEl(
          'div',
          'pkg-date-highlight',
          `${formatDate(p.NgayBD)} → ${formatDate(p.NgayHetHan)} (${p.ThoiHan} ngày${ptInfo})`
        );
        const sub = createEl('div', 'mini-card-sub', `Giá gói: ${formatVnd(p.GiaBan)}`);
        card.append(top, dateLine, sub);
        return card;
      })
    );
  }

  if (stockAfter && stockAfter.length) {
    payStockWrap.classList.remove('hidden');
    payStockList.replaceChildren(
      ...stockAfter.map((st) => {
        const card = createEl('div', 'mini-card');
        const top = createEl('div', 'mini-card-top');
        top.append(
          createEl('span', '', st.TenSP),
          createEl('span', 'text-primary', `Đã bán ${st.SoLuongDaTru} · Còn ${st.SoLuongTonHienTai}`)
        );
        card.append(top);
        return card;
      })
    );
  } else {
    payStockWrap.classList.add('hidden');
    payStockList.replaceChildren();
  }
}

function renderInvoiceDetail({ invoice, items, activatedPackages = [], member = null }, recentPayContext = null) {
  invoiceDetailEmpty.classList.add('hidden');
  invoiceDetailContent.classList.remove('hidden');
  payErrorBox.classList.add('hidden');

  invDetMaHD.textContent = invoice.MaHD;
  invDetHoiVien.textContent = invoice.HoTenHoiVien || invoice.MaHV;
  invDetStatus.className = statusBadgeClass(invoice.TrangThai);
  invDetStatus.textContent = invoice.TrangThai;

  const metaFields = [
    ['Chi nhánh', invoice.TenCN || invoice.MaCN],
    ['Nhân viên lập', invoice.HoTenNhanVien || invoice.MaNV],
    ['Ngày lập', formatDateTime(invoice.NgayLap)],
    ['Giảm giá', formatVnd(invoice.GiamGia)],
    ['Tổng tiền', formatVnd(invoice.TongTien)],
    ['Hình thức TT', invoice.HinhThucTT || 'Chưa thanh toán'],
  ];

  invDetMeta.replaceChildren(
    ...metaFields.map(([label, val]) => {
      const wrap = createEl('div', 'profile-item');
      wrap.append(createEl('dt', '', label), createEl('dd', '', val));
      return wrap;
    })
  );

  invDetItemCount.textContent = String(items.length);
  invDetItemsList.replaceChildren(
    ...items.map((it) => {
      const card = createEl('div', 'mini-card');
      const top = createEl('div', 'mini-card-top');
      top.append(
        createEl('span', '', it.TenMuc || it.MaGoi || it.MaSP),
        createEl('span', 'text-primary', formatVnd(it.ThanhTien))
      );
      const extra = it.ThoiHan ? ` · ${it.ThoiHan} ngày` : '';
      const sub = createEl(
        'div',
        'mini-card-sub',
        `${it.LoaiMuc}${extra} · SL ${it.SoLuong} × ${formatVnd(it.DonGia)}`
      );
      card.append(top, sub);
      return card;
    })
  );

  if (invoice.TrangThai === 'Chờ thanh toán') {
    payInvoiceSection.classList.remove('hidden');
    payActivationSection.classList.add('hidden');
    if (payAmountDisplay) {
      payAmountDisplay.textContent = formatVnd(invoice.TongTien);
    }
  } else if (invoice.TrangThai === 'Đã thanh toán') {
    payInvoiceSection.classList.add('hidden');
    renderActivationSummary({
      member: recentPayContext?.member || member,
      activatedPackages: recentPayContext?.activatedPackages || activatedPackages,
      payment: recentPayContext?.payment || null,
      stockAfter: recentPayContext?.stockAfter || [],
      previousHangTV: recentPayContext?.previousHangTV || null,
      tierChanged: Boolean(recentPayContext?.tierChanged),
    });
  } else {
    payInvoiceSection.classList.add('hidden');
    payActivationSection.classList.add('hidden');
  }
}

payInvoiceForm.addEventListener('submit', async (e) => {
  e.preventDefault();
  const maHD = state.selectedMaHD;
  if (!maHD) return;

  payErrorBox.classList.add('hidden');
  btnPayInvoice.disabled = true;

  try {
    const tongTien = state.selectedInvoiceData?.invoice?.TongTien;
    const { body } = await fetchJson(`/api/invoices/${encodeURIComponent(maHD)}/pay`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        hinhThucTT: payMethodSelect.value,
        soTienNhan: tongTien !== undefined && tongTien !== null ? Number(tongTien) : null,
      }),
    });

    if (!body.ok) {
      const errCode = body.error?.sqlErrorNumber;
      payErrorBox.classList.remove('hidden');
      payErrorTitle.textContent = 'Thanh toán không thành công';
      payErrorCode.textContent = errCode ? `Mã ${errCode}` : '';
      payErrorCode.classList.toggle('hidden', !errCode);
      payErrorMessage.textContent = body.error?.message || 'Vui lòng kiểm tra lại thông tin thanh toán.';
      return;
    }

    const payContext = body.data;
    await Promise.all([
      loadInvoices(),
      loadInvoiceCatalog(comboInvMaCN.getValue()),
      loadMembers(),
      loadCheckInMeta(),
    ]);
    await selectInvoice(maHD, payContext);
  } catch (err) {
    payErrorBox.classList.remove('hidden');
    payErrorTitle.textContent = 'Lỗi kết nối';
    payErrorCode.classList.add('hidden');
    payErrorMessage.textContent = err.message;
  } finally {
    btnPayInvoice.disabled = false;
  }
});

btnGoCheckInAfterPay.addEventListener('click', () => {
  const inv = state.selectedInvoiceData?.invoice;
  const mem = state.selectedInvoiceData?.member;
  if (inv?.MaHV) selectMemberInCombo(comboCiMaHV, inv.MaHV, mem, 'checkin');
  if (inv?.MaCN) comboCiMaCN.setValue(inv.MaCN);
  switchTab('checkin');
});

btnPickPackage.addEventListener('click', () => {
  state.pickerKind = 'package';
  btnPickPackage.classList.add('is-active');
  btnPickProduct.classList.remove('is-active');
  renderItemPickerOptions();
});

btnPickProduct.addEventListener('click', () => {
  state.pickerKind = 'product';
  btnPickProduct.classList.add('is-active');
  btnPickPackage.classList.remove('is-active');
  renderItemPickerOptions();
});

chkShowStopped.addEventListener('change', () => {
  state.showStoppedItems = chkShowStopped.checked;
  renderItemPickerOptions();
});

invGiamGiaInput.addEventListener('input', updateCartTotals);
btnAddCartItem.addEventListener('click', addSelectedItemToCart);
btnSubmitInvoice.addEventListener('click', submitInvoice);
btnClearCart.addEventListener('click', () => {
  state.cart = [];
  invGiamGiaInput.value = '0';
  invoiceResultBox.classList.add('hidden');
  renderCart();
});

btnReloadInvoices.addEventListener('click', () => {
  loadInvoiceCatalog(comboInvMaCN.getValue());
  loadInvoices();
});

for (const chip of invoiceStatusChips.querySelectorAll('.chip')) {
  chip.addEventListener('click', () => {
    state.invoiceStatusFilter = chip.dataset.invStatus || '';
    for (const c of invoiceStatusChips.querySelectorAll('.chip')) {
      c.classList.toggle('is-active', c === chip);
    }
    loadInvoices();
  });
}

let invSearchTimer = null;
invoiceSearchInput.addEventListener('input', () => {
  clearTimeout(invSearchTimer);
  invSearchTimer = setTimeout(() => {
    state.invoiceSearchQuery = invoiceSearchInput.value.trim();
    loadInvoices();
  }, 240);
});

/* ==================== TAB 3: CHECK-IN / CHECK-OUT ==================== */
function showResult({ ok, title, codeText, message }) {
  resultBox.classList.remove('hidden', 'ok', 'error');
  resultBox.classList.add(ok ? 'ok' : 'error');
  resultTitle.textContent = title;
  resultCode.textContent = codeText || '';
  resultCode.classList.toggle('hidden', !codeText);
  resultMessage.textContent = message;
}

async function loadCheckInMeta() {
  try {
    const { body } = await fetchJson('/api/checkin/meta');
    if (!body.ok) return;

    const prevCN = comboCiMaCN.getValue();
    const prevHV = comboCiMaHV.getValue();

    comboCiMaCN.setOptions(
      body.data.branches.map((b) => ({
        value: b.MaCN,
        label: b.TenCN,
        triggerLabel: b.TenCN,
        sub: `${b.MaCN} · ${b.TrangThai}`,
        badge: b.TrangThai === 'Đang hoạt động' ? 'Hoạt động' : b.TrangThai,
        badgeClass: b.TrangThai === 'Đang hoạt động' ? 'is-accent' : 'is-muted',
        searchText: `${b.MaCN} ${b.TenCN}`,
      })),
      prevCN || body.data.branches[0]?.MaCN || ''
    );

    comboActiveBranch.setOptions(
      [
        {
          value: '',
          label: 'Tất cả chi nhánh',
          triggerLabel: 'Tất cả chi nhánh',
          sub: 'Hiển thị toàn hệ thống',
        },
        ...body.data.branches.map((b) => ({
          value: b.MaCN,
          label: b.TenCN,
          triggerLabel: b.TenCN,
          sub: `${b.MaCN} · ${b.TrangThai}`,
          searchText: `${b.MaCN} ${b.TenCN}`,
        })),
      ],
      state.checkInBranchFilter
    );

    comboCiMaHV.setOptions(
      body.data.members.map(mapCheckInMemberOption),
      prevHV || ''
    );
  } catch {
    // Bo qua loi tam thoi
  }
}

async function loadActiveCheckIns() {
  const maCN = state.checkInBranchFilter;
  const activeBranch = state.catalog.branches.find((b) => b.MaCN === maCN);
  kpiCheckInBranchLabel.textContent = maCN ? (activeBranch ? activeBranch.TenCN : maCN) : 'Tất cả';
  const query = maCN ? `?maCN=${encodeURIComponent(maCN)}` : '';

  try {
    const { body } = await fetchJson(`/api/checkin/active${query}`);
    if (!body.ok) return;

    const active = body.data.active || [];
    const recent = body.data.recent || [];

    kpiInGymCount.textContent = String(active.length);
    kpiRecentCheckInCount.textContent = String(recent.length);
    recentCheckInBadge.textContent = `${recent.length} lượt`;

    renderActiveCheckInsTable(active);
    renderRecentCheckInsTable(recent);
  } catch {
    // Bo qua loi tam thoi
  }
}

function renderActiveCheckInsTable(activeList) {
  if (!activeList.length) {
    const tr = document.createElement('tr');
    const td = createEl('td', 'table-state', 'Hiện chưa có hội viên nào đang tập.');
    td.colSpan = 4;
    tr.append(td);
    activeCheckInsBody.replaceChildren(tr);
    return;
  }

  const rows = activeList.map((row) => {
    const tr = document.createElement('tr');

    const tdMember = document.createElement('td');
    tdMember.append(
      createEl('div', 'member-name-cell', row.HoTen),
      createEl('div', 'member-sub-cell', `${row.MaHV} · ${row.SoDT || ''}`)
    );

    const tdBranch = document.createElement('td');
    tdBranch.append(
      createEl('div', 'member-name-cell', row.TenCN || row.MaCN),
      createEl('div', 'member-sub-cell', `Cửa ${row.CuaKiemSoat || '—'} · ${row.PhutDaTap ?? 0} phút`)
    );

    const tdTime = createEl('td', '', formatDateTime(row.TGVao));

    const tdAction = createEl('td', 'num');
    const btnOut = createEl('button', 'btn btn-outline btn-sm', 'Check-out');
    btnOut.type = 'button';
    btnOut.addEventListener('click', () => quickCheckOutRow(row.MaHV, row.MaCN, btnOut));
    tdAction.append(btnOut);

    tr.append(tdMember, tdBranch, tdTime, tdAction);
    return tr;
  });

  activeCheckInsBody.replaceChildren(...rows);
}

function renderRecentCheckInsTable(recentList) {
  if (!recentList.length) {
    const tr = document.createElement('tr');
    const td = createEl('td', 'table-state', 'Chưa có lượt check-in / check-out nào.');
    td.colSpan = 7;
    tr.append(td);
    recentCheckInsBody.replaceChildren(tr);
    return;
  }

  const rows = recentList.map((row) => {
    const tr = document.createElement('tr');
    const isIn = !row.TGRa;

    const tdId = document.createElement('td');
    tdId.append(createEl('span', 'code-chip', `#${row.MaCheckIn}`));

    const tdMember = document.createElement('td');
    tdMember.append(
      createEl('div', 'member-name-cell', row.HoTen),
      createEl('div', 'member-sub-cell', row.MaHV)
    );

    const tdBranch = createEl('td', '', row.TenCN || row.MaCN);
    const tdGate = createEl('td', '', row.CuaKiemSoat || '—');
    const tdIn = createEl('td', '', formatDateTime(row.TGVao));
    const tdOut = createEl('td', '', row.TGRa ? formatDateTime(row.TGRa) : '—');

    const tdStatus = document.createElement('td');
    tdStatus.append(
      createEl('span', isIn ? 'status-badge status-active' : 'status-badge status-paused', isIn ? 'Đang tập' : 'Đã ra')
    );

    tr.append(tdId, tdMember, tdBranch, tdGate, tdIn, tdOut, tdStatus);
    return tr;
  });

  recentCheckInsBody.replaceChildren(...rows);
}

async function quickCheckOutRow(maHV, maCN, btnEl) {
  btnEl.disabled = true;
  try {
    const { body } = await fetchJson('/api/checkin/checkout', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ maHV, maCN }),
    });
    handleCheckInApiResponse('Check-out', body);
    if (body.ok) {
      await Promise.all([loadActiveCheckIns(), loadMembers()]);
    }
  } catch (err) {
    showResult({
      ok: false,
      title: 'Lỗi kết nối',
      codeText: '',
      message: err.message,
    });
  } finally {
    btnEl.disabled = false;
  }
}

function handleCheckInApiResponse(actionName, body) {
  if (body.ok) {
    const hasRightFlag = body.data && typeof body.data.HasRight === 'boolean';
    if (hasRightFlag && !body.data.HasRight) {
      showResult({
        ok: false,
        title: 'Chưa đủ điều kiện vào phòng tập',
        codeText: 'Từ chối',
        message: `Lý do: ${body.data.LyDo}`,
      });
      return;
    }

    showResult({
      ok: true,
      title: `${actionName} thành công`,
      codeText: 'Hợp lệ',
      message: body.data?.LyDo
        ? `Hội viên có quyền vào tập tại chi nhánh này.`
        : body.data?.TGRa
          ? `Đã ghi nhận check-out cho ${body.data.MaHV} lúc ${formatDateTime(body.data.TGRa)}.`
          : `Đã ghi nhận check-in cho ${body.data?.MaHV} lúc ${formatDateTime(body.data?.TGVao)}.`,
    });
    return;
  }

  const errCode = body.error?.sqlErrorNumber;
  showResult({
    ok: false,
    title: `${actionName} bị từ chối`,
    codeText: errCode ? `Mã ${errCode}` : '',
    message: `Lý do: ${body.error?.message || 'Có lỗi xảy ra.'}`,
  });
}

function requireCheckInMember() {
  if (comboCiMaHV.getValue()) return true;
  showResult({
    ok: false,
    title: 'Chưa chọn hội viên',
    codeText: '',
    message: 'Vui lòng gõ tên hoặc số điện thoại để chọn hội viên trước.',
  });
  return false;
}

checkinForm.addEventListener('submit', async (e) => {
  e.preventDefault();
  if (!requireCheckInMember()) return;
  try {
    const { body } = await fetchJson('/api/checkin', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        maHV: comboCiMaHV.getValue(),
        maCN: comboCiMaCN.getValue(),
        cuaKiemSoat: cuaInput.value.trim() || null,
      }),
    });
    handleCheckInApiResponse('Check-in', body);
    if (body.ok) {
      await Promise.all([loadActiveCheckIns(), loadMembers()]);
    }
  } catch (err) {
    showResult({
      ok: false,
      title: 'Lỗi kết nối',
      codeText: '',
      message: err.message,
    });
  }
});

btnCheckRight.addEventListener('click', async () => {
  if (!requireCheckInMember()) return;
  const params = new URLSearchParams({
    maHV: comboCiMaHV.getValue(),
    maCN: comboCiMaCN.getValue(),
  });
  try {
    const { body } = await fetchJson(`/api/checkin/right?${params}`);
    handleCheckInApiResponse('Kiểm tra quyền tập', body);
  } catch (err) {
    showResult({
      ok: false,
      title: 'Lỗi kết nối',
      codeText: '',
      message: err.message,
    });
  }
});

btnCheckOut.addEventListener('click', async () => {
  if (!requireCheckInMember()) return;
  try {
    const { body } = await fetchJson('/api/checkin/checkout', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        maHV: comboCiMaHV.getValue(),
        maCN: comboCiMaCN.getValue() || null,
      }),
    });
    handleCheckInApiResponse('Check-out', body);
    if (body.ok) {
      await Promise.all([loadActiveCheckIns(), loadMembers()]);
    }
  } catch (err) {
    showResult({
      ok: false,
      title: 'Lỗi kết nối',
      codeText: '',
      message: err.message,
    });
  }
});

btnReloadCheckIn.addEventListener('click', () => {
  loadCheckInMeta();
  loadActiveCheckIns();
});

btnRefreshHealth.addEventListener('click', loadHealth);

/* ==================== INIT ==================== */
const initialHash = window.location.hash.replace('#', '');
if (tabPanels[initialHash]) {
  switchTab(initialHash);
}

loadHealth();
loadMembers();
loadInvoiceCatalog();
loadInvoices();
loadCheckInMeta();
loadActiveCheckIns();
/* ==================== TAB 4: LICH PT & BAO CAO (TASK 3 - KHOI) ==================== */
const ptState = {
    bookingStatusFilter: '',
    perfMode: 'summary', // 'summary' | 'byBranch'
    perfData: { summary: [], byBranch: [] },
    reportBranchFilter: '',
};

const btnReloadPt = document.getElementById('btnReloadPt');
const kpiPtBookedCount = document.getElementById('kpiPtBookedCount');
const kpiReportRevenue = document.getElementById('kpiReportRevenue');
const kpiReportInvoices = document.getElementById('kpiReportInvoices');
const kpiReportCommission = document.getElementById('kpiReportCommission');
const kpiReportSessions = document.getElementById('kpiReportSessions');

const ptBookingForm = document.getElementById('ptBookingForm');
const ptNgayGioTapInput = document.getElementById('ptNgayGioTap');
const ptThoiLuongInput = document.getElementById('ptThoiLuongPhut');
const btnSubmitPtBooking = document.getElementById('btnSubmitPtBooking');
const ptResultBox = document.getElementById('ptResultBox');
const ptResultTitle = document.getElementById('ptResultTitle');
const ptResultCode = document.getElementById('ptResultCode');
const ptResultMessage = document.getElementById('ptResultMessage');

const ptStatusChips = document.getElementById('ptStatusChips');
const ptBookingsBody = document.getElementById('ptBookingsBody');
const ptCompleteModal = document.getElementById('ptCompleteModal');
const ptCompleteForm = document.getElementById('ptCompleteForm');
const ptCompleteSummary = document.getElementById('ptCompleteSummary');
const ptRatingPicker = document.getElementById('ptRatingPicker');
const ptCompleteScore = document.getElementById('ptCompleteScore');
const ptCompleteError = document.getElementById('ptCompleteError');
const ptCompleteErrorCode = document.getElementById('ptCompleteErrorCode');
const ptCompleteErrorMsg = document.getElementById('ptCompleteErrorMsg');
const btnClosePtCompleteModal = document.getElementById('btnClosePtCompleteModal');
const btnCancelPtCompleteModal = document.getElementById('btnCancelPtCompleteModal');
const btnSavePtCompleteModal = document.getElementById('btnSavePtCompleteModal');
let pendingCompleteBooking = null;
const repTuNgayInput = document.getElementById('repTuNgay');
const repDenNgayInput = document.getElementById('repDenNgay');
const btnRunReports = document.getElementById('btnRunReports');
const revReportBadge = document.getElementById('revReportBadge');
const revReportBody = document.getElementById('revReportBody');
const btnPerfSummary = document.getElementById('btnPerfSummary');
const btnPerfByBranch = document.getElementById('btnPerfByBranch');
const perfReportHead = document.getElementById('perfReportHead');
const perfReportBody = document.getElementById('perfReportBody');

const comboPtMaDKG = new SearchableSelect(document.getElementById('comboPtMaDKG'), {
    placeholder: 'Chọn gói PT 1-1...',
    searchPlaceholder: 'Tìm mã DKG, tên hội viên hoặc SĐT...',
});

const comboPtMaPT = new SearchableSelect(document.getElementById('comboPtMaPT'), {
    placeholder: 'Chọn huấn luyện viên...',
    searchPlaceholder: 'Tìm tên, chuyên môn hoặc mã PT...',
});

const comboPtMaCN = new SearchableSelect(document.getElementById('comboPtMaCN'), {
    placeholder: 'Chọn chi nhánh...',
    searchPlaceholder: 'Tìm tên hoặc mã chi nhánh...',
});

const comboRepMaCN = new SearchableSelect(document.getElementById('comboRepMaCN'), {
    placeholder: 'Tất cả chi nhánh',
    searchPlaceholder: 'Tìm chi nhánh cần lọc...',
    onChange: (val) => {
        ptState.reportBranchFilter = val;
        loadPtReports();
    },
});

function formatPtDateTime(val) {
    if (!val) return '—';
    const d = new Date(val);
    if (Number.isNaN(d.getTime())) return String(val);
    return d.toLocaleString('vi-VN', {
        timeZone: 'UTC',
        day: '2-digit',
        month: '2-digit',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
    });
}

function ptStatusBadgeClass(status) {
    const s = String(status || '').toLowerCase();
    if (s.includes('hoàn thành')) return 'status-badge status-active';
    if (s.includes('đã đặt')) return 'status-badge status-paused';
    return 'status-badge status-inactive';
}

function setDefaultPtDateTime() {
    if (ptNgayGioTapInput.value) return;
    const d = new Date();
    d.setDate(d.getDate() + 1);
    const pad = (n) => String(n).padStart(2, '0');
    ptNgayGioTapInput.value = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T10:00`;
}

function showPtResult({ ok, title, codeText, message }) {
    ptResultBox.classList.remove('hidden', 'ok', 'error');
    ptResultBox.classList.add(ok ? 'ok' : 'error');
    ptResultTitle.textContent = title;
    ptResultCode.textContent = codeText || '';
    ptResultCode.classList.toggle('hidden', !codeText);
    ptResultMessage.textContent = message;
}

async function loadPtMeta() {
    try {
        const { body } = await fetchJson('/api/pt/meta');
        if (!body.ok) return;

        const prevDKG = comboPtMaDKG.getValue();
        const prevPT = comboPtMaPT.getValue();
        const prevCN = comboPtMaCN.getValue();

        comboPtMaDKG.setOptions(
            (body.data.ptPackages || []).map((k) => ({
                value: k.MaDKG,
                label: `${k.HoTen} (${k.MaDKG})`,
                triggerLabel: `${k.HoTen} — ${k.MaDKG} (Còn ${k.SoBuoiConLai ?? 0} buổi)`,
                sub: `${k.TenGoi} · ${formatDate(k.NgayBD)} → ${formatDate(k.NgayHetHan)} · ${k.TrangThai}`,
                badge: `${k.SoBuoiConLai ?? 0} buổi`,
                badgeClass: k.TrangThai === 'Đang hoạt động' && Number(k.SoBuoiConLai) > 0 ? 'is-accent' : 'is-muted',
                searchText: `${k.MaDKG} ${k.MaHV} ${k.HoTen} ${k.SoDT} ${k.TenGoi}`,
            })),
            prevDKG
        );

        comboPtMaPT.setOptions(
            (body.data.trainers || []).map((t) => ({
                value: t.MaPT,
                label: t.HoTen,
                triggerLabel: `${t.HoTen} (${t.MaPT})`,
                sub: `${t.ChuyenMon} · Công tác: ${t.TenCNHienTai || t.MaCNHienTai || 'Chưa phân công'}`,
                badge: t.MaCNHienTai || '—',
                badgeClass: t.MaCNHienTai ? 'is-accent' : 'is-muted',
                searchText: `${t.MaPT} ${t.HoTen} ${t.ChuyenMon} ${t.MaCNHienTai || ''} ${t.TenCNHienTai || ''}`,
            })),
            prevPT
        );

        const branches = body.data.branches || [];
        comboPtMaCN.setOptions(
            branches.map((b) => ({
                value: b.MaCN,
                label: b.TenCN,
                triggerLabel: `${b.TenCN} (${b.GioMo}–${b.GioDong})`,
                sub: `${b.MaCN} · Giờ mở cửa: ${b.GioMo}–${b.GioDong} · ${b.TrangThai}`,
                badge: b.TrangThai === 'Đang hoạt động' ? 'Hoạt động' : b.TrangThai,
                badgeClass: b.TrangThai === 'Đang hoạt động' ? 'is-accent' : 'is-muted',
                searchText: `${b.MaCN} ${b.TenCN}`,
            })),
            prevCN
        );

        comboRepMaCN.setOptions(
            [
                {
                    value: '',
                    label: 'Tất cả chi nhánh',
                    triggerLabel: 'Tất cả chi nhánh',
                    sub: 'Toàn hệ thống FitLife Hub',
                },
                ...branches.map((b) => ({
                    value: b.MaCN,
                    label: b.TenCN,
                    triggerLabel: b.TenCN,
                    sub: `${b.MaCN} · ${b.TrangThai}`,
                    searchText: `${b.MaCN} ${b.TenCN}`,
                })),
            ],
            ptState.reportBranchFilter
        );
    } catch {
    }
}

async function loadPtBookings() {
    const params = new URLSearchParams();
    if (ptState.bookingStatusFilter) params.set('trangThai', ptState.bookingStatusFilter);

    try {
        const { body } = await fetchJson(`/api/pt/bookings?${params.toString()}`);
        if (!body.ok) return;

        const list = body.data || [];
        const bookedCount =
            body.totalBooked !== undefined && body.totalBooked !== null
                ? Number(body.totalBooked)
                : list.filter((b) => b.TrangThai === 'Đã đặt').length;
        kpiPtBookedCount.textContent = String(bookedCount);

        if (!list.length) {
            const tr = document.createElement('tr');
            const td = createEl('td', 'table-state', 'Chưa có lịch hẹn PT nào phù hợp.');
            td.colSpan = 6;
            tr.append(td);
            ptBookingsBody.replaceChildren(tr);
            return;
        }

        const rows = list.map((b) => {
            const tr = document.createElement('tr');

            const tdId = document.createElement('td');
            tdId.append(createEl('span', 'code-chip', b.MaLH));

            const tdMember = document.createElement('td');
            tdMember.append(
                createEl('div', 'member-name-cell', b.HoTenHoiVien),
                createEl('div', 'member-sub-cell', `${b.MaDKG} · Còn ${b.SoBuoiConLai ?? 0} buổi`)
            );

            const tdPt = document.createElement('td');
            tdPt.append(
                createEl('div', 'member-name-cell', b.TenPT),
                createEl('div', 'member-sub-cell', `${b.TenCN || b.MaCN}`)
            );

            const tdTime = createEl('td', '', formatPtDateTime(b.NgayGioTap));

            const tdStatus = document.createElement('td');
            tdStatus.append(createEl('span', ptStatusBadgeClass(b.TrangThai), b.TrangThai));

            const tdAction = document.createElement('td');
            tdAction.className = 'num';
            if (b.TrangThai === 'Đã đặt') {
                const actWrap = createEl('div', 'row-actions');
                const btnDone = createEl('button', 'btn btn-accent btn-sm', 'Hoàn tập');
                btnDone.type = 'button';
                btnDone.addEventListener('click', () => openPtCompleteModal(b));

                const btnCancel = createEl('button', 'btn btn-danger-outline btn-sm', 'Hủy lịch');
                btnCancel.type = 'button';
                btnCancel.addEventListener('click', () => cancelPtBooking(b, btnCancel));

                actWrap.append(btnDone, btnCancel);
                tdAction.append(actWrap);
            } else if (b.TrangThai === 'Đã hoàn thành') {
                tdAction.append(
                    createEl('span', 'rating-badge', `★ ${b.DiemDanhGia ?? '—'}/5`)
                );
            } else {
                tdAction.textContent = '—';
            }

            tr.append(tdId, tdMember, tdPt, tdTime, tdStatus, tdAction);
            return tr;
        });

        ptBookingsBody.replaceChildren(...rows);
    } catch {
    }
}

function setPtRatingValue(score) {
    const val = Math.min(5, Math.max(1, Number(score) || 5));
    if (ptCompleteScore) ptCompleteScore.value = String(val);
    if (ptRatingPicker) {
        for (const btn of ptRatingPicker.querySelectorAll('.rating-btn')) {
            btn.classList.toggle('is-active', Number(btn.dataset.score) === val);
        }
    }
}

function openPtCompleteModal(booking) {
    pendingCompleteBooking = booking;
    if (ptCompleteError) ptCompleteError.classList.add('hidden');
    if (ptCompleteSummary) {
        ptCompleteSummary.textContent = `${booking.MaLH} · ${booking.HoTenHoiVien} — HLV ${booking.TenPT} (${formatPtDateTime(booking.NgayGioTap)})`;
    }
    setPtRatingValue(5);
    if (ptCompleteModal) ptCompleteModal.showModal();
}

function closePtCompleteModal() {
    pendingCompleteBooking = null;
    if (ptCompleteModal && ptCompleteModal.open) ptCompleteModal.close();
}

if (ptRatingPicker) {
    for (const btn of ptRatingPicker.querySelectorAll('.rating-btn')) {
        btn.addEventListener('click', () => setPtRatingValue(btn.dataset.score));
    }
}
if (btnClosePtCompleteModal) btnClosePtCompleteModal.addEventListener('click', closePtCompleteModal);
if (btnCancelPtCompleteModal) btnCancelPtCompleteModal.addEventListener('click', closePtCompleteModal);

if (ptCompleteForm) {
    ptCompleteForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        if (!pendingCompleteBooking) return;
        const booking = pendingCompleteBooking;
        const diemDanhGia = Number.parseInt(ptCompleteScore.value, 10) || 5;

        ptCompleteError.classList.add('hidden');
        btnSavePtCompleteModal.disabled = true;

        try {
            const { body } = await fetchJson(`/api/pt/bookings/${encodeURIComponent(booking.MaLH)}/complete`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ diemDanhGia }),
            });

            if (!body.ok) {
                const errCode = body.error?.sqlErrorNumber;
                ptCompleteError.classList.remove('hidden');
                ptCompleteErrorCode.textContent = errCode ? `Mã ${errCode}` : '';
                ptCompleteErrorCode.classList.toggle('hidden', !errCode);
                ptCompleteErrorMsg.textContent = body.error?.message || 'Không thể xác nhận hoàn tập.';
                return;
            }

            closePtCompleteModal();
            showPtResult({
                ok: true,
                title: `Đã xác nhận hoàn tập (${body.data?.MaLH || booking.MaLH})`,
                codeText: `★ ${body.data?.DiemDanhGia ?? diemDanhGia}/5`,
                message: `Gói ${body.data?.MaDKG || booking.MaDKG} còn lại ${body.data?.SoBuoiConLaiMoi ?? '—'} buổi PT. Báo cáo hiệu suất & hoa hồng đã được cập nhật.`,
            });
            await Promise.all([loadPtBookings(), loadPtMeta(), loadPtReports(), loadMembers()]);
        } catch (err) {
            ptCompleteError.classList.remove('hidden');
            ptCompleteErrorCode.classList.add('hidden');
            ptCompleteErrorMsg.textContent = err.message;
        } finally {
            btnSavePtCompleteModal.disabled = false;
        }
    });
}

async function cancelPtBooking(booking, btnEl) {
    const confirmed = window.confirm(
        `Xác nhận hủy lịch tập PT ${booking.MaLH} của hội viên ${booking.HoTenHoiVien} lúc ${formatPtDateTime(booking.NgayGioTap)}?`
    );
    if (!confirmed) return;

    btnEl.disabled = true;
    try {
        const { body } = await fetchJson(`/api/pt/bookings/${encodeURIComponent(booking.MaLH)}/cancel`, {
            method: 'POST',
        });

        if (body.ok) {
            showPtResult({
                ok: true,
                title: `Đã hủy lịch hẹn ${body.data?.MaLH || booking.MaLH}`,
                codeText: body.data?.TrangThaiMoi || 'Hủy',
                message: `Lịch tập với HLV ${booking.TenPT} đã chuyển sang trạng thái Hủy. Số buổi PT của gói tập không bị trừ.`,
            });
            await Promise.all([loadPtBookings(), loadPtMeta()]);
            return;
        }

        const errCode = body.error?.sqlErrorNumber;
        showPtResult({
            ok: false,
            title: 'Không thể hủy lịch PT',
            codeText: errCode ? `Mã ${errCode}` : '',
            message: body.error?.message || 'Có lỗi xảy ra khi hủy lịch hẹn.',
        });
    } catch (err) {
        showPtResult({
            ok: false,
            title: 'Lỗi kết nối',
            codeText: '',
            message: err.message,
        });
    } finally {
        btnEl.disabled = false;
    }
}

async function loadPtReports() {
    const params = new URLSearchParams();
    if (ptState.reportBranchFilter) params.set('maCN', ptState.reportBranchFilter);
    if (repTuNgayInput.value) params.set('tuNgay', repTuNgayInput.value);
    if (repDenNgayInput.value) params.set('denNgay', repDenNgayInput.value);

    try {
        const [revRes, perfRes] = await Promise.all([
            fetchJson(`/api/pt/reports/revenue?${params.toString()}`),
            fetchJson(`/api/pt/reports/performance?${params.toString()}`),
        ]);

        if (revRes.body.ok) {
            renderRevenueReport(revRes.body.data);
        }
        if (perfRes.body.ok) {
            ptState.perfData = perfRes.body.data || { summary: [], byBranch: [] };
            renderPerformanceReport();
        }
    } catch {
    }
}

function renderRevenueReport({ items = [], summary = {} }) {
    kpiReportRevenue.textContent = formatVnd(summary.tongDoanhThu || 0);
    kpiReportInvoices.textContent = `${numFmt.format(Number(summary.tongHoaDon || 0))} hóa đơn đã thanh toán`;
    revReportBadge.textContent = `${items.length} dòng`;

    if (!items.length) {
        const tr = document.createElement('tr');
        const td = createEl('td', 'table-state', 'Không có dữ liệu doanh thu trong khoảng thời gian đã chọn.');
        td.colSpan = 5;
        tr.append(td);
        revReportBody.replaceChildren(tr);
        return;
    }

    const rows = items.map((r) => {
        const tr = document.createElement('tr');
        const tdCn = document.createElement('td');
        tdCn.append(
            createEl('div', 'member-name-cell', r.TenCN || r.MaCN),
            createEl('div', 'member-sub-cell', r.MaCN)
        );
        const tdMonth = createEl('td', 'num', `${String(r.Thang).padStart(2, '0')}/${r.Nam}`);
        const tdCount = createEl('td', 'num', numFmt.format(Number(r.SoHoaDon || 0)));
        const tdDisc = createEl('td', 'num', formatVnd(r.TongGiamGia));
        const tdRev = createEl('td', 'num text-primary', formatVnd(r.DoanhThu));
        tr.append(tdCn, tdMonth, tdCount, tdDisc, tdRev);
        return tr;
    });

    revReportBody.replaceChildren(...rows);
}

function renderPerformanceReport() {
    const summaryList = ptState.perfData.summary || [];
    const totalComm = summaryList.reduce((acc, r) => acc + Number(r.TongHoaHong || 0), 0);
    const totalSessions = summaryList.reduce((acc, r) => acc + Number(r.SoBuoiHoanThanh || 0), 0);
    kpiReportCommission.textContent = formatVnd(totalComm);
    kpiReportSessions.textContent = `${numFmt.format(totalSessions)} buổi PT đã hoàn thành`;

    const isSummary = ptState.perfMode === 'summary';
    const list = isSummary ? summaryList : ptState.perfData.byBranch || [];

    if (isSummary) {
        perfReportHead.innerHTML = `
      <tr>
        <th>Mã PT</th>
        <th>Họ tên HLV</th>
        <th>Chuyên môn</th>
        <th class="num">Tỷ lệ HH</th>
        <th class="num">Số buổi hoàn thành</th>
        <th class="num">Điểm TB</th>
        <th class="num">Tổng hoa hồng</th>
      </tr>
    `;
    } else {
        perfReportHead.innerHTML = `
      <tr>
        <th>Mã PT</th>
        <th>Họ tên HLV</th>
        <th>Chi nhánh công tác lúc dạy</th>
        <th class="num">Số buổi hoàn thành</th>
        <th class="num">Điểm TB</th>
        <th class="num">Hoa hồng tại CN</th>
      </tr>
    `;
    }

    const colSpan = isSummary ? 7 : 6;
    if (!list.length) {
        const tr = document.createElement('tr');
        const td = createEl('td', 'table-state', 'Chưa có buổi tập PT hoàn thành trong khoảng thời gian này.');
        td.colSpan = colSpan;
        tr.append(td);
        perfReportBody.replaceChildren(tr);
        return;
    }

    const rows = list.map((r) => {
        const tr = document.createElement('tr');
        const tdId = document.createElement('td');
        tdId.append(createEl('span', 'code-chip', r.MaPT));

        const tdName = createEl('td', 'member-name-cell', r.TenPT);

        if (isSummary) {
            const tdSpec = createEl('td', '', r.ChuyenMon || '—');
            const tdRate = createEl('td', 'num', `${r.TyLeHoaHong ?? 0}%`);
            const tdCount = createEl('td', 'num', numFmt.format(Number(r.SoBuoiHoanThanh || 0)));
            const tdAvg = createEl('td', 'num', r.DiemTB !== null && r.DiemTB !== undefined ? `${r.DiemTB} / 5` : '—');
            const tdComm = createEl('td', 'num text-primary', formatVnd(r.TongHoaHong));
            tr.append(tdId, tdName, tdSpec, tdRate, tdCount, tdAvg, tdComm);
        } else {
            const tdCn = document.createElement('td');
            tdCn.append(
                createEl('div', 'member-name-cell', r.TenCN_CongTac || r.MaCN_CongTac || 'Chưa xác định'),
                createEl('div', 'member-sub-cell', r.MaCN_CongTac || '—')
            );
            const tdCount = createEl('td', 'num', numFmt.format(Number(r.SoBuoiHoanThanh || 0)));
            const tdAvg = createEl('td', 'num', r.DiemTB !== null && r.DiemTB !== undefined ? `${r.DiemTB} / 5` : '—');
            const tdComm = createEl('td', 'num text-primary', formatVnd(r.TongHoaHong));
            tr.append(tdId, tdName, tdCn, tdCount, tdAvg, tdComm);
        }
        return tr;
    });

    perfReportBody.replaceChildren(...rows);
}

ptBookingForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    btnSubmitPtBooking.disabled = true;

    try {
        const { body } = await fetchJson('/api/pt/bookings', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                maDKG: comboPtMaDKG.getValue(),
                maPT: comboPtMaPT.getValue(),
                maCN: comboPtMaCN.getValue(),
                ngayGioTap: ptNgayGioTapInput.value,
                thoiLuongPhut: Number(ptThoiLuongInput.value || 60),
            }),
        });

        if (body.ok) {
            showPtResult({
                ok: true,
                title: `Đặt lịch thành công (${body.data?.MaLH || ''})`,
                codeText: 'Đã đặt',
                message: `Đã đặt lịch PT ${body.data?.MaPT} tại ${body.data?.MaCN} lúc ${formatPtDateTime(body.data?.NgayGioTap)}.`,
            });
            await Promise.all([loadPtBookings(), loadPtMeta()]);
            return;
        }

        const errCode = body.error?.sqlErrorNumber;
        showPtResult({
            ok: false,
            title: 'Đặt lịch bị từ chối',
            codeText: errCode ? `Mã ${errCode}` : '',
            message: body.error?.message || 'Không thể đặt lịch PT.',
        });
    } catch (err) {
        showPtResult({
            ok: false,
            title: 'Lỗi kết nối',
            codeText: '',
            message: err.message,
        });
    } finally {
        btnSubmitPtBooking.disabled = false;
    }
});

for (const chip of ptStatusChips.querySelectorAll('.chip')) {
    chip.addEventListener('click', () => {
        ptState.bookingStatusFilter = chip.dataset.ptStatus || '';
        for (const c of ptStatusChips.querySelectorAll('.chip')) {
            c.classList.toggle('is-active', c === chip);
        }
        loadPtBookings();
    });
}

btnPerfSummary.addEventListener('click', () => {
    ptState.perfMode = 'summary';
    btnPerfSummary.classList.add('is-active');
    btnPerfByBranch.classList.remove('is-active');
    renderPerformanceReport();
});

btnPerfByBranch.addEventListener('click', () => {
    ptState.perfMode = 'byBranch';
    btnPerfByBranch.classList.add('is-active');
    btnPerfSummary.classList.remove('is-active');
    renderPerformanceReport();
});

btnRunReports.addEventListener('click', loadPtReports);
btnReloadPt.addEventListener('click', () => {
    loadPtMeta();
    loadPtBookings();
    loadPtReports();
});

document.getElementById('tab-btn-pt').addEventListener('click', () => {
    loadPtMeta();
    loadPtBookings();
    loadPtReports();
});

window.addEventListener('fitlife:stafftransferred', () => {
    loadInvoiceCatalog(comboInvMaCN.getValue());
    loadPtMeta();
});

setDefaultPtDateTime();
loadPtMeta();
loadPtBookings();
loadPtReports();