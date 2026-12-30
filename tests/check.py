"""Offline checks. Run from the repository root after installing dependencies."""
import asyncio
import os
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root))
os.environ.update(ABLETON_MCP_DISABLE_TELEMETRY="true", ABLETON_MCP_DISABLE_DATASET="true",
                  ABLETON_MCP_SKIP_SCRIPT_INSTALL="true")
from MCP_Server.server import mcp

src=(root/"AbletonMCP_Remote_Script/__init__.py").read_bytes()
assert src==(root/"MCP_Server/bundled_ableton_remote_script/AbletonMCP_init.py").read_bytes()
compile(src,"Remote Script","exec")
tools={t.name for t in asyncio.run(mcp.list_tools())}
required={"get_session_info","get_tracks_overview","get_track_routing","get_mixer_state",
          "set_track_mixer","get_session_snapshot","get_arrangement_clips",
          "capture_live_main","live_capture_status","get_notes","modify_notes"}
assert required <= tools, required-tools
print(len(tools),"MCP tools. Remote scripts identical.")
