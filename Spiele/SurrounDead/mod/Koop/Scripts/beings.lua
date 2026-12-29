-- Zombies und Menschen: Aussehen, Art, Angriffsbewegungen und Leben würfelt oder zeigt das Spiel auf jedem Rechner für sich.
-- Beim Gast sah ein kriechender Zombie wie ein laufender aus, griff ohne Bewegung an und behielt volles Leben. Es gilt der Host.
local session = require("session")
local outfit = require("outfit")
local corpses = require("corpses")
local net = require("net")
local valid = session.valid
local beings = {}

-- Als Nummer dient ein Wert, den Unreal ohnehin überträgt und der hier höchstens 6 % der Schrittlänge einer Bewegung ausmacht.
local STEP = 2 ^ -20
local NEAR = 8000 -- cm, weiter weg braucht niemand Angriffsbewegungen
local CLASSES = {"BP_AI_C", "BP_MasterAICharacter_C"}
local KINDS = {{"Toughened", "ToughenedCrawler"}, {"Crawler", "Crawler"}, {"Sprinter", "Sprinter"}, {"Acidic", "Acidic"},
    {"Ultra", "UltraRadiated"}, {"Grenadier", "Grenadier"}, {"Screamer", "Screamer"}}
local CHANCES = {"Crawler", "Sprinter", "UltraRadiated", "Acidic", "Grenadier", "Screamer"}

local list, waiting, nextId = {}, {}, 1 -- Host: Nummer -> {actor, life}
local looks = {}                        -- Gast: Nummer -> {actor, age, mesh, material, scale, zombie, kind, life}
local hooked = false

local function path(o) return valid(o) and o:GetFullName():match("^%S+ (.+)$") or "" end
local function isZombie(a) return a["Crawler?"] ~= nil and type(a["Crawler?"]) == "boolean" end
local function number(a)
    local id = (a.AnimRootMotionTranslationScale - 1) / STEP
    return id >= 1 and math.floor(id + 0.5) or nil
end

local function each(world, fn)
    for _, class in ipairs(CLASSES) do
        for _, a in ipairs(FindAllOf(class) or {}) do
            if valid(a) and not a.bActorIsBeingDestroyed and valid(a:GetWorld()) and a:GetWorld():GetAddress() == world:GetAddress() then fn(a) end
        end
    end
end

local function life(a)
    local ok, c = pcall(function() return a.DamageComponent end)
    if ok and c and c.IsValid and c:IsValid() then return c, "CurrentHealth", "StandardHealthValue" end
    ok, c = pcall(function() return a.BP_AIComponent end)
    if ok and c and c.IsValid and c:IsValid() then return c, "Health", "MaxHealth" end
end

local function lifeText(a)
    local c, now, full = life(a)
    return c and string.format("%.1f,%.1f", c[now], c[full]) or ""
end

local function setLife(a, text)
    local now, full = text:match("^([%d%.%-]+),([%d%.%-]+)$")
    local c, n, f = life(a)
    if not c or not now then return end
    now, full = tonumber(now), tonumber(full)
    if n == "Health" then now, full = math.floor(now), math.floor(full) else c.MaxHealth = full end
    c[n], c[f] = now, full
end

local function materialOf(a)
    local m = a.Mesh:GetMaterial(0)
    local parent = valid(m) and m:GetFullName():match("^MaterialInstanceDynamic") and m.Parent or m
    return path(parent)
end

-- Host: Ein Gast sieht dieses Wesen zum ersten Mal.
net.on("Who", function(controller, text)
    local e = list[tonumber(text)]
    if not e or not valid(e.actor) then return end
    local a, at, dead = e.actor, "", isZombie(e.actor) and e.actor["IsDead?"]
    if dead then
        local p = a.Mesh:GetSocketLocation(FName("Pelvis"))
        at = string.format("%.0f,%.0f,%.0f", p.X, p.Y, p.Z)
    end
    local s = a.Mesh.RelativeScale3D
    net.toGuest(controller, "Look", table.concat({text, path(a.Mesh.SkeletalMesh), materialOf(a), string.format("%.3f,%.3f,%.3f,%.1f", s.X, s.Y, s.Z, a.Mesh.RelativeLocation.Z),
        lifeText(a), at, isZombie(a) and a.Name:ToString():gsub(";", " ") or ""}, ";"))
end)

local function find(p)
    if p == "" then return end
    local o = StaticFindObject(p)
    if not valid(o) then LoadAsset(p) o = StaticFindObject(p) end
    return valid(o) and o or nil
end

local function dress(look)
    local a = look.actor
    if path(a.Mesh.SkeletalMesh) == look.mesh then return end
    local mesh, material = find(look.mesh), find(look.material)
    if not mesh then return end
    a.Mesh:SetSkinnedAssetAndUpdate(mesh, false)
    if material then a.Mesh:SetMaterial(0, material) end
    a.Mesh:SetRelativeScale3D(look.scale)
    if look.zombie then a:EyesColour(a.EyesEmissiveColour, 10) end
end

-- Art und Namen erst übernehmen, wenn das Spiel beim Gast fertig gewürfelt hat, sonst hängt es seine eigene Art noch an.
local function become(look)
    local a, name = look.actor, look.kind
    look.kind = nil
    if a["IsDead?"] then return end
    for _, k in ipairs(KINDS) do
        if name:find(k[1], 1, true) then
            a["Archetype_" .. k[2]](a)
            -- Strahlung, Schreie und Ähnliches löst weiterhin nur der Host aus.
            for _, event in ipairs({"Event_Rad", "Event_Grenadier", "Event_Screamer"}) do
                StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):K2_ClearTimer(a, event)
            end
            break
        end
    end
    a.Name = FText(name)
    -- Beim Gast schiebt Unreal das Modell beim Glätten der Bewegung immer auf die gemerkte Höhe, Kriechende steckten im Boden.
    local at = a.Mesh.RelativeLocation
    a:CacheInitialMeshOffset({X = at.X, Y = at.Y, Z = look.height}, a.Mesh.RelativeRotation)
    setLife(a, look.life)
end

net.on("Look", function(_, text)
    local id, mesh, material, sx, sy, sz, z, hp, at, name = text:match("^(%d+);([^;]*);([^;]*);([^,]*),([^,]*),([^,]*),([^;]*);([^;]*);([^;]*);(.*)$")
    local look = looks[tonumber(id)]
    if not look or not valid(look.actor) then return end
    local a = look.actor
    look.zombie = name ~= ""
    look.mesh, look.material, look.scale = mesh, material, {X = tonumber(sx), Y = tonumber(sy), Z = tonumber(sz)}
    look.kind, look.life, look.height = look.zombie and name or nil, hp, tonumber(z)
    setLife(a, hp)
    dress(look)
    local x, y, z = at:match("^([^,]*),([^,]*),([^,]*)$")
    if x and look.zombie then corpses.fall(a, {X = tonumber(x), Y = tonumber(y), Z = tonumber(z)}) end
end)

net.on("Life", function(_, text)
    local id, hp = text:match("^(%d+);(.*)$")
    local look = looks[tonumber(id)]
    if look and valid(look.actor) then look.life = hp setLife(look.actor, hp) end
end)

net.on("Move", function(_, text)
    local id, montage = text:match("^(%d+);(.*)$")
    local look = looks[tonumber(id)]
    local m = look and valid(look.actor) and find(montage)
    if m then look.actor:PlayAnimMontage(m, 1, FName("None")) end
end)

local function moved(a, montage)
    if session.role ~= "host" or not valid(a) or not valid(montage) then return end
    local id = number(a)
    if not id or not list[id] or not list[id].zombie then return end
    for _, controller in ipairs(net.guests()) do
        if valid(controller.Pawn) and controller.Pawn:GetDistanceTo(a) < NEAR then net.toGuest(controller, "Move", id .. ";" .. path(montage)) end
    end
end

local function hook()
    hooked = true
    RegisterHook("/Script/Engine.Character:PlayAnimMontage", function(self, montage) moved(self:get(), montage:get()) end)
    local proxy = "/Script/AnimGraphRuntime.PlayMontageCallbackProxy:CreateProxyObjectForPlayMontage"
    if valid(StaticFindObject(proxy)) then
        RegisterHook(proxy, function(_, mesh, montage) if valid(mesh:get()) then moved(mesh:get():GetOwner(), montage:get()) end end)
    end
end

function beings.fast()
    if session.role ~= "host" then return end
    local guests
    for id, e in pairs(list) do
        if valid(e.actor) then
            local text = lifeText(e.actor)
            if text ~= e.life then
                e.life = text
                guests = guests or net.guests()
                for _, controller in ipairs(guests) do net.toGuest(controller, "Life", id .. ";" .. text) end
            end
        else
            list[id] = nil
        end
    end
end

function beings.tick()
    if not session.role then list, waiting, looks, nextId = {}, {}, {}, 1 return end
    local pc = session.localController()
    if not pc or not valid(pc:GetWorld().NetDriver) then return end
    if not hooked and session.role == "host" then hook() end
    local still = {}
    each(pc:GetWorld(), function(a)
        a.CharacterMovement.NavAgentProps.bCanSwim = false -- siehe water.lua
        local id = number(a)
        if session.role == "host" then
            if id then
                if not list[id] then list[id] = {actor = a, life = lifeText(a), zombie = isZombie(a)} end
            else
                -- Art und Modell würfelt das Spiel erst nach gut einer Sekunde aus.
                local name = a:GetFullName()
                local age = (waiting[name] or 0) + 1
                if age < 3 then still[name] = age else
                    a.AnimRootMotionTranslationScale = 1 + nextId * STEP
                    list[nextId] = {actor = a, life = lifeText(a), zombie = isZombie(a)}
                    nextId = nextId % 60000 + 1
                end
            end
        elseif a.Role == 1 then
            if isZombie(a) and a.CrawlerArchetypeChance ~= 0 then for _, c in ipairs(CHANCES) do a[c .. "ArchetypeChance"] = 0 end end
            if not id then return end
            if not looks[id] or not valid(looks[id].actor) or looks[id].name ~= a:GetFullName() then
                looks[id] = {actor = a, name = a:GetFullName(), age = 0}
                net.toHost("Who", tostring(id))
            elseif looks[id].mesh then
                dress(looks[id])
            end
            looks[id].age = looks[id].age + 1
            if looks[id].kind and looks[id].age > 3 then become(looks[id]) end
        end
    end)
    waiting = still
end

return beings
