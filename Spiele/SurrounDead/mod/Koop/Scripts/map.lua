-- Karte: Beim Gast legt das Spiel gar keine an. Außerdem zeigt sie den eigenen Pfeil sonst nur mit GPS-Gerät.
-- Im Koop sieht jeder sich selbst und die Mitspieler mit Namen.
local session = require("session")
local outfit = require("outfit")
local menu = require("menu")
local ui = require("ui")
local valid = session.valid
local map = {}

local SHOWN = 4 -- sichtbar, fängt aber keine Klicks ab
local HIDDEN = 1
local open = false
local dots, owner = {}, nil -- Name -> {Pfeil, Schrift}, gelten für eine Kartenanzeige

local function ready()
    local pc = session.localController()
    if session.role and pc and valid(pc:GetWorld().NetDriver) and valid(pc.Pawn) and pc.Pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then return pc end
end

local function dot(widget, name)
    local layer = widget.PlayerTexture:GetParent()
    local arrow, label = ui.new("Image", widget), ui.text(widget, name, 13, nil, 1)
    arrow:SetBrush(widget.PlayerTexture.Brush)
    local tint = menu.tint(name) -- aufgehellt, die Karte ist dunkel
    arrow:SetColorAndOpacity({R = 0.3 + tint.R * 0.7, G = 0.3 + tint.G * 0.7, B = 0.3 + tint.B * 0.7, A = 1})
    arrow:SetVisibility(3)
    for _, w in ipairs({arrow, label}) do
        local slot = layer:AddChildToOverlay(w)
        slot:SetHorizontalAlignment(2)
        slot:SetVerticalAlignment(2)
    end
    return {arrow = arrow, label = label}
end

function map.tick()
    local pc = ready()
    if not pc then dots, owner = {}, nil return end
    local component = pc.Pawn.MinimapSystemComponent
    if valid(component) and not valid(component.MapWidget) then component:Event_ConstructMap() end
    if session.role == "host" then
        -- Sonst verschwinden Mitspieler ab 150 m, auf der Karte sollen sie bleiben.
        for _, p in ipairs(session.characters(pc:GetWorld())) do p.bAlwaysRelevant = true end
    end
end

function map.fast()
    local pc = ready()
    local component = pc and pc.Pawn.MinimapSystemComponent
    if not component or not valid(component) or not component.MapToggled or not valid(component.MapWidget) then open = false return end
    local widget = component.MapWidget
    if owner ~= widget:GetFullName() then owner, dots = widget:GetFullName(), {} end
    widget.PlayerTexture:SetVisibility(SHOWN)
    if not open then
        open = true
        local hint = StaticFindObject(widget.WidgetTree:GetFullName():match("^%S+ (.+)$") .. ".TextBlock_1")
        if valid(hint) then hint:SetVisibility(HIDDEN) end -- „You require a GPS to see your location“
        widget:SetScreenPositionToPlayer()
    end
    local scale = widget.PlayerTexture.RenderTransform.Scale -- das Spiel gleicht damit den Zoom aus
    local seen = {}
    for _, p in ipairs(session.characters(pc:GetWorld())) do
        local name = p:GetAddress() ~= pc.Pawn:GetAddress() and valid(p.PlayerState) and outfit.nameIn(p.PlayerState:GetPlayerName():ToString())
        if name then
            name = session.clean(name)
            seen[name] = true
            dots[name] = dots[name] or dot(widget, name)
            local at = {}
            widget["Calculate Actor Position"](widget, p, at)
            at = at.Location or at
            dots[name].arrow:SetRenderTranslation({X = at.X, Y = at.Y})
            dots[name].arrow:SetRenderTransformAngle(p:K2_GetActorRotation().Yaw)
            dots[name].label:SetRenderTranslation({X = at.X, Y = at.Y + 24 * scale.Y})
            dots[name].arrow:SetRenderScale({X = scale.X, Y = scale.Y})
            dots[name].label:SetRenderScale({X = scale.X, Y = scale.Y})
        end
    end
    for name, d in pairs(dots) do
        d.arrow:SetVisibility(seen[name] and 3 or HIDDEN)
        d.label:SetVisibility(seen[name] and 3 or HIDDEN)
    end
end

return map
