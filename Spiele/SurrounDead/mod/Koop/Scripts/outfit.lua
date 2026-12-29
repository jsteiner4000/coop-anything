-- Aussehen: Der Host beschreibt jede Figur als Text im Spielernamen. Den verteilt Unreal
-- an alle, auch an später Beitretende. Die Gäste setzen die Modelle danach.
-- Waffen und Rucksäcke sind eigene Objekte: Der Host lässt sie von Unreal übertragen.
local session = require("session")
local link = require("link")
local valid = session.valid
local outfit = {}

local SKELETAL = {"Head", "Hands", "Arms", "Biceps", "Feet", "LowerLegs", "Legs", "LowerThighs", "Torso",
    "Clothing_Torso", "Clothing_Legs", "Clothing_Feet", "Clothing_Gloves", "Clothing_Armor"}
local STATIC = {HairMesh = true, BeardMesh = true, EyebrowsMesh = true, Mouth = true, Accessory1 = true, Accessory2 = true, Accessory3 = true}
local missing = {}
local names = {} -- PlayerState -> Name, nur beim Host

local function path(o) return valid(o) and o:GetFullName():match("^%S+ (.+)$") or "" end
local function part(pawn, name)
    local ok, c = pcall(function() return pawn[name] end)
    if ok and c and c.IsValid and c:IsValid() then return c end
end

local function find(assetPath)
    if assetPath == "" then return nil end
    local a = StaticFindObject(assetPath)
    if not valid(a) then
        LoadAsset(assetPath)
        a = StaticFindObject(assetPath)
    end
    if valid(a) then return a end
    if not missing[assetPath] then
        missing[assetPath] = true
        print("[Koop] Modell nicht gefunden: " .. assetPath .. "\n")
    end
end

local function each(array, fn)
    if type(array) == "table" then
        for _, v in pairs(array) do fn(v.get and v:get() or v) end
    else
        array:ForEach(function(_, v) fn(v:get()) end)
    end
end

function outfit.describe(pawn)
    local parts = {}
    for _, n in ipairs(SKELETAL) do
        local c = part(pawn, n)
        if c then parts[#parts + 1] = n .. "=" .. (c:IsVisible() and path(c.SkeletalMesh) or "") end
    end
    for n in pairs(STATIC) do
        local c = part(pawn, n)
        if c then parts[#parts + 1] = n .. "=" .. path(c.StaticMesh) .. ">" .. (valid(c.StaticMesh) and path(c:GetMaterial(0)) or "") end
    end
    table.sort(parts)
    return "koop1;" .. table.concat(parts, ";")
end

local function replicateGear(pawn)
    local attached = {}
    pawn:GetAttachedActors(attached, true, true)
    each(attached, function(actor)
        -- Magazine und Visiere baut jeder Rechner selbst an, übertragen hingen sie beim Gast doppelt.
        if valid(actor) and not actor.bReplicates and not actor:GetClass():GetFName():ToString():find("LocalAttachment") then
            actor.bNetUseOwnerRelevancy = true
            actor:SetReplicates(true)
            actor:SetReplicateMovement(true)
        end
    end)
end

function outfit.apply(pawn, text)
    -- Das Spiel setzt Körperteile zwischendurch selbst zurück, deshalb jedes Mal vergleichen.
    for name, value in text:gmatch(";([%w_]+)=([^;]*)") do
        local c = part(pawn, name)
        if c and STATIC[name] then
            local mesh, material = value:match("^(.-)>(.*)$")
            if path(c.StaticMesh) ~= mesh or (mesh ~= "" and path(c:GetMaterial(0)) ~= material) then
                c:SetStaticMesh(find(mesh))
                local m = find(material)
                if m then c:SetMaterial(0, m) end
            end
        elseif c and path(c.SkeletalMesh) ~= value then
            c:SetSkinnedAssetAndUpdate(find(value), true)
            c:SetVisibility(true, false)
        end
    end
end

function outfit.nameIn(text) return text:match("^koop.*;Name=([^;]+)") end

function outfit.tick()
    if not session.role then return end
    local pc = session.localController()
    if not pc or not valid(pc:GetWorld().NetDriver) then return end
    for _, pawn in ipairs(session.characters(pc:GetWorld())) do
        if valid(pawn.PlayerState) then
            if session.role == "host" then
                replicateGear(pawn)
                local id, current = pawn.PlayerState:GetAddress(), pawn.PlayerState:GetPlayerName():ToString()
                if current:match("^koop%-ready") then names[id] = session.clean(outfit.nameIn(current) or "Friend") end
                local own = valid(pc.Pawn) and pawn:GetAddress() == pc.Pawn:GetAddress()
                local text = outfit.describe(pawn) .. ";Name=" .. (own and session.clean(link.read().me) or names[id] or "Friend")
                if valid(pawn.Controller) and current ~= text then
                    pawn.Controller:ServerChangeName(text)
                end
            else
                local text = pawn.PlayerState:GetPlayerName():ToString()
                if text:sub(1, 6) == "koop1;" then outfit.apply(pawn, text) end
            end
        end
    end
end

return outfit
