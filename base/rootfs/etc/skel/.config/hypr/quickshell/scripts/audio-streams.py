#!/usr/bin/env python3
import json
import subprocess

def main():
    try:
        raw = subprocess.check_output(["pw-dump"], text=True, stderr=subprocess.DEVNULL)
        objs = json.loads(raw)
    except Exception:
        return

    grouped_generic = {}
    entries = []

    for obj in objs:
        if obj.get("type") != "PipeWire:Interface:Node":
            continue
        info = obj.get("info") or {}
        if info.get("state") not in ("running", "idle", "suspended"):
            continue

        props = info.get("props") or {}
        if props.get("media.class") != "Stream/Output/Audio":
            continue

        node_id = obj.get("id")
        if node_id is None:
            continue

        app_name = (
            props.get("application.name")
            or props.get("node.description")
            or props.get("node.name")
            or f"Flux #{node_id}"
        )
        media_name = (props.get("media.name") or "").strip()
        is_generic = (not media_name) or media_name == app_name or media_name.lower().startswith("audio stream")

        vol_pct = 100
        muted = 0
        params = info.get("params") or {}
        for p in params.get("Props", []):
            if "mute" in p:
                muted = 1 if p["mute"] else 0
            if "channelVolumes" in p and p["channelVolumes"]:
                avg = sum(p["channelVolumes"]) / len(p["channelVolumes"])
                vol_pct = round((avg ** (1.0 / 3.0)) * 100)
            elif "volume" in p:
                vol_pct = round((p["volume"] ** (1.0 / 3.0)) * 100)

        if is_generic:
            if app_name not in grouped_generic:
                item = {"ids": [str(node_id)], "label": app_name, "vol": vol_pct, "muted": muted}
                grouped_generic[app_name] = item
                entries.append(item)
            else:
                grouped_generic[app_name]["ids"].append(str(node_id))
        else:
            entries.append({
                "ids": [str(node_id)],
                "label": f"{app_name} — {media_name}",
                "vol": vol_pct,
                "muted": muted,
            })

    for item in entries:
        print(f"{','.join(item['ids'])}|{item['label']}|{item['vol']}|{item['muted']}")

if __name__ == "__main__":
    main()
