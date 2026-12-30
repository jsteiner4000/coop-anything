-- Anpassungen beim Gast: „Respawn“, „Suicide“, Laden und Speichern des Spiels meinen immer den Host.
-- Und beim Host: „Respawn“ entfernt im Spiel alle Figuren, der Gast verlöre dabei sein Inventar.
local session = require("session")
local ui = require("ui")
local net = require("net")
local valid = session.valid
local guest = {}

local COLLAPSED = 1
local patched = {}
local hooked = false
local BED = "/Game/Blueprints/Components/BedComponent.BedComponent_C:GoToBed"
local bedHooked = false

local quiet, sleepSaves -- Schnellspeichern gesperrt, Einstellung „Schlafen speichert“ vor dem Sperren

local function respawn(screen, bed)
    local at = bed and session.localController().RespawnLoc.Translation
    net.toHost("Respawn", at and string.format("%.0f;%.0f;%.0f", at.X, at.Y, at.Z) or "")
    if valid(screen) then screen:RemoveFromParent() end
end

-- Unser Knopf sitzt im alten und fängt den Klick ab.
local function replace(old, label, fn)
    old:SetBackgroundColor({R = 0, G = 0, B = 0, A = 0})
    old:SetContent(ui.button(label, 32, fn)):SetPadding({Left = 0, Top = 0, Right = 0, Bottom = 0})
end

local function system() return StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end
local function setSleepSaves(on)
    system():ExecuteConsoleCommand(session.localController(), "Game.SleepingSavesGame " .. (on and "1" or "0"), nil)
end

-- Speichern stürzt beim Gast ab: Das Spiel sucht dabei etwas, das es nur beim Host gibt. Der Host speichert für beide.
-- Ein Auslöser ohne Partnertaste löst nie aus. Er wirkt ab dem nächsten Kartenwechsel, also vor dem Betreten setzen.
local function saving(allowed)
    local key = StaticFindObject("/Game/Input/Other/IA_QuickSave.IA_QuickSave")
    if valid(key) and (quiet or false) == allowed then
        quiet = not allowed
        if allowed then
            key.Triggers = {}
        else
            key.Triggers = {StaticConstructObject(StaticFindObject("/Script/EnhancedInput.InputTriggerChordAction"), key)}
        end
    end
    if not session.localController() then return end
    local sleeping = not allowed and session.shown("SleepingUI_C") ~= nil
    if sleeping and sleepSaves == nil then
        sleepSaves = system():GetConsoleVariableBoolValue("Game.SleepingSavesGame")
        setSleepSaves(false)
    elseif not sleeping and sleepSaves ~= nil then
        setSleepSaves(sleepSaves)
        sleepSaves = nil
    end
end

local function hostRespawn(screen, bed)
    local pc = session.localController()
    local body = session.body()
    if body then
        body:ClearUI()
        body:K2_DestroyActor()
    end
    if bed then pc:Svr_RequestRespawn_SpawnPoint() else pc:Svr_RequestRespawn_Random() end
    if valid(screen) then screen:RemoveFromParent() end
end

local function respawnButtons(screen, fn)
    if session.localController().RespawnPointEnabled then
        replace(screen.RespawnSpawnPointButton, "Respawn at bed", function() fn(screen, true) end)
    else
        screen.RespawnSpawnPointButton:SetVisibility(COLLAPSED)
    end
    replace(screen.RespawnRandomButton, "Respawn", function() fn(screen) end)
end

local HOST = {RespawnScreen_C = function(screen) respawnButtons(screen, hostRespawn) end}
local GUEST = {
    RespawnScreen_C = function(screen)
        screen.LoadSaveButton:SetVisibility(COLLAPSED)
        respawnButtons(screen, respawn)
    end,
    PauseScreen_C = function(screen)
        for _, name in ipairs({"Suicide", "Save", "QuickSave", "DifficultySettings"}) do screen[name]:SetVisibility(COLLAPSED) end
    end,
}

local function patch(class, screen)
    local fn = (session.role == "guest" and GUEST or session.role == "host" and HOST or {})[class]
    if not fn or patched[class] == screen:GetFullName() then return end
    patched[class] = screen:GetFullName()
    fn(screen)
end

function guest.tick()
    if not session.role then patched = {} end
    if session.role ~= "guest" then
        if quiet or sleepSaves ~= nil then saving(true) end
        if not session.role then return end
    else
        saving(false)
    end
    if not bedHooked and valid(StaticFindObject(BED)) then
        bedHooked = true
        -- Sofort sperren, ein schneller Klick auf „Schlafen“ käme der Sekunde bis zum nächsten Nachsehen zuvor.
        RegisterHook(BED, function() if session.role == "guest" then saving(false) end end)
    end
    if not hooked then
        local path = "/Game/UI/Widgets/Player/RespawnScreen.RespawnScreen_C:Construct"
        if valid(StaticFindObject(path)) then
            hooked = true
            -- Sofort beim Erscheinen, damit niemand vorher den alten Knopf trifft.
            RegisterHook(path, function(self) patch("RespawnScreen_C", self:get()) end)
        end
    end
    for class in pairs(session.role == "guest" and GUEST or HOST) do
        local screen = session.shown(class)
        if screen then patch(class, screen) end
    end
end

return guest
