const dbBadge = document.getElementById('dbBadge');
const healthInfo = document.getElementById('healthInfo');
const btnRefreshHealth = document.getElementById('btnRefreshHealth');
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

function showResult({ ok, title, codeText, message, payload }) {
  resultBox.classList.remove('hidden', 'ok', 'error');
  resultBox.classList.add(ok ? 'ok' : 'error');
  resultTitle.textContent = title;
  resultCode.textContent = codeText;
  resultMessage.textContent = message;
  resultJson.textContent = JSON.stringify(payload, null, 2);
}

async function fetchJson(url, options) {
  const res = await fetch(url, options);
  const body = await res.json();
  return { status: res.status, body };
}

function renderHealthItems(data) {
  const items = [
    ['Server', data.ServerName],
    ['Database', data.DatabaseName],
    ['SQL Login', data.LoginName],
    ['Số chi nhánh', data.SoChiNhanh],
    ['Số hội viên', data.SoHoiVien],
    ['Số Stored Procedure', data.SoStoredProcedure],
  ];

  healthInfo.replaceChildren(
    ...items.map(([label, value]) => {
      const div = document.createElement('div');
      div.className = 'info-item';

      const lbl = document.createElement('span');
      lbl.className = 'info-label';
      lbl.textContent = label;

      const val = document.createElement('span');
      val.className = 'info-value';
      val.textContent = String(value ?? '');

      div.append(lbl, val);
      return div;
    })
  );
}

async function loadHealth() {
  dbBadge.className = 'badge badge-pending';
  dbBadge.textContent = 'Đang kiểm tra DB...';
  try {
    const { status, body } = await fetchJson('/api/health');
    if (body.ok) {
      dbBadge.className = 'badge badge-ok';
      dbBadge.textContent = `Đã kết nối: ${body.data.DatabaseName}`;
      renderHealthItems(body.data);
    } else {
      dbBadge.className = 'badge badge-err';
      dbBadge.textContent = `Lỗi kết nối (HTTP ${status})`;
      healthInfo.textContent = body.error?.message || 'Không kết nối được SQL Server.';
    }
  } catch (err) {
    dbBadge.className = 'badge badge-err';
    dbBadge.textContent = 'Không gọi được server';
    healthInfo.textContent = err.message;
  }
}

async function loadMeta() {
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

function handleApiResponse(actionName, status, body) {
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
    handleApiResponse('sp_CheckIn', status, body);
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
    handleApiResponse('fn_KiemTraQuyenCheckIn', status, body);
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
    handleApiResponse('sp_CheckOut', status, body);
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

loadHealth();
loadMeta();
