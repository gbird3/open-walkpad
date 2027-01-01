/**
 * Pin the browser DeerRun 0xFBA0 codec and the current FTMS 0x1826 parser.
 *
 * Seams: makePitPatPacket, HEARTBEAT, parsePitPatNotification, parseFtmsNotification.
 * Expected hex lives in tests/fixtures/deerrun.json, the same file the Python
 * tests read. FTMS 0x1826 is untested on hardware.
 */

import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { describe, test } from "node:test";
import { fileURLToPath } from "node:url";

import {
  HEARTBEAT,
  makePitPatPacket,
  parseFtmsNotification,
  parsePitPatNotification,
} from "../static/protocol.js";

const FIXTURE = JSON.parse(
  readFileSync(join(dirname(fileURLToPath(import.meta.url)), "fixtures", "deerrun.json"), "utf8"),
);

function hexOf(bytes) {
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function viewFromHex(hex) {
  if (!hex) return new DataView(new ArrayBuffer(0));
  const bytes = Uint8Array.from(hex.match(/../g).map((pair) => Number.parseInt(pair, 16)));
  return new DataView(bytes.buffer);
}

function packetFor(entry) {
  return makePitPatPacket(entry.command, entry.speed_kmh, entry.mph_display, entry.weight_kg);
}

function xorChecksum(packet) {
  let checksum = 0;
  for (let i = 1; i <= 20; i++) checksum ^= packet[i];
  return checksum;
}

describe("DeerRun 0xFBA0 command packets", () => {
  for (const entry of FIXTURE.commands) {
    test(`${entry.name} matches the shared fixture hex`, () => {
      assert.equal(hexOf(packetFor(entry)), entry.hex);
    });

    test(`${entry.name} has the pinned layout and checksum`, () => {
      const packet = packetFor(entry);
      assert.equal(packet.length, 23);
      assert.equal(packet[0], 0x6a);
      assert.equal(packet[1], 0x17);
      assert.equal(packet[21], xorChecksum(packet));
      assert.equal(packet[22], 0x43);
    });
  }

  test("speed below min clamps to the min packet", () => {
    const below = FIXTURE.commands.find((entry) => entry.name === "set_speed_below_min");
    const minimum = FIXTURE.commands.find((entry) => entry.name === "set_speed_min");
    assert.equal(hexOf(packetFor(below)), minimum.hex);
  });

  test("speed above max clamps to the max packet", () => {
    const above = FIXTURE.commands.find((entry) => entry.name === "set_speed_above_max");
    const maximum = FIXTURE.commands.find((entry) => entry.name === "set_speed_max");
    assert.equal(hexOf(packetFor(above)), maximum.hex);
  });

  test("zero speed is not clamped", () => {
    const zero = FIXTURE.commands.find((entry) => entry.name === "set_speed_zero");
    const start = FIXTURE.commands.find((entry) => entry.name === "start");
    const packet = packetFor(zero);
    assert.equal(hexOf(packet), start.hex);
    assert.deepEqual(Array.from(packet.slice(6, 8)), [0x00, 0x00]);
    assert.equal(packet[8], 1);
  });

  test("negative speed keeps the current unclamped encoding", () => {
    const entry = FIXTURE.commands.find((item) => item.name === "set_speed_negative");
    const packet = packetFor(entry);
    assert.equal(hexOf(packet), entry.hex);
    assert.deepEqual(Array.from(packet.slice(6, 8)), [0xfc, 0x18]);
  });

  test("heartbeat matches the shared fixture hex", () => {
    assert.equal(hexOf(HEARTBEAT), FIXTURE.heartbeat_hex);
  });
});

describe("DeerRun 0xFBA0 telemetry frames", () => {
  for (const entry of FIXTURE.telemetry) {
    test(`${entry.name} decodes the pinned fields`, () => {
      const status = parsePitPatNotification(viewFromHex(entry.hex));
      assert.notEqual(status, null);
      assert.equal(status.belt_state, entry.belt_state);
      assert.equal(status.speed_kmh, entry.speed_kmh);
      assert.equal(status.target_speed_kmh, entry.target_speed_kmh);
      assert.equal(status.distance_km, entry.distance_km);
      assert.equal(status.steps, entry.steps);
      assert.equal(status.calories, entry.calories);
      assert.equal(status.duration_sec, entry.duration_sec);
      assert.equal(status.unit_mode, entry.unit_mode);
      assert.equal(status.max_speed_kmh, entry.max_speed_kmh);
      assert.equal(status.serial, entry.serial);
    });
  }

  for (const entry of FIXTURE.invalid_telemetry) {
    test(`${entry.name} decodes as empty`, () => {
      assert.equal(parsePitPatNotification(viewFromHex(entry.hex)), null);
    });
  }
});

describe("FTMS 0x1826 Treadmill Data parsing", () => {
  for (const entry of FIXTURE.ftms_treadmill_data) {
    test(`${entry.name} decodes the pinned fields`, () => {
      const status = parseFtmsNotification(viewFromHex(entry.hex), entry.prev_status ?? null);
      assert.notEqual(status, null);
      assert.equal(status.belt_state, entry.belt_state);
      assert.equal(status.speed_kmh, entry.speed_kmh);
      assert.equal(status.distance_km, entry.distance_km);
      assert.equal(status.calories, entry.calories);
      assert.equal(status.duration_sec, entry.duration_sec);
      assert.equal(status.steps, entry.steps);
      assert.equal(status.serial, entry.serial);
    });
  }

  for (const entry of FIXTURE.invalid_ftms) {
    test(`${entry.name} decodes as empty`, () => {
      assert.equal(parseFtmsNotification(viewFromHex(entry.hex), null), null);
    });
  }
});
