"""Scan nearby BLE devices, find the DeerRun / PitPat walking pad, and dump its GATT services."""

import asyncio
import sys
from bleak import BleakClient, BleakScanner

KEYWORDS = ("pitpat", "deerrun", "deer", "superun", "walking", "pad", "treadmill", "ftms", "ba0", "t01", "fs-", "ypoo")
KNOWN_SERVICE_PREFIXES = ("0000fba0", "00001826", "0000fff0", "0000fe00", "0000ffe0")


def is_candidate(name: str, service_uuids: list[str]) -> bool:
    low = (name or "").lower()
    if low.startswith("pura"):
        return False
    if any(k in low for k in KEYWORDS):
        return True
    for u in service_uuids or []:
        if any(u.lower().startswith(p) for p in KNOWN_SERVICE_PREFIXES):
            return True
    return False


async def scan_and_inspect(target_address: str | None = None, duration: float = 8.0) -> None:
    print(f"Scanning for BLE devices for {duration:.0f}s...")
    discovered = await BleakScanner.discover(timeout=duration, return_adv=True)

    candidates = []
    all_named = []
    for addr, (dev, adv) in discovered.items():
        name = dev.name or adv.local_name or ""
        uuids = adv.service_uuids or []
        rssi = adv.rssi
        entry = (rssi if rssi is not None else -999, addr, name, uuids, adv.manufacturer_data, dev)
        if name or uuids:
            all_named.append(entry)
        if target_address:
            if addr.lower() == target_address.lower():
                candidates.append(entry)
        elif is_candidate(name, uuids):
            candidates.append(entry)

    all_named.sort(key=lambda x: x[0], reverse=True)
    candidates.sort(key=lambda x: x[0], reverse=True)

    print(f"\nFound {len(discovered)} BLE devices total ({len(all_named)} named/advertising services).")
    if candidates:
        print("\n=== Likely Walking Pad Candidates ===")
        for rssi, addr, name, uuids, mfg, _ in candidates:
            print(f"  [{rssi:>4} dBm] {addr} | name={name!r} | uuids={uuids} | mfg={list(mfg.keys())}")
    else:
        print("\nNo obvious walking pad candidate matched keywords/UUIDs.")

    print("\n=== All Nearby Named/Service BLE Devices ===")
    for rssi, addr, name, uuids, mfg, _ in all_named:
        print(f"  [{rssi:>4} dBm] {addr} | name={name!r} | uuids={uuids}")

    if not candidates:
        print("\nTip: Pass an address explicitly: python scan.py <ADDRESS>")
        return

    _, addr, name, _, _, dev = candidates[0]
    print(f"\nConnecting to {name!r} ({addr}) to inspect GATT services...")
    async with BleakClient(dev, timeout=15.0) as client:
        print(f"Connected: {client.is_connected}")
        for service in client.services:
            print(f"\nService {service.uuid} ({service.description})")
            for char in service.characteristics:
                props = ",".join(char.properties)
                print(f"  Char {char.uuid} [handle={char.handle}] ({props}) - {char.description}")
                if "read" in char.properties:
                    try:
                        val = await client.read_gatt_char(char.uuid)
                        print(f"    read -> {val.hex()} ({val!r})")
                    except Exception as e:
                        print(f"    read error -> {e}")

        # Listen briefly for any notify characteristics on likely services
        notify_chars = []
        for service in client.services:
            if any(service.uuid.lower().startswith(p) for p in KNOWN_SERVICE_PREFIXES) or not service.uuid.lower().startswith("0000180"):
                for char in service.characteristics:
                    if "notify" in char.properties or "indicate" in char.properties:
                        notify_chars.append(char.uuid)

        if notify_chars:
            print(f"\nSubscribing to notifications on {notify_chars} for 6s...")
            received = []

            def make_cb(u: str):
                def cb(_sender, data: bytearray):
                    print(f"  NOTIFY {u}: len={len(data)} hex={data.hex()}")
                    received.append((u, bytes(data)))
                return cb

            for u in notify_chars:
                try:
                    await client.start_notify(u, make_cb(u))
                except Exception as e:
                    print(f"  Could not subscribe to {u}: {e}")

            await asyncio.sleep(6.0)
            for u in notify_chars:
                try:
                    await client.stop_notify(u)
                except Exception:
                    pass
            print(f"Received {len(received)} notification packet(s).")


if __name__ == "__main__":
    arg = sys.argv[1] if len(sys.argv) > 1 else None
    asyncio.run(scan_and_inspect(arg))
