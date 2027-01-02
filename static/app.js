import { DirectBleTransport, KMH_PER_MPH } from './protocol.js';

const DEFAULT_SETTINGS = {
  unit: 'mph', // 'mph' | 'kmh'
  step: 0.1,   // 0.1 | 0.2 | 0.5
  transport: 'auto', // 'auto' | 'bridge' | 'web-bluetooth'
  goalType: 'distance', // 'distance' | 'duration' | 'off'
  goalValue: 2.0, // miles/km or minutes
  keyboard: true,
  wakeLock: true,
  haptics: true,
  presetsMph: [
    { speed: 1.0, label: 'Warmup' },
    { speed: 1.5, label: 'Calls' },
    { speed: 2.0, label: 'Desk' },
    { speed: 2.5, label: 'Cruise' },
    { speed: 3.0, label: 'Brisk' },
    { speed: 3.5, label: 'Fast' },
  ],
  presetsKmh: [
    { speed: 1.5, label: 'Warmup' },
    { speed: 2.4, label: 'Calls' },
    { speed: 3.2, label: 'Desk' },
    { speed: 4.0, label: 'Cruise' },
    { speed: 5.0, label: 'Brisk' },
    { speed: 6.0, label: 'Fast' },
  ],
};

const PROGRAMS = [
  {
    id: 'warmup-cruise',
    name: 'Warmup → Cruise → Cooldown',
    desc: '2m easy · 20m steady · 3m cooldown',
    tag: '25 min',
    endAction: 'stop',
    steps: [
      { label: 'Warmup', durationSec: 120, speedMph: 1.3 },
      { label: 'Cruise', durationSec: 1200, speedMph: 2.2 },
      { label: 'Cooldown', durationSec: 180, speedMph: 1.2 },
    ],
  },
  {
    id: 'pomodoro',
    name: 'Pomodoro Desk Walk',
    desc: '25m steady desk pace, then auto-pause',
    tag: '25 min',
    endAction: 'pause',
    steps: [
      { label: 'Focus Walk', durationSec: 1500, speedMph: 1.6 },
    ],
  },
  {
    id: 'intervals',
    name: 'Brisk Intervals',
    desc: 'Alternating easy & brisk 2–3 min blocks',
    tag: '15 min',
    endAction: 'stop',
    steps: [
      { label: 'Warmup', durationSec: 120, speedMph: 1.4 },
      { label: 'Brisk 1', durationSec: 180, speedMph: 2.8 },
      { label: 'Recover 1', durationSec: 120, speedMph: 1.5 },
      { label: 'Brisk 2', durationSec: 180, speedMph: 3.0 },
      { label: 'Recover 2', durationSec: 120, speedMph: 1.5 },
      { label: 'Cooldown', durationSec: 180, speedMph: 1.2 },
    ],
  },
];

function loadSettings() {
  try {
    const raw = JSON.parse(localStorage.getItem('deerrun_settings') || '{}');
    return {
      ...DEFAULT_SETTINGS,
      ...raw,
      presetsMph: Array.isArray(raw.presetsMph) && raw.presetsMph.length === 6 ? raw.presetsMph : DEFAULT_SETTINGS.presetsMph,
      presetsKmh: Array.isArray(raw.presetsKmh) && raw.presetsKmh.length === 6 ? raw.presetsKmh : DEFAULT_SETTINGS.presetsKmh,
    };
  } catch {
    return { ...DEFAULT_SETTINGS };
  }
}

let settings = loadSettings();
let appState = null;
let isDraggingSlider = false;
let ws = null;
let bridgeAvailable = false;
let activeTransportMode = 'bridge'; // 'bridge' | 'web-bluetooth'
let wakeLockSentinel = null;

// Active program runner state
let activeProgram = null; // { program, stepIdx, stepRemainingSec, timerId }

const el = (id) => document.getElementById(id);

const directBle = new DirectBleTransport((snap) => {
  if (activeTransportMode === 'web-bluetooth') {
    appState = snap;
    render();
  }
});

function saveSettings() {
  localStorage.setItem('deerrun_settings', JSON.stringify(settings));
}

function haptic(ms = 12) {
  if (settings.haptics && navigator.vibrate) {
    try { navigator.vibrate(ms); } catch {}
  }
}

async function syncWakeLock() {
  if (!('wakeLock' in navigator)) return;
  const running = appState?.status?.belt_state === 'running';
  if (settings.wakeLock && running && !wakeLockSentinel) {
    try {
      wakeLockSentinel = await navigator.wakeLock.request('screen');
      wakeLockSentinel.addEventListener('release', () => { wakeLockSentinel = null; });
    } catch {}
  } else if ((!settings.wakeLock || !running) && wakeLockSentinel) {
    try { await wakeLockSentinel.release(); } catch {}
    wakeLockSentinel = null;
  }
}

function formatTime(sec) {
  sec = Math.max(0, Math.floor(sec || 0));
  const h = Math.floor(sec / 3600);
  const m = Math.floor((sec % 3600) / 60);
  const s = sec % 60;
  const pad = (n) => String(n).padStart(2, '0');
  return h > 0 ? `${h}:${pad(m)}:${pad(s)}` : `${m}:${pad(s)}`;
}

function currentMaxDisplay() {
  const maxKmh = appState?.status?.max_speed_kmh || 6.0;
  return settings.unit === 'mph' ? Math.floor((maxKmh / KMH_PER_MPH) * 10) / 10 : maxKmh;
}

function currentMinDisplay() {
  return settings.unit === 'mph' ? 0.6 : 1.0;
}

function currentSpeedDisplay() {
  if (!appState?.status) return 0;
  return settings.unit === 'mph' ? appState.status.speed_mph : appState.status.speed_kmh;
}

function currentTargetDisplay() {
  if (!appState?.status) return settings.unit === 'mph' ? 1.5 : 2.4;
  const val = settings.unit === 'mph' ? appState.status.target_speed_mph : appState.status.target_speed_kmh;
  return val > 0 ? val : (settings.unit === 'mph' ? 1.5 : 2.4);
}

function showAlert(msg) {
  const box = el('alertBox');
  if (msg) {
    box.textContent = msg;
    box.classList.add('show');
  } else {
    box.classList.remove('show');
  }
}

// ------------------------------------------------------------------
// Transport abstraction (Local Bridge vs Direct Web Bluetooth)
// ------------------------------------------------------------------

async function bridgeApi(path, method = 'POST', body = null) {
  const opts = { method, headers: {} };
  if (body !== null) {
    opts.headers['Content-Type'] = 'application/json';
    opts.body = JSON.stringify(body);
  }
  const res = await fetch(path, opts);
  if (!res.ok) {
    const err = await res.json().catch(() => ({ detail: res.statusText }));
    showAlert(err.detail || 'Request failed');
    throw new Error(err.detail || res.statusText);
  }
  return res.json();
}

async function cmdConnect() {
  haptic(15);
  if (activeTransportMode === 'web-bluetooth') {
    await directBle.connect();
  } else {
    await bridgeApi('/api/connect');
  }
}

async function cmdDisconnect() {
  haptic(15);
  stopProgram();
  if (activeTransportMode === 'web-bluetooth') {
    await directBle.disconnect();
  } else {
    await bridgeApi('/api/disconnect');
  }
}

async function cmdStart() {
  haptic(20);
  const mph = settings.unit === 'mph';
  if (activeTransportMode === 'web-bluetooth') {
    await directBle.start(mph);
  } else {
    await bridgeApi('/api/start', 'POST', { mph_display: mph });
  }
}

async function cmdPause() {
  haptic(20);
  const mph = settings.unit === 'mph';
  if (activeTransportMode === 'web-bluetooth') {
    await directBle.pause(mph);
  } else {
    await bridgeApi('/api/pause', 'POST', { mph_display: mph });
  }
}

async function cmdStop() {
  haptic(30);
  stopProgram();
  const mph = settings.unit === 'mph';
  if (activeTransportMode === 'web-bluetooth') {
    await directBle.stop(mph);
  } else {
    await bridgeApi('/api/stop', 'POST', { mph_display: mph });
  }
}

async function cmdSpeed(displayVal) {
  haptic(10);
  const clamped = Math.max(
    currentMinDisplay(),
    Math.min(currentMaxDisplay(), Math.round(displayVal * 10) / 10)
  );
  const mph = settings.unit === 'mph';
  const kmh = mph ? clamped * KMH_PER_MPH : clamped;
  if (activeTransportMode === 'web-bluetooth') {
    await directBle.setSpeedKmh(kmh, mph);
  } else {
    await bridgeApi('/api/speed', 'POST', mph
      ? { speed_mph: clamped, mph_display: true }
      : { speed_kmh: clamped, mph_display: false });
  }
}

async function cmdDeleteSession(id) {
  if (activeTransportMode === 'web-bluetooth') {
    directBle.deleteSession(id);
  } else {
    await bridgeApi(`/api/sessions/${encodeURIComponent(id)}`, 'DELETE');
  }
}

// ------------------------------------------------------------------
// Programs / Routines Runner
// ------------------------------------------------------------------

async function startProgram(program) {
  if (appState?.connection_state !== 'connected') return;
  stopProgram();
  activeProgram = {
    program,
    stepIdx: 0,
    stepRemainingSec: program.steps[0].durationSec,
    timerId: null,
  };
  await applyProgramStep();
  activeProgram.timerId = setInterval(() => tickProgram(), 1000);
  renderProgramBanner();
}

async function applyProgramStep() {
  if (!activeProgram) return;
  const step = activeProgram.program.steps[activeProgram.stepIdx];
  const spd = settings.unit === 'mph'
    ? step.speedMph
    : Number((step.speedMph * KMH_PER_MPH).toFixed(1));
  await cmdSpeed(spd);
}

async function tickProgram() {
  if (!activeProgram) return;
  if (appState?.status?.belt_state === 'paused') return; // pause timer when belt is paused
  activeProgram.stepRemainingSec -= 1;
  if (activeProgram.stepRemainingSec <= 0) {
    activeProgram.stepIdx += 1;
    if (activeProgram.stepIdx >= activeProgram.program.steps.length) {
      const endAction = activeProgram.program.endAction;
      stopProgram();
      if (endAction === 'pause') await cmdPause();
      else await cmdStop();
      return;
    }
    activeProgram.stepRemainingSec = activeProgram.program.steps[activeProgram.stepIdx].durationSec;
    await applyProgramStep();
  }
  renderProgramBanner();
}

function stopProgram() {
  if (activeProgram?.timerId) clearInterval(activeProgram.timerId);
  activeProgram = null;
  renderProgramBanner();
}

function renderProgramBanner() {
  const banner = el('programBanner');
  if (!activeProgram) {
    banner.classList.remove('show');
    return;
  }
  const step = activeProgram.program.steps[activeProgram.stepIdx];
  const total = activeProgram.program.steps.length;
  el('programTitle').textContent = `${activeProgram.program.name} (${activeProgram.stepIdx + 1}/${total})`;
  const spdLabel = settings.unit === 'mph'
    ? `${step.speedMph.toFixed(1)} mph`
    : `${(step.speedMph * KMH_PER_MPH).toFixed(1)} km/h`;
  el('programStepInfo').textContent = `${step.label} · ${spdLabel} · ${formatTime(activeProgram.stepRemainingSec)} left`;
  banner.classList.add('show');
}

// ------------------------------------------------------------------
// Daily Goal Calculation
// ------------------------------------------------------------------

function renderDailyGoal() {
  const bar = el('goalBar');
  if (settings.goalType === 'off' || !settings.goalValue) {
    bar.classList.add('hidden');
    return;
  }
  bar.classList.remove('hidden');

  const startOfDay = new Date();
  startOfDay.setHours(0, 0, 0, 0);
  const startSec = startOfDay.getTime() / 1000;

  const sessions = (appState?.sessions || []).filter((s) => (s.started_at || 0) >= startSec);
  let totalDistMi = sessions.reduce((acc, s) => acc + (s.distance_mi || 0), 0);
  let totalDistKm = sessions.reduce((acc, s) => acc + (s.distance_km || 0), 0);
  let totalDurSec = sessions.reduce((acc, s) => acc + (s.duration_sec || 0), 0);

  // Include active walk in progress
  const st = appState?.status;
  if (st && (st.belt_state === 'running' || st.belt_state === 'paused')) {
    totalDistMi += st.distance_mi || 0;
    totalDistKm += st.distance_km || 0;
    totalDurSec += st.duration_sec || 0;
  }

  let current = 0;
  let label = '';
  if (settings.goalType === 'distance') {
    current = settings.unit === 'mph' ? totalDistMi : totalDistKm;
    const u = settings.unit === 'mph' ? 'mi' : 'km';
    label = `${current.toFixed(2)} / ${Number(settings.goalValue).toFixed(1)} ${u}`;
  } else {
    current = totalDurSec / 60;
    label = `${Math.floor(current)} / ${Math.round(settings.goalValue)} min`;
  }

  const pct = Math.min(100, Math.round((current / settings.goalValue) * 100));
  el('goalText').textContent = `${label} (${pct}%)`;
  el('goalFill').style.width = `${pct}%`;
}

// ------------------------------------------------------------------
// Export (CSV & TCX)
// ------------------------------------------------------------------

function downloadFile(filename, content, mime) {
  const blob = new Blob([content], { type: mime });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}

function exportAllCsv() {
  const sessions = appState?.sessions || [];
  if (!sessions.length) return;
  const header = ['date_iso', 'duration_sec', 'distance_mi', 'distance_km', 'avg_speed_mph', 'avg_speed_kmh', 'calories', 'steps'];
  const rows = sessions.map((s) => [
    new Date((s.started_at || 0) * 1000).toISOString(),
    s.duration_sec || 0,
    s.distance_mi || 0,
    s.distance_km || 0,
    s.avg_speed_mph || 0,
    s.avg_speed_kmh || 0,
    s.calories || 0,
    s.steps || 0,
  ].join(','));
  downloadFile(`deerrun-workouts-${new Date().toISOString().slice(0, 10)}.csv`, [header.join(','), ...rows].join('\n'), 'text/csv');
}

function exportSessionTcx(s) {
  const startIso = new Date((s.started_at || Date.now() / 1000) * 1000).toISOString();
  const distMeters = Math.round((s.distance_km || 0) * 1000);
  const tcx = `<?xml version="1.0" encoding="UTF-8"?>
<TrainingCenterDatabase xmlns="http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2">
  <Activities>
    <Activity Sport="Other">
      <Id>${startIso}</Id>
      <Lap StartTime="${startIso}">
        <TotalTimeSeconds>${s.duration_sec || 0}</TotalTimeSeconds>
        <DistanceMeters>${distMeters}</DistanceMeters>
        <Calories>${s.calories || 0}</Calories>
        <Intensity>Active</Intensity>
        <TriggerMethod>Manual</TriggerMethod>
      </Lap>
      <Notes>DeerRun Walking Pad</Notes>
    </Activity>
  </Activities>
</TrainingCenterDatabase>`;
  downloadFile(`walk-${startIso.slice(0, 16).replace(/[:T]/g, '-')}.tcx`, tcx, 'application/vnd.garmin.tcx+xml');
}

// ------------------------------------------------------------------
// Rendering
// ------------------------------------------------------------------

function renderPresets() {
  const container = el('presets');
  const list = settings.unit === 'mph' ? settings.presetsMph : settings.presetsKmh;
  const maxV = currentMaxDisplay();
  const connected = appState?.connection_state === 'connected';
  const activeTarget = currentTargetDisplay();

  container.innerHTML = '';
  list.forEach((item) => {
    const val = Number(item.speed);
    if (!val || val > maxV + 0.05) return;
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'btn-preset' + (connected && Math.abs(activeTarget - val) < 0.08 ? ' active' : '');
    btn.disabled = !connected;
    btn.innerHTML = `<span>${val.toFixed(1)}</span>${item.label ? `<span class="preset-lbl">${item.label}</span>` : ''}`;
    btn.addEventListener('click', () => cmdSpeed(val));
    container.appendChild(btn);
  });
}

function renderPrograms() {
  const grid = el('programGrid');
  const connected = appState?.connection_state === 'connected';
  grid.innerHTML = '';
  PROGRAMS.forEach((p) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'program-btn';
    btn.disabled = !connected;
    btn.innerHTML = `<div><strong>${p.name}</strong><span>${p.desc}</span></div><span class="program-tag">${p.tag}</span>`;
    btn.addEventListener('click', () => startProgram(p));
    grid.appendChild(btn);
  });
}

function renderHistory(sessions) {
  const list = el('historyList');
  el('exportCsvBtn').disabled = !sessions.length;
  if (!sessions.length) {
    list.innerHTML = '<div class="history-empty">No completed sessions yet.</div>';
    return;
  }
  list.innerHTML = '';
  sessions.forEach((s) => {
    const dt = new Date(s.started_at * 1000).toLocaleString([], {
      month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit',
    });
    const dist = settings.unit === 'mph'
      ? `${(s.distance_mi ?? 0).toFixed(2)} mi`
      : `${(s.distance_km ?? 0).toFixed(2)} km`;
    const avg = settings.unit === 'mph'
      ? `${(s.avg_speed_mph ?? 0).toFixed(1)} mph`
      : `${(s.avg_speed_kmh ?? 0).toFixed(1)} km/h`;
    const row = document.createElement('div');
    row.className = 'history-item';
    row.innerHTML = `
      <div class="history-meta">
        <strong>${formatTime(s.duration_sec)} &middot; ${dist} &middot; ${avg}</strong>
        <span class="history-date">${dt} &middot; ${s.calories} kcal &middot; ${s.steps} steps</span>
      </div>
      <div class="history-actions">
        <button class="btn-mini" data-tcx type="button" title="Export TCX">TCX</button>
        <button class="btn-del" data-del title="Delete" type="button">&times;</button>
      </div>
    `;
    row.querySelector('[data-tcx]').addEventListener('click', () => exportSessionTcx(s));
    row.querySelector('[data-del]').addEventListener('click', () => cmdDeleteSession(s.id));
    list.appendChild(row);
  });
}

function render() {
  el('speedUnit').textContent = settings.unit === 'mph' ? 'mph' : 'km/h';
  el('downStepLabel').textContent = settings.step.toFixed(1);
  el('upStepLabel').textContent = settings.step.toFixed(1);
  el('kbdHint').style.display = settings.keyboard ? 'block' : 'none';

  const slider = el('speedSlider');
  slider.min = String(currentMinDisplay());
  slider.max = String(currentMaxDisplay());
  slider.step = '0.1';

  renderDailyGoal();
  renderPrograms();

  if (!appState) {
    renderPresets();
    return;
  }

  const cs = appState.connection_state;
  const connected = cs === 'connected';
  const busy = cs === 'scanning' || cs === 'connecting';

  const dot = el('connDot');
  dot.className = 'dot' + (connected ? ' connected' : busy ? ' busy' : '');

  const modeTag = activeTransportMode === 'web-bluetooth' ? 'Direct BT' : 'Bridge';
  const connText = el('connText');
  if (connected) connText.textContent = `${appState.device_name || 'Connected'} · ${modeTag}`;
  else if (cs === 'scanning') connText.textContent = 'Scanning…';
  else if (cs === 'connecting') connText.textContent = 'Connecting…';
  else connText.textContent = `Disconnected · ${modeTag}`;

  const connBtn = el('connBtn');
  connBtn.disabled = busy;
  connBtn.textContent = connected ? 'Disconnect' : busy ? 'Working…' : 'Connect';
  connBtn.className = 'btn-conn' + (connected ? '' : ' primary');

  showAlert(appState.last_error);

  const st = appState.status;
  const beltState = st?.belt_state || 'offline';
  const pill = el('statePill');
  if (!connected) {
    pill.textContent = busy ? 'Connecting' : 'Disconnected';
    pill.className = 'state-pill' + (busy ? ' connecting' : '');
  } else {
    const labels = { running: 'Running', paused: 'Paused', starting: 'Starting', stopped: 'Stopped' };
    pill.textContent = labels[beltState] || beltState;
    pill.className = 'state-pill ' + beltState;
  }

  const dispSpeed = currentSpeedDisplay();
  el('speedVal').textContent = dispSpeed.toFixed(1);

  const targetDisp = currentTargetDisplay();
  if (connected && st && Math.abs(targetDisp - dispSpeed) >= 0.1) {
    el('targetNote').textContent = `Target: ${targetDisp.toFixed(1)} ${settings.unit === 'mph' ? 'mph' : 'km/h'}`;
  } else {
    el('targetNote').textContent = '';
  }

  if (!isDraggingSlider) {
    slider.value = String(Math.max(currentMinDisplay(), Math.min(currentMaxDisplay(), targetDisp)));
  }

  const controlsEnabled = connected && beltState !== 'starting';
  const hasActive = Boolean(appState.has_active_session) || beltState === 'running' || beltState === 'paused';
  el('downBtn').disabled = !controlsEnabled;
  el('upBtn').disabled = !controlsEnabled;
  slider.disabled = !controlsEnabled;
  el('startPauseBtn').disabled = !controlsEnabled;
  el('stopBtn').disabled = !connected || !hasActive;
  el('stopBtn').textContent = 'Stop';

  const spBtn = el('startPauseBtn');
  if (beltState === 'running') {
    spBtn.textContent = 'Pause';
    spBtn.className = 'btn-big btn-pause';
  } else if (beltState === 'paused') {
    spBtn.textContent = 'Resume';
    spBtn.className = 'btn-big btn-start';
  } else {
    spBtn.textContent = 'Start';
    spBtn.className = 'btn-big btn-start';
  }

  el('statTime').textContent = formatTime(st?.duration_sec || 0);
  el('statDist').textContent = settings.unit === 'mph'
    ? `${(st?.distance_mi ?? 0).toFixed(2)} mi`
    : `${(st?.distance_km ?? 0).toFixed(2)} km`;
  el('statCal').textContent = `${st?.calories ?? 0} kcal`;
  el('statSteps').textContent = String(st?.steps ?? 0);

  renderPresets();
  renderHistory(appState.sessions || []);
  syncWakeLock();

  if (appState.lan_url) {
    el('lanUrlNote').textContent = `Phone (same Wi-Fi): ${appState.lan_url}`;
  } else if (activeTransportMode === 'web-bluetooth') {
    el('lanUrlNote').textContent = 'Running standalone via Direct Web Bluetooth';
  }

  el('debugPre').textContent = JSON.stringify(
    {
      transport: activeTransportMode,
      connection_state: cs,
      device: appState.device_name,
      address: appState.device_address,
      serial: st?.serial,
      pad_unit_mode: st?.unit_mode,
      raw_hex: st?.raw_hex,
    },
    null,
    2
  );
}

// ------------------------------------------------------------------
// Settings Drawer
// ------------------------------------------------------------------

function openSettings() {
  syncSettingsUI();
  el('settingsBackdrop').classList.add('open');
}

function closeSettings() {
  el('settingsBackdrop').classList.remove('open');
}

function syncSettingsUI() {
  document.querySelectorAll('[data-set-unit]').forEach((b) => {
    b.classList.toggle('active', b.dataset.setUnit === settings.unit);
  });
  document.querySelectorAll('[data-set-step]').forEach((b) => {
    b.classList.toggle('active', Number(b.dataset.setStep) === settings.step);
  });
  document.querySelectorAll('[data-set-transport]').forEach((b) => {
    b.classList.toggle('active', b.dataset.setTransport === settings.transport);
  });

  el('goalTypeSelect').value = settings.goalType;
  el('goalValueInput').value = String(settings.goalValue);
  el('goalValueInput').style.display = settings.goalType === 'off' ? 'none' : 'block';

  el('chkKeyboard').checked = settings.keyboard;
  el('chkWakeLock').checked = settings.wakeLock;
  el('chkHaptics').checked = settings.haptics;

  const editor = el('presetEditor');
  const list = settings.unit === 'mph' ? settings.presetsMph : settings.presetsKmh;
  editor.innerHTML = '';
  list.forEach((item, idx) => {
    const row = document.createElement('div');
    row.className = 'preset-edit-row';
    row.innerHTML = `
      <input class="num" type="number" step="0.1" min="0.6" max="10" value="${item.speed}" />
      <input class="lbl" type="text" maxlength="10" placeholder="Label" value="${item.label || ''}" />
    `;
    const numIn = row.querySelector('.num');
    const lblIn = row.querySelector('.lbl');
    const update = () => {
      const v = parseFloat(numIn.value);
      if (!isNaN(v)) list[idx].speed = Math.round(v * 10) / 10;
      list[idx].label = lblIn.value.trim();
      saveSettings();
      renderPresets();
    };
    numIn.addEventListener('change', update);
    lblIn.addEventListener('input', update);
    editor.appendChild(row);
  });
}

// ------------------------------------------------------------------
// Transport Startup
// ------------------------------------------------------------------

function resolveTransport() {
  if (settings.transport === 'web-bluetooth') {
    activeTransportMode = 'web-bluetooth';
    appState = directBle.getSnapshot();
    render();
    return;
  }
  if (settings.transport === 'bridge' || bridgeAvailable) {
    activeTransportMode = 'bridge';
    connectWS();
    return;
  }
  // Auto fallback to Web Bluetooth when opened as static file / GitHub Pages
  if (location.protocol === 'file:' || (!bridgeAvailable && DirectBleTransport.isSupported())) {
    activeTransportMode = 'web-bluetooth';
    appState = directBle.getSnapshot();
    render();
  }
}

function connectWS() {
  if (ws && (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)) return;
  const proto = location.protocol === 'https:' ? 'wss:' : 'ws:';
  ws = new WebSocket(`${proto}//${location.host}/ws`);
  ws.onmessage = (evt) => {
    if (evt.data === 'pong') return;
    if (activeTransportMode !== 'bridge') return;
    try {
      appState = JSON.parse(evt.data);
      render();
    } catch {}
  };
  ws.onclose = () => {
    if (activeTransportMode === 'bridge') {
      setTimeout(connectWS, 1500);
    }
  };
}

async function init() {
  // Probe whether local FastAPI bridge is hosting this page
  if (location.protocol === 'http:' || location.protocol === 'https:') {
    try {
      const res = await fetch('/api/state', { cache: 'no-store' });
      if (res.ok) {
        bridgeAvailable = true;
        appState = await res.json();
      }
    } catch {
      bridgeAvailable = false;
    }
  }
  resolveTransport();
  render();
}

// ------------------------------------------------------------------
// Event Bindings
// ------------------------------------------------------------------

el('connBtn').addEventListener('click', () => {
  if (appState?.connection_state === 'connected') cmdDisconnect();
  else cmdConnect();
});

el('downBtn').addEventListener('click', () => cmdSpeed(currentTargetDisplay() - settings.step));
el('upBtn').addEventListener('click', () => cmdSpeed(currentTargetDisplay() + settings.step));

el('speedSlider').addEventListener('input', (e) => {
  isDraggingSlider = true;
  el('targetNote').textContent = `Set to: ${parseFloat(e.target.value).toFixed(1)} ${settings.unit === 'mph' ? 'mph' : 'km/h'}`;
});
el('speedSlider').addEventListener('change', (e) => {
  isDraggingSlider = false;
  cmdSpeed(parseFloat(e.target.value));
});

el('startPauseBtn').addEventListener('click', () => {
  if (appState?.status?.belt_state === 'running') cmdPause();
  else cmdStart();
});

el('stopBtn').addEventListener('click', () => cmdStop());
el('cancelProgramBtn').addEventListener('click', () => stopProgram());
el('exportCsvBtn').addEventListener('click', () => exportAllCsv());

el('settingsBtn').addEventListener('click', openSettings);
el('closeSettingsBtn').addEventListener('click', closeSettings);
el('settingsBackdrop').addEventListener('click', (e) => {
  if (e.target === el('settingsBackdrop')) closeSettings();
});

document.querySelectorAll('[data-set-unit]').forEach((btn) => {
  btn.addEventListener('click', () => {
    settings.unit = btn.dataset.setUnit;
    saveSettings();
    syncSettingsUI();
    render();
  });
});

document.querySelectorAll('[data-set-step]').forEach((btn) => {
  btn.addEventListener('click', () => {
    settings.step = Number(btn.dataset.setStep);
    saveSettings();
    syncSettingsUI();
    render();
  });
});

document.querySelectorAll('[data-set-transport]').forEach((btn) => {
  btn.addEventListener('click', () => {
    settings.transport = btn.dataset.setTransport;
    saveSettings();
    syncSettingsUI();
    resolveTransport();
  });
});

el('goalTypeSelect').addEventListener('change', (e) => {
  settings.goalType = e.target.value;
  if (settings.goalType === 'duration' && settings.goalValue < 10) settings.goalValue = 45;
  if (settings.goalType === 'distance' && settings.goalValue > 15) settings.goalValue = 2.0;
  saveSettings();
  syncSettingsUI();
  renderDailyGoal();
});

el('goalValueInput').addEventListener('change', (e) => {
  const v = parseFloat(e.target.value);
  if (!isNaN(v) && v > 0) {
    settings.goalValue = v;
    saveSettings();
    renderDailyGoal();
  }
});

el('chkKeyboard').addEventListener('change', (e) => {
  settings.keyboard = e.target.checked;
  saveSettings();
  render();
});
el('chkWakeLock').addEventListener('change', (e) => {
  settings.wakeLock = e.target.checked;
  saveSettings();
  syncWakeLock();
});
el('chkHaptics').addEventListener('change', (e) => {
  settings.haptics = e.target.checked;
  saveSettings();
});

el('resetPresetsBtn').addEventListener('click', () => {
  settings.presetsMph = structuredClone(DEFAULT_SETTINGS.presetsMph);
  settings.presetsKmh = structuredClone(DEFAULT_SETTINGS.presetsKmh);
  saveSettings();
  syncSettingsUI();
  renderPresets();
});

// Keyboard shortcuts for standing desk mode
window.addEventListener('keydown', (e) => {
  if (!settings.keyboard) return;
  if (e.target.tagName === 'INPUT' || e.target.tagName === 'SELECT' || e.target.tagName === 'TEXTAREA') return;
  if (appState?.connection_state !== 'connected') return;

  if (e.key === 'ArrowUp' || e.key === '+' || e.key === '=') {
    e.preventDefault();
    cmdSpeed(currentTargetDisplay() + settings.step);
  } else if (e.key === 'ArrowDown' || e.key === '-') {
    e.preventDefault();
    cmdSpeed(currentTargetDisplay() - settings.step);
  } else if (e.code === 'Space') {
    e.preventDefault();
    if (appState?.status?.belt_state === 'running') cmdPause();
    else cmdStart();
  }
});

init();
