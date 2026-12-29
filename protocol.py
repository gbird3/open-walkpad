"""PitPat / DeerRun (0xFBA0) BLE protocol encoder and decoder."""

from __future__ import annotations

import struct
import time
from dataclasses import asdict, dataclass
from enum import StrEnum

SERVICE_UUID = "0000fba0-0000-1000-8000-00805f9b34fb"
CHAR_WRITE_UUID = "0000fba1-0000-1000-8000-00805f9b34fb"
CHAR_NOTIFY_UUID = "0000fba2-0000-1000-8000-00805f9b34fb"

HEARTBEAT_PACKET = bytes([0x6A, 0x05, 0xFD, 0xF8, 0x43])

CMD_STOP = 0
CMD_PAUSE = 2
CMD_START_SET_SPEED = 4

DEFAULT_USER_ID = 58965456623
KMH_PER_MPH = 1.609344

MIN_SPEED_KMH = 1.0
MAX_SPEED_KMH = 6.0


class BeltState(StrEnum):
    STOPPED = "stopped"
    STARTING = "starting"
    RUNNING = "running"
    PAUSED = "paused"


@dataclass
class TreadmillStatus:
    belt_state: BeltState
    speed_kmh: float
    target_speed_kmh: float
    distance_km: float
    steps: int
    calories: int
    duration_sec: int
    unit_mode: str  # "mph" or "kmh"
    max_speed_kmh: float
    serial: str
    raw_hex: str
    timestamp: float

    def to_dict(self) -> dict:
        d = asdict(self)
        d["belt_state"] = self.belt_state.value
        d["speed_mph"] = round(self.speed_kmh / KMH_PER_MPH, 2)
        d["target_speed_mph"] = round(self.target_speed_kmh / KMH_PER_MPH, 2)
        d["distance_mi"] = round(self.distance_km / KMH_PER_MPH, 3)
        d["max_speed_mph"] = round(self.max_speed_kmh / KMH_PER_MPH, 1)
        return d


def make_command_packet(
    command: int,
    speed_kmh: float = 0.0,
    *,
    mph_display: bool = True,
    weight_kg: int = 80,
    user_id: int = DEFAULT_USER_ID,
) -> bytes:
    """Build a 23-byte PitPat command packet for 0xFBA1.

    speed_kmh is encoded in thousandths of km/h (e.g. 2.4 km/h -> 2400).
    """
    if speed_kmh > 0:
        speed_kmh = max(MIN_SPEED_KMH, min(MAX_SPEED_KMH, speed_kmh))
    speed_mkph = int(round(speed_kmh * 1000))

    packet = bytearray(23)
    packet[0] = 0x6A
    packet[1] = 0x17
    packet[6] = (speed_mkph >> 8) & 0xFF
    packet[7] = speed_mkph & 0xFF
    packet[8] = 5 if speed_mkph != 0 else 1
    packet[9] = 0  # incline
    packet[10] = max(30, min(200, int(weight_kg)))
    packet[11] = 0

    cmd_byte = (command & 0xF7) | (0x08 if mph_display else 0x00)
    packet[12] = cmd_byte

    for i in range(8):
        packet[13 + i] = (user_id >> (56 - i * 8)) & 0xFF

    checksum = 0
    for i in range(1, 21):
        checksum ^= packet[i]
    packet[21] = checksum
    packet[22] = 0x43
    return bytes(packet)


def parse_notification(data: bytes | bytearray) -> TreadmillStatus | None:
    """Parse a 31+ byte telemetry notification from 0xFBA2 (0x66 or 0x67 frames)."""
    if len(data) < 31 or data[0] not in (0x66, 0x67) or data[-1] != 0x43:
        return None

    # Verify XOR checksum over bytes [1:-2]
    checksum = 0
    for b in data[1:-2]:
        checksum ^= b
    if checksum != data[-2]:
        return None

    current_speed_kmh = struct.unpack_from(">H", data, 3)[0] / 1000.0
    target_speed_kmh = struct.unpack_from(">H", data, 5)[0] / 1000.0
    distance_km = struct.unpack_from(">I", data, 7)[0] / 1000.0
    steps = struct.unpack_from(">I", data, 14)[0]
    calories = struct.unpack_from(">H", data, 18)[0]
    duration_sec = struct.unpack_from(">I", data, 20)[0] // 1000

    flags = data[26]
    unit_mode = "mph" if (flags & 0x80) else "kmh"
    running_bits = flags & 0x18

    if running_bits == 0x18:
        belt_state = BeltState.STARTING
    elif running_bits == 0x08:
        belt_state = BeltState.RUNNING
    elif running_bits == 0x10:
        belt_state = BeltState.PAUSED
    else:
        belt_state = BeltState.STOPPED

    max_speed_kmh = MAX_SPEED_KMH
    if len(data) >= 29:
        raw_max = struct.unpack_from(">H", data, 27)[0]
        if 2000 <= raw_max <= 20000:
            max_speed_kmh = raw_max / 1000.0

    serial = ""
    if data[0] == 0x66 and len(data) >= 48:
        try:
            serial = bytes(data[32:48]).decode("ascii", errors="ignore").strip("\x00 ")
        except Exception:
            serial = ""

    return TreadmillStatus(
        belt_state=belt_state,
        speed_kmh=round(current_speed_kmh, 3),
        target_speed_kmh=round(target_speed_kmh, 3),
        distance_km=round(distance_km, 3),
        steps=steps,
        calories=calories,
        duration_sec=duration_sec,
        unit_mode=unit_mode,
        max_speed_kmh=round(max_speed_kmh, 2),
        serial=serial,
        raw_hex=bytes(data).hex(),
        timestamp=time.time(),
    )
