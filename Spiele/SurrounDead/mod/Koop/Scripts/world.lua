-- Eine gemeinsame Welt: Camps, Kisten und Händler würfelt das Spiel auf jedem Rechner selbst aus. Der Gast sähe
-- Orte, die es beim Host nicht gibt, und Kisten doppelt. Es gelten die des Hosts, die eigenen verschwinden.
local session = require("session")
local valid = session.valid
local world = {}

local CAMPS = "PrefabMaster_C"
local MARKS = "BP_QuestMarker_C" -- zeigen auf der Karte, wohin ein Auftrag führt
local GROUND = {"BP_StaticMeshPickup_C", "BP_SkeletalMeshPickup_C"} -- was am Boden liegt, das Spiel überträgt es nicht
local OBJECTS = {"BP_LootContainer_C", "Container_RandomLoot_C", "Container_MilitaryLoot_C", "Container_HighTierMilitaryLoot_C", "Container_MedicalLoot_C",
    "Container_AmmoLoot_C", "Container_FuelLoot_GasPump_C", "Container_Laboratory_NormalLoot_C", "BP_MasterObject_C", "BP_TraderMaster_C",
    "BP_QuestGiver_C", "BP_MasterTurret_C", "BP_MasterDoor_C", "BP_MasterLight_C", "BP_VehicleMaster_C", "BP_AISpawner_Master_C"}
local AUTHORITY = 3 -- beim Gast: selbst erzeugt, nicht vom Host

local turn = 0 -- beim Beitritt alles auf einmal, danach eine Klasse pro Sekunde: Die Suche würde sonst ruckeln

local function each(class, here, fn)
    for _, a in ipairs(FindAllOf(class) or {}) do
        if valid(a) and not a.bActorIsBeingDestroyed and valid(a:GetWorld()) and a:GetWorld():GetAddress() == here then fn(a) end
    end
end

local function share(a)
    if a.bReplicates then return end
    a.bAlwaysRelevant = true -- von weitem sichtbar, sonst tauchten Camps erst aus der Nähe auf
    a:SetReplicates(true)
end

local function shareItem(a)
    if a.bReplicates or valid(a:GetAttachParentActor()) then return end
    a:SetReplicateMovement(true) -- fällt beim Ablegen noch ein Stück
    a:SetReplicates(true)
end

local function removeOwn(class, here)
    each(class, here, function(a)
        -- Camps übertragen von Haus aus nicht, dort zählt allein, wer sie erzeugt hat.
        if a.Role == AUTHORITY and (class == CAMPS or a.bReplicates) then a:K2_DestroyActor() end
    end)
end

-- Beim Beitritt blendet das Spiel minutenlang von einem zufälligen Wetter zu dem des Hosts über, oft lag beim Gast Schnee.
local function weather()
    for _, a in ipairs(FindAllOf("Ultra_Dynamic_Weather_C") or {}) do -- liegt in der nachgeladenen Karte, nicht in der Hauptwelt
        local m = valid(a) and a["Random Weather Manager"]
        if m and valid(m) then m["Change Timer"] = math.max(m["Change Timer"], m["Current Timer Length"] * m["Transition Length"]) end
    end
end

-- Sichere Zonen gelten im Spiel für alle, sobald irgendwer eine betritt oder verlässt. Es zählt nur die eigene Figur.
local function safeZone(pawn, here)
    local inside = false
    each("BP_EnterSafeZone_C", here, function(zone) inside = inside or zone:IsOverlappingActor(pawn) end)
    for _, game in ipairs(FindAllOf("SD_GameInstance_C") or {}) do
        if valid(game) and game["InSafeZone?"] ~= inside then game["InSafeZone?"] = inside end
    end
end

function world.tick()
    if not session.role then turn = 0 return end
    local pc = session.localController()
    if not pc or not valid(pc:GetWorld().NetDriver) or not valid(pc.Pawn) or pc.Pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
    local here = pc:GetWorld():GetAddress()
    safeZone(pc.Pawn, here)
    if session.role == "host" then
        for _, class in ipairs(GROUND) do each(class, here, shareItem) end
        if turn == 0 then
            each(CAMPS, here, share)
            each(MARKS, here, share)
        end
        turn = (turn + 1) % 5
        return
    end
    removeOwn(CAMPS, here)
    if turn < 5 then weather() end
    if turn == 0 then
        for _, class in ipairs(OBJECTS) do removeOwn(class, here) end
    else
        removeOwn(OBJECTS[(turn - 1) % #OBJECTS + 1], here)
    end
    turn = turn + 1
end

return world
