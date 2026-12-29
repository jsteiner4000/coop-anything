-- Normaler Start über Steam: "Co-op" startet das Spiel über KoopTunnel.exe im Koop-Modus neu.
-- Nötig, weil -nosteam und -MULTIHOME (Spielserver nur auf diesem PC erreichbar) nur beim Programmstart wirken.
local restart = {needed = not os.getenv("KOOP_DIR")}
local home = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[\\/]+Scripts[\\/].*$", "")
local answer = home .. "/../../../../../../Koop/tunnel.txt"
local waited, label

local function kismet() return StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end

function restart.begin(text)
    if waited then return end
    waited, label = 0, text
    label:SetText(FText("Restarting..."))
    os.remove(answer)
    os.execute(('start "" "%s\\KoopTunnel.exe"'):format((home:gsub("/", "\\"))))
end

function restart.tick()
    if not waited then return end
    waited = waited + 1
    local f = io.open(answer, "r")
    if f then
        f:close()
        local pc = require("session").localController()
        kismet():QuitGame(pc, pc, 0, false)
    elseif waited > 20 then
        waited = nil
        if label:IsValid() then label:SetText(FText("Co-op failed")) end
    end
end

return restart
