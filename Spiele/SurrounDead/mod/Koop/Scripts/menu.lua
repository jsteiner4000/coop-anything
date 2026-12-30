-- Koop-Menü im Hauptmenü, gebaut nach docs/entwurf/koop-menue.html
local session = require("session")
local link = require("link")
local ui = require("ui")
local restart = require("restart")
local valid = session.valid
local menu = {}

local known      -- Hauptmenü, das unsere Zeile schon hat
local root       -- offene Koop-Seite
local page, chosen, slots, drawn
local doomed     -- die gewählte Welt soll gelöscht werden, die Rückfrage steht in ihrer Zeile
local opened     -- nach dem Neustart über "Co-op" geht die Seite einmal von allein auf
local DARK = {R = 0, G = 0, B = 0}
local RED = {R = 0.35, G = 0.03, B = 0.02}
local THUMB = 64

local render

local function close()
    if valid(root) then root:RemoveFromParent() end
    root, page, drawn = nil, nil, nil
    if valid(known) then known.MainMenu:SetVisibility(0) end
end

local function show(name)
    page, drawn, doomed = name, nil, nil
    if name == "host" and not slots then
        slots = {}
        local pc, list = session.localController(), known.SaveMenu
        local found = session.saves():GetSortedSaveSlots(pc)
        local function add(v)
            local slot = (v.get and v:get() or v):ToString()
            if slot == "KoopGast" then return end -- Rest von Testversion 7, keine Welt
            -- Das Spielmenü schreibt Tag, Datum und Figur selbst in seine Felder.
            list:SetCurrentSaveSlotByName(slot)
            slots[#slots + 1] = {
                slot = slot,
                day = list.SurvivedDaysText:GetText():ToString(),
                date = list.DateText:GetText():ToString():gsub("^.-:%s*", ""),
                name = list.NameText:GetText():ToString():gsub("^.-:%s*", ""),
                image = session.saves():ImportSaveThumbnail(pc, slot),
            }
        end
        if type(found) == "table" then for _, v in pairs(found) do add(v) end else found:ForEach(function(_, v) add(v) end) end
        chosen = #slots > 0 and 1 or 0
    end
    render()
end

-- Zeile: Knopf als Fläche, Bild und Texte darüber
local function row(list, tree, data)
    local canvas = ui.new("CanvasPanel", tree)
    local box = ui.new("SizeBox", tree)
    box:SetHeightOverride(94 * 1.2)
    box:SetContent(canvas)
    if data.click then
        ui.fill(canvas, ui.button("", 1, data.click, data.on and {R = 0.9, G = 0.88, B = 0.82} or DARK, data.on and {0.15, 0.2, 0.25} or {0.32, 0.5, 0.75}))
        if data.on then
            for _, e in ipairs({{0, 0, 888, 2}, {0, 86, 888, 2}, {0, 0, 2, 88}, {886, 0, 2, 88}}) do ui.at(canvas, ui.block(tree, ui.WHITE), e[1], e[2], e[3], e[4]) end
        end
    else
        ui.at(canvas, ui.block(tree, {R = 0, G = 0, B = 0, A = 0.32}), 0, 0, 888, 88)
    end
    if valid(data.image) then
        local image = ui.block(tree, ui.WHITE)
        image:SetBrushFromTexture(data.image, false)
        ui.at(canvas, image, 12, 12, THUMB, THUMB)
    else
        ui.at(canvas, ui.block(tree, data.tint or {R = 0.033, G = 0.038, B = 0.023, A = 1}), 12, 12, THUMB, THUMB)
        ui.at(canvas, ui.text(tree, data.sign, 26, nil, 1), 12, 26, THUMB, 40)
    end
    ui.at(canvas, ui.text(tree, data.title, 22), 96, 16, 560, 32)
    ui.at(canvas, ui.text(tree, data.info, 15, ui.SOFT), 96, 48, 560, 26)
    if data.right then ui.at(canvas, ui.text(tree, data.right, 15, ui.SOFT, 2), data.button and 496 or 640, 33, 228, 26) end
    if data.button then ui.at(canvas, ui.button(data.button, 21, data.press, data.tone or ui.GREEN, {1, 1, 1}), data.cancel and 624 or 752, 18, 116, 52) end
    if data.cancel then ui.at(canvas, ui.button("Keep", 21, data.cancel), 752, 18, 116, 52) end
    if data.dim then canvas:SetRenderOpacity(0.55) end
    list:AddChild(box)
end

local TINTS = {{R = 0.105, G = 0.147, B = 0.042, A = 1}, {R = 0.195, G = 0.093, B = 0.03, A = 1}, {R = 0.045, G = 0.115, B = 0.147, A = 1}}
function menu.tint(name) return TINTS[(#name > 0 and utf8.codepoint(name, 1) or 0) % #TINTS + 1] end
function menu.initial(name) return #name > 0 and utf8.char(utf8.codepoint(name, 1)):upper() or "?" end

-- Alles, was die Seite zeigt. Ändert sich der Text nicht, wird nicht neu gezeichnet.
local function signature(state)
    local s = {page, tostring(chosen), tostring(doomed), state.status:match("^error.*") or "", session.role or "", session.message or ""}
    for _, f in ipairs(state.friends) do s[#s + 1] = f.id .. tostring(f.hosting) .. f.name end
    return table.concat(s, "|")
end

function render()
    if not page or not valid(known) then return end
    local state = link.read()
    local now = signature(state)
    if now == drawn then return end
    drawn = now
    if valid(root) then root:RemoveFromParent() end
    ui.forget()
    known.MainMenu:SetVisibility(1)

    local tree = known.WidgetTree
    root = ui.new("CanvasPanel", tree)
    local slot = known.MainMenu:GetParent():AddChildToOverlay(root)
    slot:SetHorizontalAlignment(0) slot:SetVerticalAlignment(0)
    local blur = ui.new("BackgroundBlur", tree)
    blur:SetBlurStrength(15)
    ui.fill(root, blur)

    for i, e in ipairs({{"host", "Host Game", "Open your world to your Steam friends."}, {"join", "Join Friend", "Play in a friend's world."}}) do
        local y = 157 + (i - 1) * 129
        ui.at(root, ui.button(e[2], 37, function() if not session.role then session.message = nil show(e[1]) end end, DARK, page == e[1] and {0.7, 0.75, 0.8} or nil), 52, y, 417, 48)
        ui.at(root, ui.text(tree, e[3], 15, nil, 1), 52, y + 54, 417, 26)
    end

    ui.at(root, ui.panel(tree), 560, 157, 960, 640)
    local host = page == "host"
    ui.at(root, ui.text(tree, host and "Choose a world" or "Friends in SurrounDead", 30), 596, 186, 860, 42)
    ui.at(root, ui.text(tree, host and "Your save is backed up before you start." or "This list updates by itself.", 16, ui.SOFT), 596, 228, 860, 28)
    local list = ui.new("ScrollBox", tree)
    ui.at(root, list, 596, 274, 888, 418)

    local foot
    if host then
        for i, s in ipairs(slots) do
            local on = chosen == i
            local ask = on and doomed
            row(list, tree, {image = s.image, sign = "?", title = s.name:match("%S") and s.name or s.slot, info = ask and "Delete this world for good?" or s.day, right = not ask and s.date or nil, on = on,
                click = function() chosen, doomed = i, nil render() end,
                button = on and "Delete" or nil, tone = ask and RED or DARK, cancel = ask and function() doomed = nil render() end or nil,
                press = function()
                    if session.role then return end
                    if not doomed then doomed = true return render() end
                    session.delete(known.SaveMenu, s.slot)
                    slots = nil
                    show("host")
                end})
        end
        row(list, tree, {sign = "+", title = "New world", info = "Start from day 1 together", on = chosen == 0, click = function() chosen, doomed = 0, nil render() end})
        foot = "Only your Steam friends can join."
        ui.at(root, ui.button("Start Hosting", 21, function()
            if session.role then return end
            local s = slots[chosen]
            session.host(s and s.slot)
        end, ui.GREEN, {1, 1, 1}), 1278, 717, 206, 52)
    else
        for _, f in ipairs(state.friends) do
            row(list, tree, {sign = menu.initial(f.name), tint = menu.tint(f.name), title = f.name, info = f.hosting and "Hosting a world" or "In game, not hosting", dim = not f.hosting,
                button = f.hosting and "Join" or nil, press = function() if not session.role then session.join(f.id) render() end end})
        end
        if #state.friends == 0 then ui.at(root, ui.text(tree, "None of your Steam friends are in SurrounDead right now.", 18), 596, 290, 860, 30) end
        foot = "You start with basic gear. Your own save stays untouched."
    end
    local problem = session.message or state.status:match("^error (.*)")
    if session.role == "guest" then foot = "Connecting to your friend..." elseif problem then foot = problem end
    ui.at(root, ui.text(tree, foot, 16), 596, 731, host and 660 or 888, 28)
    ui.at(root, ui.button("[Esc] Back", 18, menu.back), -127, -44, 114, 33, 1, 1)
end

function menu.back()
    if not page then return end
    if session.role == "guest" then session.leave() end
    session.message = nil
    close()
end

-- Hostet gerade ein Freund, zeigt „Co-op“ gleich die Seite zum Beitreten.
local function open()
    slots = nil
    for _, f in ipairs(link.read().friends) do if f.hosting then return show("join") end end
    show("host")
end

-- Neue Zeile „Co-op“ unter „Load“: Die Liste kann nur hinten anfügen, deshalb wird sie neu aufgebaut.
local function insertRow(live)
    local box, kids = live.Load:GetParent(), {}
    for i = 0, box:GetChildrenCount() - 1 do
        local c = box:GetChildAt(i)
        local s = c.Slot
        kids[#kids + 1] = {child = c, h = s.HorizontalAlignment, v = s.VerticalAlignment, rule = s.Size.SizeRule, value = s.Size.Value}
    end
    local function add(child, like)
        local s = box:AddChildToVerticalBox(child)
        s:SetHorizontalAlignment(like.h) s:SetVerticalAlignment(like.v)
        s:SetSize({SizeRule = like.rule, Value = like.value})
    end
    local entry
    entry = ui.button("Co-op", 20, function() if restart.needed then restart.begin(entry.ButtonText) else open() end end)
    entry.Button:SetStyle(live.Load.WidgetStyle)
    box:ClearChildren()
    for i, k in ipairs(kids) do
        add(k.child, k)
        if k.child:GetAddress() == live.Load:GetAddress() then
            local gap = ui.new("Spacer", live.WidgetTree)
            gap:SetSize(kids[i + 1].child.Size)
            add(gap, kids[i + 1])
            add(entry, k)
        end
    end
    entry.ButtonText:SetFont(live.LoadText.Font)
    entry.ButtonText.Slot:SetHorizontalAlignment(live.LoadText.Slot.HorizontalAlignment)
    entry.ButtonText.Slot:SetPadding(live.LoadText.Slot.Padding)
    local size = box.Slot:GetSize()
    box.Slot:SetSize({X = size.X, Y = size.Y * 6 / 5})
end

function menu.tick()
    local live = session.shown("MenuWidget_C")
    if not live then known, root, page = nil, nil, nil return end
    if not valid(known) or known:GetAddress() ~= live:GetAddress() then
        known, root, page, slots = live, nil, nil, nil
        insertRow(live)
        if session.message then show(session.page) elseif not restart.needed and not opened then open() end
        opened = true
    end
    restart.tick()
    render()
end

RegisterKeyBind(Key.ESCAPE, function() ExecuteInGameThread(menu.back) end)

return menu
