-- Zerreißen, Leergut, Beutekisten, Reparieren: Das Spiel ändert dabei nur das Inventar auf dem eigenen Rechner. Beim Gast weiß der
-- Host davon nichts, es bleibt ein Platzhalter zurück, der sich nicht bewegen lässt. Hier macht es der Host richtig.
local session = require("session")
local net = require("net")
local valid = session.valid
local craft = {}

local ITEM = "/Game/JigSInventory/Jigsaw/Data/DataAsset/JigsawItem_DataAsset.JigsawItem_DataAsset_C"
local LIBRARY = "/Game/Blueprints/GameFunctionLibrary.Default__GameFunctionLibrary_C"
local ENTRIES = "ContainerItems_16_16E3D87B4C0AC5D6C9C861B96B5ABA8B"
local UID = "UniqueServerID_37_C49AE0DA449ACAE3BE4633A263303B68"
local BENCHES = {BP_CraftingStation_C = 1, Buildable_CraftingWorkbench_C = 1, Buildable_Campfire_C = 2, Buildable_WeaponsEquipmentWorkbench_C = 3}

local hooked = false
local seconds, suspects = 0, {}

local function key(u) return string.format("%d,%d,%d,%d", u.A, u.B, u.C, u.D) end
local function uid(text)
    local a, b, c, d = text:match("^(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+)$")
    return a and {A = tonumber(a), B = tonumber(b), C = tonumber(c), D = tonumber(d)}
end

local function isPlayer(pawn) return valid(pawn) and pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" end

-- Host ------------------------------------------------------------------------------------------------------------------

local function owned(jig)
    local set = {}
    for i = 1, #jig.MainJigContainers do
        local list = jig.MainJigContainers[i][ENTRIES]
        for k = 1, #list do set[key(list[k][UID])] = true end
    end
    return set
end

net.on("Give", function(controller, text)
    local path, count, waiting = text:match("^(/Game/[^|]+)|(%d+)|(.*)$")
    count = tonumber(count)
    if not path or count < 1 or count > 500 or not isPlayer(controller.Pawn) then return end
    local item = StaticFindObject(path)
    if not valid(item) or not item:IsA(ITEM) then return end
    if waiting ~= "" and not owned(controller.Pawn.BP_JigMultiplayer)[waiting] then net.toGuest(controller, "Unknown", "!" .. waiting) end
    -- Kurz warten: Solange der Platzhalter beim Gast noch das Fach belegt, erschiene der echte Gegenstand nicht.
    local pawn = controller.Pawn
    ExecuteWithDelay(300, function()
        ExecuteInGameThread(function()
            if not valid(pawn) or pawn.bActorIsBeingDestroyed or pawn["PlayerDead?"] then return end
            pawn.BP_JigMultiplayer:AddNewItemSomewhere(item, count, nil, 0, true, FName("None"), {}, {}, {}, {}) -- ohne Platz fällt er zu Boden
        end)
    end)
end)

net.on("Wear", function(controller, text)
    local id, x, y = text:match("^([^|]+)|(%-?[%d.]+)|(%-?[%d.]+)$")
    id, x, y = id and uid(id), tonumber(x), tonumber(y)
    if id and x and y and isPlayer(controller.Pawn) then controller.Pawn.BP_JigMultiplayer:ServerFunc_UpdateDurabilityByUID(id, {X = x, Y = y}, {}) end
end)

net.on("Mine", function(controller, text)
    if not isPlayer(controller.Pawn) or controller.Pawn["PlayerDead?"] then return end
    local set, unknown = owned(controller.Pawn.BP_JigMultiplayer), {}
    for id in text:gmatch("[^;]+") do if not set[id] then unknown[#unknown + 1] = id end end
    net.toGuest(controller, "Unknown", table.concat(unknown, ";"))
end)

-- Rezepte einer Werkbank setzt das Spiel erst beim Öffnen, und nur auf dem Rechner, der sie öffnet.
local function benches()
    for class, kind in pairs(BENCHES) do
        for _, bench in ipairs(FindAllOf(class) or {}) do
            if valid(bench) and not bench.bActorIsBeingDestroyed and valid(bench.BP_JigMultiplayer) and #bench.BP_JigMultiplayer.ItemsToCraft == 0 then
                StaticFindObject(LIBRARY):SetItemsToCraft(kind, bench.BP_JigMultiplayer, bench)
            end
        end
    end
end

-- Gast ------------------------------------------------------------------------------------------------------------------

local function own(component)
    local pc = session.localController()
    return session.role == "guest" and pc and isPlayer(pc.Pawn) and component:GetAddress() == pc.Pawn.BP_JigMultiplayer:GetAddress()
end

local function hook(path)
    hooked = true
    RegisterHook(path .. ":JigTryAddItemSomewhere", function(self, _, item, count)
        local jig = self:get()
        if not own(jig) or not valid(item:get()) then return end
        local list, waiting = jig.PendingRequests, ""
        local last = #list > 0 and list[#list]
        if last and valid(last) and valid(last.JigDataAsset) and last.JigDataAsset:GetAddress() == item:get():GetAddress() then waiting = key(last.ItemUniqueID) end
        net.toHost("Give", item:get():GetFullName():match("^%S+ (.+)$") .. "|" .. count:get() .. "|" .. waiting)
    end)
    RegisterHook(path .. ":ServerFunc_UpdateDurabilityByUID", function(self, id, wear)
        if own(self:get()) then net.toHost("Wear", string.format("%s|%.3f|%.3f", key(id:get()), wear:get().X, wear:get().Y)) end
    end)
end

-- Gegenstände, die der Host zweimal hintereinander nicht kennt, gibt es nicht. „!“ davor: sofort entfernen.
net.on("Unknown", function(_, text)
    local pc = session.localController()
    if not pc or not isPlayer(pc.Pawn) then return end
    local now, gone = text:sub(1, 1) == "!", {}
    for id in text:gsub("^!", ""):gmatch("[^;]+") do gone[id] = true end
    local containers = pc.Pawn.BP_JigMultiplayer.LocalJSIContainers
    for i = 1, #containers do
        local list, remove = valid(containers[i]) and containers[i].ArrayOfItems or {}, {}
        for k = 1, #list do
            local id = valid(list[k]) and key(list[k].ItemUniqueID)
            if id and gone[id] and (now or suspects[id]) then remove[#remove + 1] = list[k] end
        end
        for _, widget in ipairs(remove) do widget:RemoveFromJSIParent({}) end
    end
    if not now then suspects = gone end
end)

local function inventory(jig)
    local ids, containers = {}, jig.LocalJSIContainers
    for i = 1, #containers do
        local list = valid(containers[i]) and containers[i].ArrayOfItems or {}
        for k = 1, #list do if valid(list[k]) then ids[#ids + 1] = key(list[k].ItemUniqueID) end end
    end
    return table.concat(ids, ";")
end

function craft.tick()
    if not session.role then suspects = {} return end
    local pc = session.localController()
    if not pc or not isPlayer(pc.Pawn) or not valid(pc:GetWorld().NetDriver) then return end
    seconds = seconds + 1
    if session.role == "host" then
        if seconds % 5 == 0 then benches() end
        return
    end
    local jig = pc.Pawn.BP_JigMultiplayer
    if not valid(jig) then return end
    if not hooked then hook(jig:GetClass():GetFullName():match("^%S+ (.+)$")) end
    if seconds % 4 == 0 and not pc.Pawn["PlayerDead?"] and session.shown("BP_Inventory_C") then net.toHost("Mine", inventory(jig)) end
end

return craft
