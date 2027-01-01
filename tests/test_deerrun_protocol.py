"""Pin the current DeerRun 0xFBA0 encoder and decoder bytes.

Seams: make_command_packet and parse_notification. Expected hex lives in
tests/fixtures/deerrun.json, which the JavaScript protocol tests also read.
"""

from __future__ import annotations

import json
from pathlib import Path

import pytest

from protocol import (
    HEARTBEAT_PACKET,
    make_command_packet,
    parse_notification,
)

FIXTURE_PATH = Path(__file__).parent / "fixtures" / "deerrun.json"
FIXTURE = json.loads(FIXTURE_PATH.read_text())


def _packet_for(case: dict) -> bytes:
    return make_command_packet(
        case["command"],
        case["speed_kmh"],
        mph_display=case["mph_display"],
        weight_kg=case["weight_kg"],
    )


def _xor_checksum(packet: bytes) -> int:
    checksum = 0
    for byte in packet[1:21]:
        checksum ^= byte
    return checksum


@pytest.mark.parametrize("case", FIXTURE["commands"], ids=lambda case: case["name"])
def test_command_packet_matches_pinned_bytes(case: dict) -> None:
    assert _packet_for(case).hex() == case["hex"]


@pytest.mark.parametrize("case", FIXTURE["commands"], ids=lambda case: case["name"])
def test_command_packet_layout_and_checksum(case: dict) -> None:
    packet = _packet_for(case)
    assert len(packet) == 23
    assert packet[0] == 0x6A
    assert packet[1] == 0x17
    assert packet[21] == _xor_checksum(packet)
    assert packet[22] == 0x43


def test_heartbeat_matches_pinned_bytes() -> None:
    assert HEARTBEAT_PACKET.hex() == FIXTURE["heartbeat_hex"]


def test_speed_below_min_clamps_to_min_packet() -> None:
    below = next(case for case in FIXTURE["commands"] if case["name"] == "set_speed_below_min")
    minimum = next(case for case in FIXTURE["commands"] if case["name"] == "set_speed_min")
    assert _packet_for(below).hex() == minimum["hex"]


def test_speed_above_max_clamps_to_max_packet() -> None:
    above = next(case for case in FIXTURE["commands"] if case["name"] == "set_speed_above_max")
    maximum = next(case for case in FIXTURE["commands"] if case["name"] == "set_speed_max")
    assert _packet_for(above).hex() == maximum["hex"]


def test_zero_speed_is_not_clamped() -> None:
    zero = next(case for case in FIXTURE["commands"] if case["name"] == "set_speed_zero")
    start = next(case for case in FIXTURE["commands"] if case["name"] == "start")
    packet = _packet_for(zero)
    assert packet.hex() == start["hex"]
    assert packet[6:8] == b"\x00\x00"
    assert packet[8] == 1


def test_negative_speed_keeps_current_unclamped_encoding() -> None:
    case = next(case for case in FIXTURE["commands"] if case["name"] == "set_speed_negative")
    packet = _packet_for(case)
    assert packet.hex() == case["hex"]
    assert packet[6:8] == b"\xfc\x18"


@pytest.mark.parametrize("case", FIXTURE["telemetry"], ids=lambda case: case["name"])
def test_telemetry_frame_decodes_pinned_fields(case: dict) -> None:
    status = parse_notification(bytes.fromhex(case["hex"]))
    assert status is not None
    assert status.belt_state.value == case["belt_state"]
    assert status.speed_kmh == case["speed_kmh"]
    assert status.target_speed_kmh == case["target_speed_kmh"]
    assert status.distance_km == case["distance_km"]
    assert status.steps == case["steps"]
    assert status.calories == case["calories"]
    assert status.duration_sec == case["duration_sec"]
    assert status.unit_mode == case["unit_mode"]
    assert status.max_speed_kmh == case["max_speed_kmh"]
    assert status.serial == case["serial"]


@pytest.mark.parametrize(
    "case", FIXTURE["invalid_telemetry"], ids=lambda case: case["name"]
)
def test_invalid_telemetry_decodes_as_empty(case: dict) -> None:
    frame = bytes.fromhex(case["hex"]) if case["hex"] else b""
    assert parse_notification(frame) is None
