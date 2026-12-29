-- Bausteine im Stil des Spiels. Maße wie im Entwurf: Bild 1600x900, das Spiel rechnet in 1920x1080.
local ui = {}
local SCALE, FONT = 1.2, 0.9
local WIDGET = "/Game/UI/Menus/ButtonWidget.ButtonWidget_C"
local clicks = {}
local hooked = false

local function valid(o) return o ~= nil and o:IsValid() end
local function umg(name) return StaticFindObject("/Script/UMG." .. name) end
local function color(r, g, b, a) return {R = r, G = g, B = b, A = a} end
ui.WHITE, ui.SOFT, ui.GREEN = color(1, 1, 1, 1), color(0.72, 0.70, 0.63, 1), color(0.115, 0.212, 0.034, 1)

function ui.new(name, owner) return StaticConstructObject(umg(name), owner) end

function ui.at(canvas, child, x, y, w, h, ax, ay)
    local slot = canvas:AddChildToCanvas(child)
    ax, ay = ax or 0, ay or 0
    slot:SetAnchors({Minimum = {X = ax, Y = ay}, Maximum = {X = ax, Y = ay}})
    slot:SetPosition({X = x * SCALE, Y = y * SCALE})
    slot:SetSize({X = w * SCALE, Y = h * SCALE})
    return slot
end

function ui.fill(canvas, child)
    local slot = canvas:AddChildToCanvas(child)
    slot:SetAnchors({Minimum = {X = 0, Y = 0}, Maximum = {X = 1, Y = 1}})
    slot:SetOffsets({Left = 0, Top = 0, Right = 0, Bottom = 0})
end

-- Schrift samt Umriss und Schatten kommt aus dem Spielmenü.
function ui.text(owner, text, size, tint, align)
    local t = ui.new("TextBlock", owner)
    local font = StaticFindObject("/Game/UI/Menus/ButtonWidget.ButtonWidget_C:WidgetTree.ButtonText").Font
    font.Size = size * FONT
    t:SetFont(font)
    t:SetText(FText(text))
    t:SetColorAndOpacity({SpecifiedColor = tint or ui.WHITE, ColorUseRule = 0})
    t:SetShadowOffset({X = 2, Y = 2})
    t:SetShadowColorAndOpacity(color(0, 0, 0, 0.8))
    t:SetJustification(align or 0)
    t:SetTextOverflowPolicy(1) -- zu lange Namen enden mit „…“
    t:SetVisibility(3)
    return t
end

function ui.block(owner, tint)
    local b = ui.new("Image", owner)
    b:SetColorAndOpacity(tint)
    b:SetVisibility(3)
    return b
end

function ui.panel(owner)
    local b = ui.new("Border", owner)
    local brush = b.Background
    brush.DrawAs = 4 -- abgerundet wie die Kästen im Hauptmenü
    brush.OutlineSettings.CornerRadii = {X = 20, Y = 20, Z = 20, W = 20}
    brush.OutlineSettings.RoundingType = 0
    b:SetBrush(brush)
    b:SetBrushColor(color(0.006, 0.005, 0.004, 0.78))
    return b
end

local function restyle(button, tint, strength)
    local style = button.WidgetStyle
    for i, k in ipairs({"Normal", "Hovered", "Pressed"}) do
        style[k].TintColor.SpecifiedColor = color(tint.R * (0.8 + 0.2 * i), tint.G * (0.8 + 0.2 * i), tint.B * (0.8 + 0.2 * i), strength[i])
    end
    button:SetStyle(style)
end

-- Knopf des Spiels mit eigenem Aussehen. onClick läuft im Spiel-Thread.
function ui.button(text, size, onClick, tint, strength)
    local pc = require("session").localController()
    local w = umg("Default__WidgetBlueprintLibrary"):Create(pc, StaticFindObject(WIDGET), pc)
    clicks[w:GetAddress()] = {widget = w, fn = onClick}
    if not hooked then
        hooked = true
        RegisterHook(WIDGET .. ":BndEvt__ButtonWidget_Button_K2Node_ComponentBoundEvent_0_OnButtonClickedEvent__DelegateSignature", function(self)
            local c = clicks[self:get():GetAddress()]
            if c then ExecuteInGameThread(c.fn) end
        end)
    end
    w.Text = FText(text)
    w.TextSize = size * FONT
    restyle(w.Button, tint or color(0, 0, 0, 0), strength or {0.25, 0.5, 0.75})
    return w
end

-- Unsichtbare Hülle für Anzeigen im laufenden Spiel.
function ui.shell(content)
    local w = ui.button("", 1, function() end, nil, {0, 0, 0})
    local slot = w.Button:SetContent(content)
    slot:SetPadding({Left = 0, Top = 0, Right = 0, Bottom = 0})
    slot:SetHorizontalAlignment(0) slot:SetVerticalAlignment(0)
    w:SetVisibility(3)
    return w
end

function ui.forget()
    for k, c in pairs(clicks) do if not valid(c.widget) then clicks[k] = nil end end
end

return ui
