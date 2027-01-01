// Shared browser protocol & Direct Web Bluetooth client
// Supports PitPat/DeerRun (0xFBA0, 0x66 & 0x67 frames) and standard FTMS (0x1826).

export const KMH_PER_MPH = 1.609344;
export const PITPAT_SERVICE = '0000fba0-0000-1000-8000-00805f9b34fb';
export const PITPAT_WRITE = '0000fba1-0000-1000-8000-00805f9b34fb';
export const PITPAT_NOTIFY = '0000fba2-0000-1000-8000-00805f9b34fb';
export const FTMS_SERVICE = 0x1826;
export const FTMS_TREADMILL_DATA = 0x2acd;
export const FTMS_CONTROL_POINT = 0x2ad9;

export const HEARTBEAT = new Uint8Array([0x6a, 0x05, 0xfd, 0xf8, 0x43]);
const DEFAULT_USER_ID = 58965456623n;

export const CMD_STOP = 0;
export const CMD_PAUSE = 2;
export const CMD_START_SET_SPEED = 4;

export function makePitPatPacket(command, speedKmh = 0, mphDisplay = true, weightKg = 80) {
  let clamped = speedKmh;
  if (clamped > 0) clamped = Math.max(1.0, Math.min(6.0, clamped));
  const speedMkph = Math.round(clamped * 1000);

  const arr = new Uint8Array(23);
  arr[0] = 0x6a;
  arr[1] = 0x17;
  arr[6] = (speedMkph >> 8) & 0xff;
  arr[7] = speedMkph & 0xff;
  arr[8] = speedMkph !== 0 ? 5 : 1;
  arr[9] = 0;
  arr[10] = Math.max(30, Math.min(200, Math.round(weightKg)));
  arr[11] = 0;
  arr[12] = (command & 0xf7) | (mphDisplay ? 0x08 : 0x00);

  for (let i = 0; i < 8; i++) {
    arr[13 + i] = Number((DEFAULT_USER_ID >> BigInt(56 - i * 8)) & 0xffn);
  }
  let xor = 0;
  for (let i = 1; i <= 20; i++) xor ^= arr[i];
  arr[21] = xor;
  arr[22] = 0x43;
  return arr;
}

export function parsePitPatNotification(dataView) {
  const len = dataView.byteLength;
  if (len < 31) return null;
  const header = dataView.getUint8(0);
  if ((header !== 0x66 && header !== 0x67) || dataView.getUint8(len - 1) !== 0x43) {
    return null;
  }
  let xor = 0;
  for (let i = 1; i < len - 2; i++) xor ^= dataView.getUint8(i);
  if (xor !== dataView.getUint8(len - 2)) return null;

  const speedKmh = dataView.getUint16(3, false) / 1000;
  const targetSpeedKmh = dataView.getUint16(5, false) / 1000;
  const distanceKm = dataView.getUint32(7, false) / 1000;
  const steps = dataView.getUint32(14, false);
  const calories = dataView.getUint16(18, false);
  const durationSec = Math.floor(dataView.getUint32(20, false) / 1000);

  const flags = dataView.getUint8(26);
  const unitMode = (flags & 0x80) ? 'mph' : 'kmh';
  const runningBits = flags & 0x18;
  let beltState = 'stopped';
  if (runningBits === 0x18) beltState = 'starting';
  else if (runningBits === 0x08) beltState = 'running';
  else if (runningBits === 0x10) beltState = 'paused';

  let maxSpeedKmh = 6.0;
  if (len >= 29) {
    const rawMax = dataView.getUint16(27, false);
    if (rawMax >= 2000 && rawMax <= 20000) maxSpeedKmh = rawMax / 1000;
  }

  let serial = '';
  if (header === 0x66 && len >= 48) {
    let s = '';
    for (let i = 32; i < 48; i++) {
      const c = dataView.getUint8(i);
      if (c >= 32 && c < 127) s += String.fromCharCode(c);
    }
    serial = s.trim();
  }

  const hex = Array.from(new Uint8Array(dataView.buffer, dataView.byteOffset, len))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');

  return {
    belt_state: beltState,
    speed_kmh: Number(speedKmh.toFixed(3)),
    target_speed_kmh: Number(targetSpeedKmh.toFixed(3)),
    speed_mph: Number((speedKmh / KMH_PER_MPH).toFixed(2)),
    target_speed_mph: Number((targetSpeedKmh / KMH_PER_MPH).toFixed(2)),
    distance_km: Number(distanceKm.toFixed(3)),
    distance_mi: Number((distanceKm / KMH_PER_MPH).toFixed(3)),
    steps,
    calories,
    duration_sec: durationSec,
    unit_mode: unitMode,
    max_speed_kmh: Number(maxSpeedKmh.toFixed(2)),
    max_speed_mph: Number((maxSpeedKmh / KMH_PER_MPH).toFixed(1)),
    serial,
    raw_hex: hex,
    timestamp: Date.now() / 1000,
  };
}

export function parseFtmsNotification(dataView, prevStatus) {
  if (dataView.byteLength < 4) return null;
  const flags = dataView.getUint16(0, true);
  let offset = 2;
  let speedKmh = 0;
  if ((flags & 0x0001) === 0) {
    speedKmh = dataView.getUint16(offset, true) / 100;
    offset += 2;
  }
  if (flags & 0x0002) offset += 2; // avg speed
  let distanceKm = prevStatus?.distance_km || 0;
  if (flags & 0x0004 && offset + 3 <= dataView.byteLength) {
    const meters =
      dataView.getUint8(offset) |
      (dataView.getUint8(offset + 1) << 8) |
      (dataView.getUint8(offset + 2) << 16);
    distanceKm = meters / 1000;
    offset += 3;
  }
  if (flags & 0x0008) offset += 4; // inclination + ramp
  if (flags & 0x0010) offset += 4; // elevation gain
  if (flags & 0x0020) offset += 1; // instantaneous pace
  if (flags & 0x0040) offset += 1; // average pace
  let calories = prevStatus?.calories || 0;
  if (flags & 0x0080 && offset + 5 <= dataView.byteLength) {
    calories = dataView.getUint16(offset, true);
    offset += 5;
  }
  if (flags & 0x0100) offset += 1; // heart rate
  if (flags & 0x0200) offset += 1; // metabolic equivalent
  let durationSec = prevStatus?.duration_sec || 0;
  if (flags & 0x0400 && offset + 2 <= dataView.byteLength) {
    durationSec = dataView.getUint16(offset, true);
    offset += 2;
  }

  const beltState = speedKmh > 0.05 ? 'running' : 'stopped';
  return {
    belt_state: beltState,
    speed_kmh: Number(speedKmh.toFixed(3)),
    target_speed_kmh: Number(speedKmh.toFixed(3)),
    speed_mph: Number((speedKmh / KMH_PER_MPH).toFixed(2)),
    target_speed_mph: Number((speedKmh / KMH_PER_MPH).toFixed(2)),
    distance_km: Number(distanceKm.toFixed(3)),
    distance_mi: Number((distanceKm / KMH_PER_MPH).toFixed(3)),
    steps: prevStatus?.steps || 0,
    calories,
    duration_sec: durationSec,
    unit_mode: 'mph',
    max_speed_kmh: 6.0,
    max_speed_mph: 3.7,
    serial: 'FTMS',
    raw_hex: '',
    timestamp: Date.now() / 1000,
  };
}

export class DirectBleTransport {
  constructor(onStateChange) {
    this.onStateChange = onStateChange;
    this.device = null;
    this.server = null;
    this.protocol = null; // 'pitpat' | 'ftms'
    this.writeChar = null;
    this.notifyChar = null;
    this.connectionState = 'disconnected';
    this.lastError = null;
    this.status = null;
    this.activeSession = null;
    this.sessions = this._loadSessions();
    this.heartbeatTimer = null;
    this.lastNotifyAt = 0;
    this.writing = false;
  }

  static isSupported() {
    return typeof navigator !== 'undefined' && 'bluetooth' in navigator;
  }

  _loadSessions() {
    try {
      const parsed = JSON.parse(localStorage.getItem('deerrun_local_sessions') || '[]');
      return Array.isArray(parsed) ? parsed : [];
    } catch {
      return [];
    }
  }

  _saveSessions() {
    localStorage.setItem('deerrun_local_sessions', JSON.stringify(this.sessions.slice(0, 200)));
  }

  getSnapshot() {
    return {
      connection_state: this.connectionState,
      device_name: this.device?.name || null,
      device_address: this.device?.id || null,
      last_error: this.lastError,
      status: this.status,
      has_active_session: this.activeSession !== null,
      sessions: this.sessions.slice(0, 30),
      transport: 'web-bluetooth',
      protocol: this.protocol,
    };
  }

  _emit() {
    this.onStateChange(this.getSnapshot());
  }

  async connect() {
    if (!DirectBleTransport.isSupported()) {
      this.lastError = 'Web Bluetooth is not supported in this browser. Use Chrome/Edge/Brave, or switch to Local Bridge mode.';
      this._emit();
      return;
    }
    this.connectionState = 'scanning';
    this.lastError = null;
    this._emit();

    try {
      const dev = await navigator.bluetooth.requestDevice({
        filters: [
          { services: [PITPAT_SERVICE] },
          { services: [FTMS_SERVICE] },
          { namePrefix: 'PitPat' },
          { namePrefix: 'DeerRun' },
          { namePrefix: 'SupeRun' },
        ],
        optionalServices: [PITPAT_SERVICE, FTMS_SERVICE],
      });

      this.device = dev;
      this.connectionState = 'connecting';
      this._emit();

      dev.addEventListener('gattserverdisconnected', () => this._onDisconnected());
      this.server = await dev.gatt.connect();

      // Try PitPat 0xFBA0 first, then FTMS 0x1826
      try {
        const svc = await this.server.getPrimaryService(PITPAT_SERVICE);
        this.writeChar = await svc.getCharacteristic(PITPAT_WRITE);
        this.notifyChar = await svc.getCharacteristic(PITPAT_NOTIFY);
        this.protocol = 'pitpat';
      } catch {
        const svc = await this.server.getPrimaryService(FTMS_SERVICE);
        this.notifyChar = await svc.getCharacteristic(FTMS_TREADMILL_DATA);
        this.writeChar = await svc.getCharacteristic(FTMS_CONTROL_POINT);
        this.protocol = 'ftms';
        // Request FTMS control (opcode 0x00)
        await this.writeChar.writeValue(new Uint8Array([0x00]));
      }

      await this.notifyChar.startNotifications();
      this.notifyChar.addEventListener('characteristicvaluechanged', (evt) => this._onNotify(evt));

      this.connectionState = 'connected';
      this.lastNotifyAt = Date.now();
      if (this.protocol === 'pitpat') {
        this.heartbeatTimer = setInterval(() => {
          if (this.connectionState === 'connected' && Date.now() - this.lastNotifyAt >= 1800) {
            this._writeRaw(HEARTBEAT);
          }
        }, 2000);
      }
      this._emit();
    } catch (err) {
      this.connectionState = 'disconnected';
      if (err?.name !== 'NotFoundError') {
        this.lastError = `Bluetooth error: ${err.message || err}`;
      }
      this._emit();
    }
  }

  async disconnect() {
    this._finalizeSession();
    if (this.heartbeatTimer) {
      clearInterval(this.heartbeatTimer);
      this.heartbeatTimer = null;
    }
    if (this.device?.gatt?.connected) {
      this.device.gatt.disconnect();
    }
    this.connectionState = 'disconnected';
    this.status = null;
    this._emit();
  }

  _onDisconnected() {
    this._finalizeSession();
    if (this.heartbeatTimer) {
      clearInterval(this.heartbeatTimer);
      this.heartbeatTimer = null;
    }
    this.connectionState = 'disconnected';
    this._emit();
  }

  _onNotify(evt) {
    this.lastNotifyAt = Date.now();
    const dv = evt.target.value;
    const parsed =
      this.protocol === 'ftms'
        ? parseFtmsNotification(dv, this.status)
        : parsePitPatNotification(dv);

    if (parsed) {
      if (!parsed.serial && this.status?.serial) parsed.serial = this.status.serial;
      this.status = parsed;
      this._trackSession(parsed);
      this._emit();
    }
    if (this.protocol === 'pitpat') {
      this._writeRaw(HEARTBEAT);
    }
  }

  async _writeRaw(bytes) {
    if (!this.writeChar || this.writing) return;
    this.writing = true;
    try {
      await this.writeChar.writeValue(bytes);
    } catch (err) {
      this.lastError = `Write failed: ${err.message || err}`;
    } finally {
      this.writing = false;
    }
  }

  async start(mphDisplay = true) {
    if (this.protocol === 'ftms') {
      await this._writeRaw(new Uint8Array([0x07]));
    } else {
      await this._writeRaw(makePitPatPacket(CMD_START_SET_SPEED, 0, mphDisplay));
    }
  }

  async pause(mphDisplay = true) {
    if (this.protocol === 'ftms') {
      await this._writeRaw(new Uint8Array([0x08, 0x02]));
    } else {
      await this._writeRaw(makePitPatPacket(CMD_PAUSE, 0, mphDisplay));
    }
  }

  async stop(mphDisplay = true) {
    if (this.protocol === 'ftms') {
      await this._writeRaw(new Uint8Array([0x08, 0x01]));
    } else {
      await this._writeRaw(makePitPatPacket(CMD_STOP, 0, mphDisplay));
    }
    this._finalizeSession();
    if (this.status) {
      this.status = { ...this.status, belt_state: 'stopped', speed_kmh: 0, speed_mph: 0, target_speed_kmh: 0, target_speed_mph: 0 };
    }
    this._emit();
  }

  async setSpeedKmh(speedKmh, mphDisplay = true) {
    if (this.protocol === 'ftms') {
      const val = Math.round(speedKmh * 100);
      await this._writeRaw(new Uint8Array([0x02, val & 0xff, (val >> 8) & 0xff]));
    } else {
      await this._writeRaw(makePitPatPacket(CMD_START_SET_SPEED, speedKmh, mphDisplay));
    }
  }

  deleteSession(id) {
    this.sessions = this.sessions.filter((s) => s.id !== id);
    this._saveSessions();
    this._emit();
  }

  _trackSession(st) {
    if (st.belt_state === 'running') {
      if (!this.activeSession) {
        this.activeSession = {
          id: String(Date.now()),
          started_at: Date.now() / 1000,
          duration_sec: st.duration_sec,
          distance_km: st.distance_km,
          distance_mi: st.distance_mi,
          calories: st.calories,
          steps: st.steps,
          speed_sum: st.speed_kmh,
          samples: 1,
          avg_speed_kmh: st.speed_kmh,
          avg_speed_mph: st.speed_mph,
        };
      } else {
        const s = this.activeSession;
        s.duration_sec = Math.max(s.duration_sec, st.duration_sec);
        s.distance_km = Math.max(s.distance_km, st.distance_km);
        s.distance_mi = Number((s.distance_km / KMH_PER_MPH).toFixed(3));
        s.calories = Math.max(s.calories, st.calories);
        s.steps = Math.max(s.steps, st.steps);
        if (st.speed_kmh > 0) {
          s.speed_sum += st.speed_kmh;
          s.samples += 1;
          s.avg_speed_kmh = Number((s.speed_sum / s.samples).toFixed(2));
          s.avg_speed_mph = Number((s.avg_speed_kmh / KMH_PER_MPH).toFixed(2));
        }
      }
    } else if (st.belt_state === 'stopped' && this.activeSession) {
      this._finalizeSession();
    }
  }

  _finalizeSession() {
    if (!this.activeSession) return;
    const s = this.activeSession;
    this.activeSession = null;
    if (s.duration_sec >= 5 || s.distance_km >= 0.005) {
      this.sessions.unshift({
        id: s.id,
        started_at: s.started_at,
        ended_at: Date.now() / 1000,
        duration_sec: s.duration_sec,
        distance_km: Number(s.distance_km.toFixed(3)),
        distance_mi: Number(s.distance_mi.toFixed(3)),
        calories: s.calories,
        steps: s.steps,
        avg_speed_kmh: s.avg_speed_kmh,
        avg_speed_mph: s.avg_speed_mph,
      });
      this._saveSessions();
    }
  }
}
