-- Namen über den Mitspielern und kurze Meldungen, wenn jemand kommt oder geht.
local session = require("session")
local outfit = require("outfit")
local menu = require("menu")
local ui = require("ui")
local valid = session.valid
local players = {}

local SIGHT = 15000 -- cm, weiter weg stehen keine Namen in der Landschaft
local tags = {}   -- Figur -> {name, widget}
local present = {} -- Name -> Anzahl Ticks ohne Figur
local first = true
local toast, toastAge

local function say(title, info, name)
    if valid(toast) then toast:RemoveFromParent() end
    local pc = session.localController()
    local tree = pc
    local canvas = ui.new("CanvasPanel", tree)
    ui.at(canvas, ui.panel(tree), -444, 24, 420, 96, 1, 0)
    ui.at(canvas, ui.block(tree, menu.tint(name)), -428, 40, 64, 64, 1, 0)
    ui.at(canvas, ui.text(tree, menu.initial(name), 26, nil, 1), -428, 54, 64, 40, 1, 0)
    ui.at(canvas, ui.text(tree, title, 21), -348, 44, 308, 32, 1, 0)
    ui.at(canvas, ui.text(tree, info, 15, ui.SOFT), -348, 74, 308, 26, 1, 0)
    toast, toastAge = ui.shell(canvas), 0
    toast:AddToViewport(20)
end

local function tag(pawn, name)
    local class = StaticFindObject("/Script/UMG.WidgetComponent")
    local c = pawn:AddComponentByClass(class, false, {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = {X = 0, Y = 0, Z = 118}, Scale3D = {X = 1, Y = 1, Z = 1}}, false)
    if not valid(c) then return end
    c:SetWidgetSpace(1) -- immer lesbar zum Bildschirm gewandt
    c:SetDrawSize({X = 320, Y = 40})
    c:SetCollisionEnabled(0)
    c:SetWidget(ui.shell(ui.text(pawn, name, 18, nil, 1)))
    return c
end

function players.tick()
    if valid(toast) then
        toastAge = toastAge + 1
        if toastAge > 5 then toast:RemoveFromParent() toast = nil end
    end
    local pc = session.localController()
    if not session.role or not pc or not valid(pc.Pawn) or not valid(pc:GetWorld().NetDriver) then
        if not session.role then tags, present, first = {}, {}, true end
        return
    end
    -- Wer da ist, sagt die Spielerliste: Nach einem Tod fehlt nur kurz die Figur, nicht der Spieler.
    local list = pc:GetWorld().GameState.PlayerArray
    local seen, count, known = {}, #list, 0
    list:ForEach(function(_, e)
        local state = e:get()
        if valid(state) and state:GetAddress() ~= pc.PlayerState:GetAddress() then
            local name = outfit.nameIn(state:GetPlayerName():ToString())
            if name then seen[session.clean(name)] = true end
        end
    end)
    for _ in pairs(present) do known = known + 1 end
    for _, p in ipairs(session.characters(pc:GetWorld())) do
        if p:GetAddress() ~= pc.Pawn:GetAddress() and valid(p.PlayerState) then
            local name = outfit.nameIn(p.PlayerState:GetPlayerName():ToString())
            if name then
                name = session.clean(name)
                local known = tags[p:GetFullName()]
                if not known or known.name ~= name then known = {name = name, widget = tag(p, name)} tags[p:GetFullName()] = known end
                if known.widget and valid(known.widget) then known.widget:SetVisibility(p:GetDistanceTo(pc.Pawn) < SIGHT, false) end
            end
        end
    end
    for name in pairs(seen) do
        if not present[name] then
            if session.role == "guest" and first then say("You joined " .. name, count .. " players in this world", name)
            else say(name .. " joined", count .. " players in this world", name) end
        end
        present[name] = 0
    end
    if next(seen) then first = false end
    for name, gone in pairs(present) do
        if not seen[name] and known > count - 1 then
            present[name] = gone + 1
            if gone >= 2 then present[name] = nil say(name .. " left", count == 1 and "You are on your own again" or count .. " players in this world", name) end
        end
    end
end

return players
