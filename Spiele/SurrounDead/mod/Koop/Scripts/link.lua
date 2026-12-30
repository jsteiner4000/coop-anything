-- Verbindung zu KoopTunnel.exe über zwei kleine Dateien im Ordner KOOP_DIR.
local link = {}
local dir = os.getenv("KOOP_DIR")
local count = 0

function link.send(text)
    count = count + 1
    local f = io.open(dir .. "/befehl.txt", "w")
    if not f then return false end
    f:write(os.time(), "-", count, " ", text, "\n")
    f:close()
    return true
end

-- { status = "idle|waiting|connected n|error Text", me = Name, id = eigene Steam-Nummer, friends = { {id, hosting, name} } }
function link.read()
    local state = {status = "", me = "", id = "", friends = {}}
    local f = io.open(dir .. "/tunnel.txt", "r")
    if not f then return state end
    state.status = f:read("l") or ""
    state.me, state.id = (f:read("l") or ""):match("^([^\t]*)\t?(%d*)")
    for line in f:lines() do
        local id, hosting, name = line:match("^(%d+)\t(%d)\t(.*)$")
        if id then state.friends[#state.friends + 1] = {id = id, hosting = hosting == "1", name = name} end
    end
    f:close()
    return state
end

return link
