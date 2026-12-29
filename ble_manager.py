"""Async BLE manager for PitPat / DeerRun walking pad."""

from __future__ import annotations

import asyncio
import json
import logging
import time
from collections.abc import Callable
from pathlib import Path
from typing import Any

from bleak import BleakClient, BleakError, BleakScanner
from bleak.backends.device import BLEDevice

from protocol import (
    CHAR_NOTIFY_UUID,
    CHAR_WRITE_UUID,
    CMD_PAUSE,
    CMD_START_SET_SPEED,
    CMD_STOP,
    HEARTBEAT_PACKET,
    KMH_PER_MPH,
    SERVICE_UUID,
    BeltState,
    TreadmillStatus,
    make_command_packet,
    parse_notification,
)

logger = logging.getLogger("deerrun.ble")

SESSIONS_FILE = Path(__file__).parent / "sessions.json"
NAME_KEYWORDS = ("pitpat", "deerrun", "superun", "walkingpad")


class TreadmillManager:
    """Manages BLE discovery, connection, telemetry, commands, and local workout history."""

    def __init__(self) -> None:
        self._client: BleakClient | None = None
        self._device: BLEDevice | None = None
        self._device_name: str | None = None
        self._device_address: str | None = None

        self._connection_state: str = "disconnected"  # disconnected | scanning | connecting | connected
        self._last_error: str | None = None
        self._status: TreadmillStatus | None = None

        self._pending_packet: bytes | None = None
        self._write_lock = asyncio.Lock()
        self._connect_lock = asyncio.Lock()
        self._loop: asyncio.AbstractEventLoop | None = None
        self._heartbeat_task: asyncio.Task | None = None
        self._last_notify_at: float = 0.0

        self._listeners: set[Callable[[dict[str, Any]], Any]] = set()
        self._active_session: dict[str, Any] | None = None
        self._sessions: list[dict[str, Any]] = self._load_sessions()

    # ------------------------------------------------------------------
    # State & Listeners
    # ------------------------------------------------------------------

    def add_listener(self, cb: Callable[[dict[str, Any]], Any]) -> None:
        self._listeners.add(cb)

    def remove_listener(self, cb: Callable[[dict[str, Any]], Any]) -> None:
        self._listeners.discard(cb)

    def get_snapshot(self) -> dict[str, Any]:
        return {
            "connection_state": self._connection_state,
            "device_name": self._device_name,
            "device_address": self._device_address,
            "last_error": self._last_error,
            "status": self._status.to_dict() if self._status else None,
            "has_active_session": self._active_session is not None,
            "sessions": self._sessions[:30],
        }

    def _broadcast(self) -> None:
        payload = self.get_snapshot()
        for cb in list(self._listeners):
            try:
                res = cb(payload)
                if asyncio.iscoroutine(res) and self._loop:
                    self._loop.create_task(res)
            except Exception:
                logger.exception("Listener error")

    # ------------------------------------------------------------------
    # Session History Persistence
    # ------------------------------------------------------------------

    def _load_sessions(self) -> list[dict[str, Any]]:
        if not SESSIONS_FILE.exists():
            return []
        try:
            data = json.loads(SESSIONS_FILE.read_text())
            return data if isinstance(data, list) else []
        except Exception:
            return []

    def _save_sessions(self) -> None:
        try:
            SESSIONS_FILE.write_text(json.dumps(self._sessions[:200], indent=2))
        except Exception:
            logger.exception("Failed to save sessions.json")

    def delete_session(self, session_id: str) -> None:
        self._sessions = [s for s in self._sessions if s.get("id") != session_id]
        self._save_sessions()
        self._broadcast()

    def _track_session(self, status: TreadmillStatus) -> None:
        if status.belt_state == BeltState.RUNNING:
            if self._active_session is None:
                self._active_session = {
                    "id": str(int(time.time() * 1000)),
                    "started_at": time.time(),
                    "duration_sec": status.duration_sec,
                    "distance_km": status.distance_km,
                    "distance_mi": round(status.distance_km / KMH_PER_MPH, 3),
                    "calories": status.calories,
                    "steps": status.steps,
                    "speed_sum_kmh": status.speed_kmh,
                    "speed_samples": 1,
                    "avg_speed_kmh": status.speed_kmh,
                    "avg_speed_mph": round(status.speed_kmh / KMH_PER_MPH, 2),
                }
            else:
                s = self._active_session
                s["duration_sec"] = max(s["duration_sec"], status.duration_sec)
                s["distance_km"] = max(s["distance_km"], status.distance_km)
                s["distance_mi"] = round(s["distance_km"] / KMH_PER_MPH, 3)
                s["calories"] = max(s["calories"], status.calories)
                s["steps"] = max(s["steps"], status.steps)
                if status.speed_kmh > 0:
                    s["speed_sum_kmh"] += status.speed_kmh
                    s["speed_samples"] += 1
                    s["avg_speed_kmh"] = round(s["speed_sum_kmh"] / s["speed_samples"], 2)
                    s["avg_speed_mph"] = round(s["avg_speed_kmh"] / KMH_PER_MPH, 2)
        elif status.belt_state == BeltState.STOPPED and self._active_session is not None:
            self._finalize_session()

    def _finalize_session(self) -> None:
        if self._active_session is None:
            return
        s = self._active_session
        self._active_session = None
        if s["duration_sec"] >= 5 or s["distance_km"] >= 0.005:
            record = {
                "id": s["id"],
                "started_at": s["started_at"],
                "ended_at": time.time(),
                "duration_sec": s["duration_sec"],
                "distance_km": round(s["distance_km"], 3),
                "distance_mi": round(s["distance_mi"], 3),
                "calories": s["calories"],
                "steps": s["steps"],
                "avg_speed_kmh": s["avg_speed_kmh"],
                "avg_speed_mph": s["avg_speed_mph"],
            }
            self._sessions.insert(0, record)
            self._save_sessions()

    # ------------------------------------------------------------------
    # Discovery & Connection
    # ------------------------------------------------------------------

    async def scan(self, timeout: float = 6.0) -> list[dict[str, Any]]:
        self._loop = asyncio.get_running_loop()
        prev_state = self._connection_state
        if self._connection_state == "disconnected":
            self._connection_state = "scanning"
            self._last_error = None
            self._broadcast()

        try:
            discovered = await BleakScanner.discover(timeout=timeout, return_adv=True)
            results = []
            for addr, (dev, adv) in discovered.items():
                name = dev.name or adv.local_name or ""
                uuids = [u.lower() for u in (adv.service_uuids or [])]
                is_pitpat = SERVICE_UUID in uuids or any(k in name.lower() for k in NAME_KEYWORDS)
                if is_pitpat:
                    results.append({
                        "address": addr,
                        "name": name or "PitPat Walking Pad",
                        "rssi": adv.rssi,
                        "service_uuids": uuids,
                        "_device": dev,
                    })
            results.sort(key=lambda r: r["rssi"] if r["rssi"] is not None else -999, reverse=True)
            return results
        except Exception as exc:
            self._last_error = f"Bluetooth scan failed: {exc}"
            logger.exception("BLE scan failed")
            return []
        finally:
            if self._connection_state == "scanning":
                self._connection_state = prev_state
                self._broadcast()

    async def connect(self, address: str | None = None) -> dict[str, Any]:
        self._loop = asyncio.get_running_loop()
        async with self._connect_lock:
            if self._client and self._client.is_connected:
                return self.get_snapshot()

            self._connection_state = "scanning"
            self._last_error = None
            self._broadcast()

            target_dev: BLEDevice | None = None
            target_name: str | None = None

            found = await self.scan(timeout=6.0)
            if address:
                for item in found:
                    if item["address"].lower() == address.lower():
                        target_dev = item["_device"]
                        target_name = item["name"]
                        break
            elif found:
                target_dev = found[0]["_device"]
                target_name = found[0]["name"]

            if target_dev is None:
                self._connection_state = "disconnected"
                self._last_error = (
                    "Walking pad not found. Make sure it's powered on and the PitPat phone app is closed."
                )
                self._broadcast()
                return self.get_snapshot()

            self._connection_state = "connecting"
            self._device = target_dev
            self._device_name = target_name
            self._device_address = target_dev.address
            self._broadcast()

            try:
                client = BleakClient(
                    target_dev,
                    timeout=15.0,
                    disconnected_callback=self._on_disconnect,
                )
                await client.connect()
                await client.start_notify(CHAR_NOTIFY_UUID, self._on_notification)
                self._client = client
                self._connection_state = "connected"
                self._last_error = None
                self._last_notify_at = time.monotonic()
                self._start_heartbeat_loop()
                logger.info("Connected to %s (%s)", target_name, target_dev.address)
            except Exception as exc:
                logger.exception("BLE connect error")
                self._client = None
                self._connection_state = "disconnected"
                self._last_error = f"Could not connect: {exc}"

            self._broadcast()
            return self.get_snapshot()

    async def disconnect(self) -> dict[str, Any]:
        async with self._connect_lock:
            self._stop_heartbeat_loop()
            self._finalize_session()
            if self._client is not None:
                try:
                    await self._client.disconnect()
                except Exception:
                    pass
                self._client = None
            self._connection_state = "disconnected"
            self._status = None
            self._pending_packet = None
            self._broadcast()
            return self.get_snapshot()

    def _on_disconnect(self, _client: BleakClient) -> None:
        logger.warning("Walking pad disconnected")
        self._stop_heartbeat_loop()
        self._finalize_session()
        self._client = None
        self._connection_state = "disconnected"
        self._pending_packet = None
        self._broadcast()

    def _start_heartbeat_loop(self) -> None:
        self._stop_heartbeat_loop()
        if self._loop:
            self._heartbeat_task = self._loop.create_task(self._heartbeat_loop())

    def _stop_heartbeat_loop(self) -> None:
        if self._heartbeat_task is not None:
            self._heartbeat_task.cancel()
            self._heartbeat_task = None

    async def _heartbeat_loop(self) -> None:
        try:
            while self._client and self._client.is_connected:
                await asyncio.sleep(2.0)
                if not self._client or not self._client.is_connected:
                    break
                # Poll the pad if it hasn't sent a notification recently
                if time.monotonic() - self._last_notify_at >= 1.8:
                    await self._flush_next_write()
        except asyncio.CancelledError:
            pass

    # ------------------------------------------------------------------
    # Notifications & Heartbeat / Command Dispatch
    # ------------------------------------------------------------------

    def _on_notification(self, _sender: Any, data: bytearray) -> None:
        self._last_notify_at = time.monotonic()
        status = parse_notification(data)
        if status is not None:
            self._status = status
            self._track_session(status)
            self._broadcast()
        else:
            logger.info("Unparsed BLE packet (%d bytes): %s", len(data), bytes(data).hex())

        if self._loop and self._client and self._client.is_connected:
            self._loop.create_task(self._flush_next_write())

    async def _flush_next_write(self) -> None:
        if self._write_lock.locked():
            return
        async with self._write_lock:
            if not self._client or not self._client.is_connected:
                return
            packet = self._pending_packet if self._pending_packet is not None else HEARTBEAT_PACKET
            is_cmd = self._pending_packet is not None
            try:
                await self._client.write_gatt_char(CHAR_WRITE_UUID, packet, response=True)
                if is_cmd:
                    self._pending_packet = None
            except BleakError as exc:
                logger.warning("BLE write failed: %s", exc)
                self._last_error = f"BLE write failed: {exc}"

    async def _send_command(self, packet: bytes) -> None:
        if not self._client or not self._client.is_connected:
            raise RuntimeError("Not connected to walking pad")
        self._pending_packet = packet
        # Write immediately for snappy UI response (also falls back to notify tick if lock is busy)
        async with self._write_lock:
            if not self._client or not self._client.is_connected:
                raise RuntimeError("Walking pad disconnected")
            await self._client.write_gatt_char(CHAR_WRITE_UUID, packet, response=True)
            self._pending_packet = None

    # ------------------------------------------------------------------
    # Public Controls
    # ------------------------------------------------------------------

    def _is_mph_display(self) -> bool:
        if self._status is not None:
            return self._status.unit_mode == "mph"
        return True

    async def start(self, speed_kmh: float | None = None, mph_display: bool | None = None) -> None:
        mph = self._is_mph_display() if mph_display is None else mph_display
        spd = speed_kmh if speed_kmh is not None else 0.0
        pkt = make_command_packet(CMD_START_SET_SPEED, spd, mph_display=mph)
        await self._send_command(pkt)

    async def pause(self, mph_display: bool | None = None) -> None:
        mph = self._is_mph_display() if mph_display is None else mph_display
        pkt = make_command_packet(CMD_PAUSE, 0.0, mph_display=mph)
        await self._send_command(pkt)

    async def stop(self, mph_display: bool | None = None) -> None:
        mph = self._is_mph_display() if mph_display is None else mph_display
        pkt = make_command_packet(CMD_STOP, 0.0, mph_display=mph)
        await self._send_command(pkt)
        self._finalize_session()
        if self._status is not None:
            self._status = TreadmillStatus(
                belt_state=BeltState.STOPPED,
                speed_kmh=0.0,
                target_speed_kmh=0.0,
                distance_km=self._status.distance_km,
                steps=self._status.steps,
                calories=self._status.calories,
                duration_sec=self._status.duration_sec,
                unit_mode=self._status.unit_mode,
                max_speed_kmh=self._status.max_speed_kmh,
                serial=self._status.serial,
                raw_hex=self._status.raw_hex,
                timestamp=time.time(),
            )
        self._broadcast()

    async def set_speed(self, speed_kmh: float, mph_display: bool | None = None) -> None:
        mph = self._is_mph_display() if mph_display is None else mph_display
        pkt = make_command_packet(CMD_START_SET_SPEED, speed_kmh, mph_display=mph)
        await self._send_command(pkt)
