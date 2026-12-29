-- Nur für Tests: Zustand protokollieren, Befehle aus Datei ausführen, im Kreis laufen.
local session = require("session")
local valid = session.valid
local logPath = os.getenv("KOOP_LOG")
if not logPath then return end
local began = os.time()
S, localPC = session, session.localController

local function append(path, text)
    local f = io.open(path, "a")
    if f then f:write(text, "\n") f:close() end
end
function out(...)
    local p = table.pack(...)
    for i = 1, p.n do p[i] = tostring(p[i]) end
    append(logPath .. ".out", os.date("%H:%M:%S ") .. table.concat(p, " "))
end
function cmd(c) StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):ExecuteConsoleCommand(localPC(), c, localPC()) end

local function look(pawn)
    local gear, attached = {}, {}
    pawn:GetAttachedActors(attached, true, true)
    for _, a in pairs(attached) do
        a = a.get and a:get() or a
        if valid(a) then gear[#gear + 1] = "Gear" .. a:GetFullName():match("^%S+") .. "=" .. a:GetAttachParentSocketName():ToString() end
    end
    table.sort(gear)
    return require("outfit").describe(pawn) .. ";" .. table.concat(gear, ";")
end

local function snapshot()
    local pc = localPC()
    local players, pawns, net, remote, own, other = 0, 0, false, "null", "", ""
    if pc then
        local world = pc:GetWorld()
        net = valid(world.NetDriver)
        if valid(world.GameState) then players = #world.GameState.PlayerArray end
        for _, p in ipairs(session.characters(world)) do
            pawns = pawns + 1
            if valid(pc.Pawn) and p:GetAddress() == pc.Pawn:GetAddress() then
                own = look(p)
            else
                other = look(p)
                local l = p:K2_GetActorLocation()
                remote = string.format("[%.1f,%.1f,%.1f]", l.X, l.Y, l.Z)
            end
        end
    end
    append(logPath, string.format('{"t":%d,"role":"%s","netDriver":%s,"players":%d,"pawns":%d,"remote":%s,"w":%d,"own":"%s","other":"%s"}', os.time() - began, session.role or "menu", tostring(net), players, pawns, remote, os.time(), own, other))
end

LoopInGameThreadWithDelay(1000, function()
    local ok, err = pcall(snapshot)
    if not ok then out("snapshot", err) end
    local path = logPath .. ".cmd.lua"
    local f = io.open(path, "r")
    if not f then return end
    local src = f:read("a")
    f:close()
    os.remove(path)
    local fn, syntax = load(src, "cmd")
    if not fn then out("SYNTAX", syntax) return end
    local fine, res = pcall(fn)
    out(fine and "OK" or "FEHLER", res)
end)
LoopInGameThreadWithDelay(16, function()
    if not WALK then return end
    local pc = localPC()
    if not (pc and valid(pc.Pawn)) then return end
    local a = os.clock() * 0.8
    pc.Pawn:AddMovementInput({X = math.cos(a), Y = math.sin(a), Z = 0}, 1.0, true)
end)
out("gestartet")
-- wirklich zu sehen: auch alle Eltern und das umgebende Fenster
local function seen(w)
    while valid(w) do
        if not w:IsVisible() then return false end
        local p = w:GetParent()
        if not valid(p) then
            if w.IsInViewport and w:GetFullName():match("^%w+_C ") and w:IsInViewport() then return true end
            if not w:GetOuter():GetFullName():match("^WidgetTree ") then return w:IsInViewport() end
            p = w:GetOuter():GetOuter()
        end
        w = p
    end
    return false
end
-- Knopf auslösen: über seine Beschriftung oder über einen Text in derselben Zeile
function press(text)
    for _, t in ipairs(FindAllOf("TextBlock") or {}) do
        if valid(t) and t:GetFullName():find("Transient", 1, true) and t:GetText():ToString() == text and seen(t) then
            local p = t:GetParent()
            if valid(p) and p:GetFullName():match("^%w+Box ") then p = p:GetParent() end
            if valid(p) and p:GetFullName():match("^CanvasPanel ") then
                for i = p:GetChildrenCount() - 1, 0, -1 do
                    local c = p:GetChildAt(i)
                    if c:GetFullName():match("^ButtonWidget_C ") then c.Button.OnClicked:Broadcast() out("GEDRÜCKT", text) return end
                end
            elseif valid(p) and p:GetFullName():match("^Button ") then
                p.OnClicked:Broadcast() out("GEDRÜCKT", text) return
            end
        end
    end
    out("NICHT DA", text)
end
