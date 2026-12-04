local state_path = os.getenv("HOME") .. "/.cache/sunshine-headless"
local f = io.open(state_path, "r")
local stream_w, stream_h, stream_fps = nil, nil, nil
if f then
    local line = f:read("*l") or ""
    f:close()
    stream_w, stream_h, stream_fps = line:match("^(%d+)%s+(%d+)%s+(%d+)$")
end

if stream_w and stream_h then
    hl.monitor({
        output   = "desc:Samsung Electric Company Odyssey G95NC HNTXC00500",
        disabled = true,
    })
    hl.monitor({
        output   = "HEADLESS-2",
        mode     = stream_w .. "x" .. stream_h .. "@" .. (stream_fps or "60"),
        position = "0x0",
        scale    = 1,
    })
else
    hl.monitor({
        output   = "desc:Samsung Electric Company Odyssey G95NC HNTXC00500",
        mode     = "7680x2160@120",
        position = "0x0",
        scale    = 1.5,
    })
end

