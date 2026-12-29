-- Ausrüstung beim Gast: Welche Gegenstände er trägt und wie haltbar sie sind, sucht das Spiel in Listen,
-- die nur der Host führt. Der Gast fand dort nichts: „Item durability too low“. Sein sichtbares Inventar
-- stimmt aber, daraus füllen wir die Angaben.
local session = require("session")
local valid = session.valid
local items = {}

-- Reihenfolge der Fächer im Inventar
local SLOTS = {"Facewear", "Headwear", "Eyewear", "Accessory", "Torso", "Gloves", "Legs", "Feet", "Container", "BodyArmor", "Backpack",
    "PrimaryWeapon", "SecondaryWeapon", "SidearmWeapon", "MeleeWeapon", "Throwable", "Flashlight", "Binoculars", "GPS", "Compass", "FishingRod"}
local ID = "ItemID_28_01CA27D84AF7D1014D9E2E83894C1848"
local COUNT = "Count_8_DD79AF2A46126A338C8DCCB4616D91CD"
local DURABILITY = "Durability_22_A3557C454274D193D47AB9B71FB0C0CA"

local FIREARM = "/Game/Inventory/Items/Pickups/Weapons/Firearms/BP_FirearmPickup.BP_FirearmPickup_C"
local EQUIPMENT = "/Game/Inventory/Items/Other/Components/BP_EquipmentPickupComponent.BP_EquipmentPickupComponent_C"
local ENTRIES = "ContainerItems_16_16E3D87B4C0AC5D6C9C861B96B5ABA8B"
local INFO = "ItemInfo_25_937A083B4BD3D9B590E0A69C76A4F6F7"
local STATS = "Stats_26_C770972746930CB80CC49AB7A6D19359"
local STAT, MIN, MAX = "STAT_NAME_13_8D9D8D5D48A145FB1BAD6E98C69D0A10", "MinValue_6_4B4822A7420F784740B6A58155973EE6", "MaxValue_8_04A5809A498E900862BCCA9A6E412BD7"

local hooked = false
local statsHooked = false
local owner -- Figur, für die known gilt
local known = {}
local muted = {} -- Gast: Waffen, deren Hülle abgeschaltet ist

local function key(u) return u.A .. "," .. u.B .. "," .. u.C .. "," .. u.D end

local function find(component, uid)
    local wanted, containers = key(uid), component.LocalJSIContainers
    for i = 1, #containers do
        local list = valid(containers[i]) and containers[i].ArrayOfItems or {}
        for k = 1, #list do
            if valid(list[k]) and key(list[k].ItemUniqueID) == wanted then return list[k] end
        end
    end
end

local function hook(pawn, component)
    hooked = true
    RegisterHook(component:GetClass():GetFullName():match("^%S+ (.+)$") .. ":GetDurability", function(self, uid, result)
        if session.role ~= "guest" then return end
        local item = find(self:get(), uid:get())
        if item then result:set(item.Dur) end
    end)
end

-- Werte der Waffe, die eine Figur gerade in der Hand hat, aus ihrem eigenen Inventar
local function stat(pawn, tag)
    for i, name in ipairs(SLOTS) do
        if "Jig.PlayerSlot." .. name == pawn.BP_JigHelperComp.ActiveWeapon.TagName:ToString() then
            local list = pawn.BP_JigMultiplayer.MainJigContainers[i][ENTRIES]
            local stats = #list > 0 and list[1][INFO][STATS] or {}
            for k = 1, #stats do
                if stats[k][STAT].TagName:ToString() == tag then return stats[k][MIN], stats[k][MAX] end
            end
            return
        end
    end
end

-- Den Schaden rechnet der Host aus und sucht die Werte dabei immer im eigenen Inventar. Schüsse des Gasts trafen deshalb mit 1 Schaden.
local function hookStats()
    if statsHooked or session.role ~= "host" or not valid(StaticFindObject(FIREARM)) then return end
    statsHooked = true
    RegisterHook(FIREARM .. ":FindStat", function(self, tag, found, min, max)
        if session.role ~= "host" then return end
        local pawn, pc = self:get():GetOwner(), session.localController()
        if not valid(pawn) or not pc or not valid(pc.Pawn) or pawn:GetAddress() == pc.Pawn:GetAddress()
            or pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
        local low, high = stat(pawn, tag:get().TagName:ToString())
        found:set(low ~= nil)
        min:set(low or 0)
        max:set(high or 0)
    end)
end

-- Haltung zur Waffe in der Hand. Beim Gast fragt das Spiel sie ab, bevor der Host den Wechsel bestätigt hat, und nimmt
-- dann „keine Waffe“: Das Gewehr hing auch beim Zielen herunter, und zwar auf allen Bildschirmen.
function items.fast()
    local pc = session.localController()
    if not session.role or not pc or not valid(pc:GetWorld().NetDriver) then return end
    for _, p in ipairs(session.characters(pc:GetWorld())) do
        local found, animation = {}, p.Mesh:GetAnimInstance()
        p.BP_JigHelperComp:GetActiveWeapon(found)
        if session.role == "guest" and valid(found.Actor) then
            -- Der Host schaltet das für Waffen in der Hand ab, beim Gast galt der eigene Lauf als Wand und sperrte das Schießen
            local root = found.Actor:K2_GetRootComponent()
            if valid(root) and root:GetCollisionEnabled() ~= 0 then
                root:SetCollisionEnabled(0)
                muted[found.Actor:GetFullName()] = found.Actor
            end
        end
        if valid(found.Actor) and valid(animation) and not p.SwimmingComponent["IsSwimming?"] and not p["InVehicle?"] then
            local equipment = found.Actor:GetComponentByClass(StaticFindObject(EQUIPMENT))
            if valid(equipment) and animation.BlendSpaceInt ~= equipment.AnimBlendspace then p:UpdateCombatState(equipment.AnimBlendspace) end
        end
    end
end

function items.tick()
    hookStats()
    if session.role ~= "guest" then muted = {} return end
    for name, a in pairs(muted) do
        if not valid(a) then muted[name] = nil
        elseif not valid(a:GetAttachParentActor()) then a:K2_GetRootComponent():SetCollisionEnabled(3) muted[name] = nil end -- abgelegt, wieder aufhebbar
    end
    local pc = session.localController()
    local pawn = pc and pc.Pawn
    if not valid(pawn) or pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
    local component = pawn.BP_JigMultiplayer
    if not valid(component) or #component.LocalJSIContainers < #SLOTS then return end
    if not hooked then hook(pawn, component) end
    if owner ~= pawn:GetFullName() then owner, known = pawn:GetFullName(), {} end
    for i, name in ipairs(SLOTS) do
        local list = component.LocalJSIContainers[i].ArrayOfItems
        local item = #list > 0 and valid(list[1]) and valid(list[1].JigDataAsset) and list[1] or nil
        local state = item and key(item.ItemUniqueID) .. "|" .. item.Dur or ""
        if state ~= (known[name] or "") then
            known[name] = state
            local u = item and item.ItemUniqueID
            pawn.BP_JigHelperComp:SetEquippedInfoBySlot({TagName = FName("Jig.PlayerSlot." .. name)},
                item and {[ID] = item.JigDataAsset, [COUNT] = item.ItemCount, [DURABILITY] = {X = item.Dur, Y = item.MaxDur}} or {},
                item and {A = u.A, B = u.B, C = u.C, D = u.D} or {A = 0, B = 0, C = 0, D = 0}, false)
        end
    end
end

return items
