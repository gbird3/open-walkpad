"""Local FastAPI server & WebSocket bridge for DeerRun / PitPat walking pad."""

from __future__ import annotations

import logging
import socket
from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI, HTTPException, WebSocket, WebSocketDisconnect
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from ble_manager import TreadmillManager
from protocol import KMH_PER_MPH

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("deerrun.server")

STATIC_DIR = Path(__file__).parent / "static"
manager = TreadmillManager()


def get_lan_ip() -> str:
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"


@asynccontextmanager
async def lifespan(_app: FastAPI):
    lan_ip = get_lan_ip()
    logger.info("DeerRun Control UI ready:")
    logger.info("  Mac:   http://localhost:8765")
    logger.info("  Phone: http://%s:8765", lan_ip)
    yield
    await manager.disconnect()


app = FastAPI(title="DeerRun Control", lifespan=lifespan)


class ConnectRequest(BaseModel):
    address: str | None = None


class SpeedRequest(BaseModel):
    speed_kmh: float | None = Field(default=None, ge=0.5, le=12.0)
    speed_mph: float | None = Field(default=None, ge=0.3, le=7.5)
    mph_display: bool | None = None


class ActionRequest(BaseModel):
    mph_display: bool | None = None


@app.get("/")
async def index() -> FileResponse:
    return FileResponse(STATIC_DIR / "index.html")


@app.get("/api/state")
async def get_state():
    snap = manager.get_snapshot()
    snap["lan_url"] = f"http://{get_lan_ip()}:8765"
    return snap


@app.post("/api/scan")
async def scan_devices():
    found = await manager.scan(timeout=6.0)
    return {
        "devices": [
            {"address": d["address"], "name": d["name"], "rssi": d["rssi"]}
            for d in found
        ]
    }


@app.post("/api/connect")
async def connect(req: ConnectRequest | None = None):
    address = req.address if req else None
    return await manager.connect(address=address)


@app.post("/api/disconnect")
async def disconnect():
    return await manager.disconnect()


@app.post("/api/start")
async def start_belt(req: ActionRequest | None = None):
    try:
        await manager.start(mph_display=req.mph_display if req else None)
        return {"ok": True}
    except RuntimeError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/pause")
async def pause_belt(req: ActionRequest | None = None):
    try:
        await manager.pause(mph_display=req.mph_display if req else None)
        return {"ok": True}
    except RuntimeError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/stop")
async def stop_belt(req: ActionRequest | None = None):
    try:
        await manager.stop(mph_display=req.mph_display if req else None)
        return {"ok": True}
    except RuntimeError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.post("/api/speed")
async def set_speed(req: SpeedRequest):
    if req.speed_kmh is not None:
        kmh = req.speed_kmh
    elif req.speed_mph is not None:
        kmh = req.speed_mph * KMH_PER_MPH
    else:
        raise HTTPException(status_code=400, detail="Provide speed_kmh or speed_mph")

    try:
        await manager.set_speed(kmh, mph_display=req.mph_display)
        return {"ok": True, "speed_kmh": round(kmh, 3)}
    except RuntimeError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc


@app.delete("/api/sessions/{session_id}")
async def delete_session(session_id: str):
    manager.delete_session(session_id)
    return {"ok": True}


@app.websocket("/ws")
async def ws_endpoint(ws: WebSocket):
    await ws.accept()
    lan_url = f"http://{get_lan_ip()}:8765"

    async def send_update(payload: dict):
        try:
            await ws.send_json({**payload, "lan_url": lan_url})
        except Exception:
            pass

    manager.add_listener(send_update)
    try:
        await send_update(manager.get_snapshot())
        while True:
            # Keep alive; client can send "ping"
            msg = await ws.receive_text()
            if msg == "ping":
                await ws.send_text("pong")
    except WebSocketDisconnect:
        pass
    finally:
        manager.remove_listener(send_update)


app.mount("/", StaticFiles(directory=STATIC_DIR, html=True), name="static")


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("server:app", host="0.0.0.0", port=8765, reload=False)
