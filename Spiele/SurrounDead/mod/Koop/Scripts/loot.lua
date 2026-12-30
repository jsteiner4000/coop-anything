-- F9: Loot auf der Karte ein- und ausblenden. Der Gast kennt nur, was nahe bei ihm liegt, deshalb schickt ihm der Host die Liste.
local session = require("session")
local net = require("net")
local ui = require("ui")
local valid = session.valid
local loot = {}

local NEAREST = 300 -- in der Welt stehen rund 3000 Behälter
local SIZE = 8
local GROUND = {"BP_StaticMeshPickup_C", "BP_SkeletalMeshPickup_C"}
local COLORS = {
    w = {R = 1, G = 0.22, B = 0.12, A = 1}, -- Waffen, Munition, Militär
    m = {R = 0.2, G = 0.9, B = 0.35, A = 1}, -- Medizin
    c = {R = 1, G = 0.7, B = 0.12, A = 1}, -- übrige Kisten
    g = {R = 0.9, G = 0.95, B = 1, A = 1}, -- liegt lose am Boden
}

local on, seconds = false, 0 -- seconds: seit die Karte offen ist
local list = {} -- {x, y, Farbe}
local dots, owner, drawn = {}, nil, nil

local function collect(pawn)
    local found, me, here = {}, pawn:K2_GetActorLocation(), pawn:GetWorld():GetAddress()
    local function add(a, kind)
        if a:GetWorld():GetAddress() ~= here then return end
        local at = a:K2_GetActorLocation()
        found[#found + 1] = {x = at.X, y = at.Y, kind = kind, far = (at.X - me.X) ^ 2 + (at.Y - me.Y) ^ 2}
    end
    for _, a in ipairs(FindAllOf("BP_LootContainer_C") or {}) do
        -- Durchsuchte und selbst als Lager markierte Behälter zählen nicht.
        if valid(a) and not a.bActorIsBeingDestroyed and not a.BP_JigMultiplayer["Looted?"] and not a.MarkedAsStorageContainer then
            local name = a:GetClass():GetFName():ToString()
            add(a, name:find("Medical") and "m" or (name:find("Ammo") or name:find("Mil") or name:find("Police")) and "w" or "c")
        end
    end
    for _, class in ipairs(GROUND) do
        for _, a in ipairs(FindAllOf(class) or {}) do
            if valid(a) and not a.bActorIsBeingDestroyed and not valid(a:GetAttachParentActor()) then add(a, "g") end
        end
    end
    table.sort(found, function(p, q) return p.far < q.far end)
    local parts = {}
    for i = 1, math.min(#found, NEAREST) do parts[i] = string.format("%.0f,%.0f,%s", found[i].x, found[i].y, found[i].kind) end
    return table.concat(parts, ";")
end

local function take(text)
    list, drawn = {}, nil
    for x, y, kind in text:gmatch("(%-?%d+),(%-?%d+),(%a)") do list[#list + 1] = {x = tonumber(x), y = tonumber(y), color = COLORS[kind]} end
end

net.on("LootWanted", function(controller) if valid(controller.Pawn) then net.toGuest(controller, "Loot", collect(controller.Pawn)) end end)
net.on("Loot", function(_, text) take(text) end)

-- Offene Karte der eigenen Figur
local function map()
    local pc = session.localController()
    if not session.role or not pc or not valid(pc.Pawn) or pc.Pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
    local component = pc.Pawn.MinimapSystemComponent
    if valid(component) and component.MapToggled and valid(component.MapWidget) then return component.MapWidget, pc end
end

-- Die Karte rechnet nur für Objekte um, nicht für Orte. Zwei feste Orte der Welt ergeben den Maßstab.
-- Sie liegt quer: Rechts auf der Karte ist Y in der Welt, oben ist X.
local anchors
local function scaleOf(widget)
    if not anchors or not valid(anchors[1]) or not valid(anchors[2]) then
        local low, high
        for _, a in ipairs(FindAllOf("BP_POIManager_C") or {}) do
            if valid(a) and valid(a:GetWorld()) then
                local at = a:K2_GetActorLocation()
                if not low or at.X + at.Y < low.sum then low = {actor = a, sum = at.X + at.Y} end
                if not high or at.X + at.Y > high.sum then high = {actor = a, sum = at.X + at.Y} end
            end
        end
        if not low or low.actor == high.actor then return end
        anchors = {low.actor, high.actor}
    end
    local world, shown = {}, {}
    for i, a in ipairs(anchors) do
        local at = {}
        widget["Calculate Actor Position"](widget, a, at)
        at = at.Location or at
        world[i], shown[i] = a:K2_GetActorLocation(), {X = at.X, Y = at.Y}
    end
    local fx = (shown[2].X - shown[1].X) / (world[2].Y - world[1].Y)
    local fy = (shown[2].Y - shown[1].Y) / (world[2].X - world[1].X)
    return function(x, y) return shown[1].X + (y - world[1].Y) * fx, shown[1].Y + (x - world[1].X) * fy end
end

local function hide()
    for _, d in ipairs(dots) do if valid(d) then d:SetVisibility(1) end end
    drawn = nil
end

local function draw(widget)
    if owner ~= widget:GetFullName() then owner, dots, drawn = widget:GetFullName(), {}, nil end
    local zoom = widget.PlayerTexture.RenderTransform.Scale -- das Spiel gleicht damit den Zoom aus
    local place = scaleOf(widget)
    if not place then return end
    local x0, y0 = place(0, 0)
    local state = string.format("%.3f %.1f %.1f", zoom.X, x0, y0)
    if drawn == state then return end
    drawn = state
    local layer = widget.PlayerTexture:GetParent()
    for i, item in ipairs(list) do
        local d = dots[i]
        if not d then
            d = ui.new("Image", widget)
            d:SetDesiredSizeOverride({X = SIZE, Y = SIZE})
            d:SetRenderTransformAngle(45)
            local slot = layer:AddChildToOverlay(d)
            slot:SetHorizontalAlignment(2)
            slot:SetVerticalAlignment(2)
            dots[i] = d
        end
        local x, y = place(item.x, item.y)
        d:SetColorAndOpacity(item.color)
        d:SetRenderTranslation({X = x, Y = y})
        d:SetRenderScale({X = zoom.X, Y = zoom.Y})
        d:SetVisibility(3)
    end
    for i = #list + 1, #dots do dots[i]:SetVisibility(1) end
end

function loot.toggle()
    local pc = session.localController()
    if not session.role or not pc or not valid(pc.Pawn) or not valid(pc:GetWorld().NetDriver) then return end
    on, seconds = not on, 0
    if not on then hide() end
    session.notify(on and "Loot on map: ON" or "Loot on map: OFF")
    if on then loot.tick() end
end
RegisterKeyBind(Key.F9, function() ExecuteInGameThread(loot.toggle) end)

function loot.tick()
    if not session.role then on, list, dots, owner, anchors = false, {}, {}, nil, nil return end
    if not on then return end
    local _, pc = map()
    -- Beim Einschalten sofort, danach alle fünf Sekunden und nur bei offener Karte
    if seconds % 5 == 0 and (pc or seconds == 0) then
        if session.role == "host" then take(collect(session.localController().Pawn)) else net.toHost("LootWanted") end
    end
    seconds = pc and seconds + 1 or 5
end

function loot.fast()
    if not on then return end
    local widget = map()
    if widget then draw(widget) end
end

loot.collect, loot.scaleOf = collect, scaleOf -- für die Probe in tools/lua/loot.lua

return loot
