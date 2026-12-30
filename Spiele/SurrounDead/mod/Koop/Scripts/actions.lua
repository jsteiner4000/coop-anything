-- Waffentasten: Das Inventar führt der Host. Der Gast meldet ihm deshalb seine Eingabe.
local session = require("session")
local net = require("net")
local valid = session.valid
local actions = {}

local hooked = false

for _, name in ipairs({"EquipMelee", "EquipFishingRod", "UnequipEverything"}) do
    net.on(name, function(controller) if valid(controller.Pawn) then controller.Pawn[name](controller.Pawn) end end)
end
net.on("EquipFirearm", function(controller, slot)
    if valid(controller.Pawn) and slot:match("^Jig%.PlayerSlot%.%a+$") then controller.Pawn:EquipFirearm({TagName = FName(slot)}) end
end)
net.on("Respawn", function(controller, bed)
    if bed == "death" then return session.respawn(controller, valid(controller.Pawn) and controller.Pawn:K2_GetActorLocation() or nil) end
    local x, y, z = bed:match("^(%-?[%d.]+);(%-?[%d.]+);(%-?[%d.]+)$")
    session.respawn(controller, x and {X = tonumber(x), Y = tonumber(y), Z = tonumber(z)} or nil)
end)

function actions.tick()
    if hooked or session.role ~= "guest" then return end
    local pc = session.localController()
    -- Im Hauptmenü steuert der Spieler eine andere Figur ohne Waffenfunktionen.
    if not pc or not valid(pc.Pawn) or pc.Pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
    hooked = true
    local class = pc.Pawn:GetClass():GetFullName():match("^%S+ (.+)$")
    for _, name in ipairs({"EquipMelee", "EquipFirearm", "EquipFishingRod", "UnequipEverything"}) do
        RegisterHook(class .. ":" .. name, function(self, tag)
            if session.role ~= "guest" then return end
            local own = session.localController()
            if not own or not valid(own.Pawn) or self:get():GetAddress() ~= own.Pawn:GetAddress() then return end
            net.toHost(name, name == "EquipFirearm" and tag:get().TagName:ToString() or "")
        end)
    end
end

return actions
