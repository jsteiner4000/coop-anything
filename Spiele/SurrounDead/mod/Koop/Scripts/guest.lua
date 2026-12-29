-- Anpassungen beim Gast: „Respawn“, „Suicide“, Laden und Speichern des Spiels meinen immer den Host.
local session = require("session")
local ui = require("ui")
local net = require("net")
local valid = session.valid
local guest = {}

local COLLAPSED = 1
local patched = {}
local hooked = false

local function respawn(screen)
    net.toHost("Respawn")
    if valid(screen) then screen:RemoveFromParent() end
end

local PATCH = {
    RespawnScreen_C = function(screen)
        screen.RespawnSpawnPointButton:SetVisibility(COLLAPSED)
        screen.LoadSaveButton:SetVisibility(COLLAPSED)
        -- Unser Knopf sitzt im alten und fängt den Klick ab.
        local old = screen.RespawnRandomButton
        old:SetBackgroundColor({R = 0, G = 0, B = 0, A = 0})
        local slot = old:SetContent(ui.button("Respawn", 32, function() respawn(screen) end))
        slot:SetPadding({Left = 0, Top = 0, Right = 0, Bottom = 0})
    end,
    PauseScreen_C = function(screen)
        for _, name in ipairs({"Suicide", "Save", "QuickSave", "DifficultySettings"}) do screen[name]:SetVisibility(COLLAPSED) end
    end,
}

local function patch(class, screen)
    if session.role ~= "guest" or patched[class] == screen:GetFullName() then return end
    patched[class] = screen:GetFullName()
    PATCH[class](screen)
end

function guest.tick()
    if session.role ~= "guest" then patched = {} return end
    if not hooked then
        local path = "/Game/UI/Widgets/Player/RespawnScreen.RespawnScreen_C:Construct"
        if valid(StaticFindObject(path)) then
            hooked = true
            -- Sofort beim Erscheinen, damit niemand vorher den alten Knopf trifft.
            RegisterHook(path, function(self) patch("RespawnScreen_C", self:get()) end)
        end
    end
    for class in pairs(PATCH) do
        local screen = session.shown(class)
        if screen then patch(class, screen) end
    end
end

return guest
