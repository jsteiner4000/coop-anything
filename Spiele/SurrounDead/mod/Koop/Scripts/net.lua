-- Kurze Nachrichten zwischen den Spielern. Zum Host dient ServerExecRPC, zum Gast ClientMessage: beides Text, mit dem das
-- fertige Spiel selbst nichts anfängt. Nur lesen, nicht verändern: Ein geleerter Text trennt die Verbindung.
local session = require("session")
local valid = session.valid
local net = {}
local handlers = {}

-- Beim Host ruft net fn(controller, text) auf, beim Gast fn(nil, text).
function net.on(name, fn) handlers[name] = fn end

function net.toHost(name, text) session.localController():ServerExecRPC("koop!" .. name .. "|" .. (text or "")) end
function net.toGuest(controller, name, text) controller:ClientMessage("koop!" .. name .. "|" .. (text or ""), FName("None"), 0) end

function net.guests()
    local pc, list = session.localController(), {}
    local state = session.role == "host" and pc and pc:GetWorld().GameState
    if not valid(state) then return list end
    state.PlayerArray:ForEach(function(_, e)
        local controller = valid(e:get()) and e:get().Owner
        if controller and valid(controller) and controller:GetAddress() ~= pc:GetAddress() then list[#list + 1] = controller end
    end)
    return list
end

local function listen(path, role)
    RegisterHook(path, function(self, text)
        if session.role ~= role then return end
        local name, rest = text:get():ToString():match("^koop!(%a+)|(.*)$")
        if not name then return end
        if not handlers[name] then return end
        local ok, err = pcall(handlers[name], role == "host" and self:get() or nil, rest)
        if not ok then print("[Koop] " .. name .. ": " .. tostring(err) .. "\n") end
    end)
end
listen("/Script/Engine.PlayerController:ServerExecRPC", "host")
listen("/Script/Engine.PlayerController:ClientMessage", "guest")

return net
