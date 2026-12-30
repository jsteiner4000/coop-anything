-- Fortschritt der Gäste. Er gehört zur Welt des Hosts: Der Host merkt sich jeden Gast laufend und schreibt ihn in den Ordner
-- der Welt, sobald er selbst speichert. So passen Taschen und Kisten immer zusammen. Level und Fähigkeiten kennt nur das
-- Spiel des Gasts, er schickt sie dem Host als Text. Alles liegt in einer Datei je Gast und Welt.
local session = require("session")
local net = require("net")
local valid = session.valid
local progress = {}

local SAVE = "/Game/Blueprints/Saves/Save_Player.Save_Player_C"
local CONTROLLER = "/Game/Blueprints/BP_PlayerController.BP_PlayerController_C"
local GAME = "/Game/Blueprints/SD_GameInstance.SD_GameInstance_C"
local LEVEL = "/Game/Blueprints/Components/LevellingComponent.LevellingComponent_C"
local TREE = "/Game/Blueprints/SkillTree/SkillTree.SkillTree"
local SLOTS = 22 -- Fächer im Inventar einer Figur
local BODY = {MedicalComponent = {"Health", "InfectionAmount", "InfectionTimeLeft"}, ["Hunger&ThirstComponent"] = {"CurrentHunger", "CurrentThirst"},
    RadiationComponent = {"CurrentRadiation"}}
local NUMBERS = {IntProperty = true, DoubleProperty = true, BoolProperty = true}

local records = {} -- beim Host: Kennung -> Stand des Gasts in dieser Sitzung
local worldSaved, seconds, own, hostPawn = false, 0, nil, nil -- own: Fähigkeiten des Hosts vor einer Sekunde
local asked, received, sent, treeFor -- beim Gast
local hooked = {}

local function game() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end
local function isPlayer(pawn) return valid(pawn) and pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" end
local function difficulty(name)
    return StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):GetConsoleVariableBoolValue("Difficulty." .. name)
end

-- Zahlen und Schalter eines Bausteins als Text „Name=Wert;“ und zurück. Angewandt wird nur, was der Baustein selbst kennt.
local function numbers(component, fn)
    component:GetClass():ForEachProperty(function(p)
        if NUMBERS[p:GetClass():GetFName():ToString()] then fn(p:GetFName():ToString()) end
    end)
end
local function describe(component)
    local parts = {}
    numbers(component, function(name) parts[#parts + 1] = name .. "=" .. tostring(component[name]) end)
    return table.concat(parts, ";")
end
local function apply(component, text)
    local values = {}
    for name, value in text:gmatch("([^;=]+)=([^;]+)") do values[name] = value end
    numbers(component, function(name)
        local value, current = values[name], component[name]
        if type(current) == "boolean" then
            if value then component[name] = value == "true" end
        elseif tonumber(value) then
            component[name] = math.type(current) == "integer" and math.floor(tonumber(value)) or tonumber(value)
        end
    end)
end

local function skills(fn)
    for _, a in ipairs(FindAllOf("BP_SkillTreeAsset_C") or {}) do
        if valid(a) then fn(a, a:GetFName():ToString()) end
    end
end

-- Host ------------------------------------------------------------------------------------------------------------------

-- Stand dieser Sitzung, noch nicht mit der Welt gespeichert. Kein Unterordner: Den hält das Spiel für eine Welt, wer sie lädt, fällt unter die Karte.
local function current(id) return "KoopGast_" .. id end
local function inWorld(pc, id)
    local found = {}
    session.saves():GetSlotInfoSaveGame(pc, found)
    local slot = found.SaveGameName and found.SaveGameName:ToString() or ""
    return slot ~= "" and slot .. "/Koop_" .. id or nil
end

local function read(id)
    local name = records[id] and current(id) or inWorld(session.localController(), id)
    if not name or not game():DoesSaveGameExist(name, 0) then return end
    local save = game():LoadGameFromSlot(name, 0)
    if valid(save) and save:IsA(SAVE) then return save end
end

-- Hat dieser Gast hier schon etwas? Dann bekommt er keine Grundausrüstung.
function session.known(id)
    local save = read(id)
    return save ~= nil and #save.MainJigContainers >= SLOTS
end

local function copy(from, to)
    to.MainJigContainers, to.MainUIDs, to.Weights, to.ActionbarUIDs = from.MainJigContainers, from.MainUIDs, from.Weights, from.ActionbarUIDs
end

local function keep(id, r, pawn)
    if pawn["PlayerDead?"] and difficulty("KeepInventory") then r.ready = nil r.loaded = false return end
    local save = game():CreateSaveGameObject(StaticFindObject(SAVE))
    save.Surname = r.text
    if not pawn["PlayerDead?"] then -- was ein Toter trug, liegt bei seiner Leiche
        local jig, body = pawn.BP_JigMultiplayer, {}
        if #jig.MainJigContainers < SLOTS then return end
        save.MainJigContainers, save.MainUIDs, save.Weights = jig.MainJigContainers, jig.MainContainersIDs, jig.InventoryWeight
        for component, names in pairs(BODY) do
            for _, name in ipairs(names) do body[#body + 1] = component .. "." .. name .. "=" .. pawn[component][name] end
        end
        save.Forename = table.concat(body, ";")
    end
    game():SaveGameToSlot(save, current(id), 0)
end

local function restore(pawn, save)
    local pc, jig = session.localController(), pawn.BP_JigMultiplayer
    -- Das Spiel lädt immer aus der Zwischenablage des Hosts: kurz tauschen und sofort zurück.
    local clipboard, mine = session.saves():GetCustomSave(pc, StaticFindObject(SAVE), "", ""), game():CreateSaveGameObject(StaticFindObject(SAVE))
    copy(clipboard, mine)
    copy(save, clipboard)
    local ok, err = pcall(function() jig:SERVER_RequestDataFromSave(jig) end)
    copy(mine, clipboard)
    if not ok then error(err) end
    for component, name, value in save.Forename:ToString():gmatch("([^;.]+)%.([^;=]+)=([^;]+)") do
        for _, allowed in ipairs(BODY[component] or {}) do
            if allowed == name and tonumber(value) then pawn[component][name] = tonumber(value) end
        end
    end
    pawn:SendHealthToClient(pawn.MedicalComponent.Health)
    pawn:Client_UpdateHungerUI(pawn["Hunger&ThirstComponent"].CurrentHunger)
    pawn:Client_UpdateThirstUI(pawn["Hunger&ThirstComponent"].CurrentThirst)
    pawn:Client_UpdateRadiationUI(pawn.RadiationComponent.CurrentRadiation)
end

-- Der Gast sieht sein Inventar. Vorher zu laden wäre umsonst: Seine erste Anfrage setzt es zurück.
net.on("Ready", function(controller)
    local id = session.ids[controller:GetFullName()]
    if not id or not isPlayer(controller.Pawn) then return end
    local r = records[id]
    if not r or r.controller ~= controller:GetFullName() then
        local save = read(id) or game():CreateSaveGameObject(StaticFindObject(SAVE))
        game():SaveGameToSlot(save, current(id), 0) -- ab jetzt gilt der Stand dieser Sitzung
        r = {controller = controller:GetFullName(), text = save.Surname:ToString()}
        records[id] = r
        net.toGuest(controller, "Earlier", r.text)
    end
    -- Liegt beim Gast noch etwas in den Fächern, verdrängt es das Geladene: erst ausräumen lassen.
    if not r.loaded and session.known(id) then net.toGuest(controller, "Empty") else r.ready, r.loaded = controller.Pawn:GetFullName(), true end
end)
net.on("Emptied", function(controller)
    local id = session.ids[controller:GetFullName()]
    local r = id and records[id]
    if not r or r.controller ~= controller:GetFullName() or r.loaded or not isPlayer(controller.Pawn) then return end
    restore(controller.Pawn, read(id))
    r.ready, r.loaded = controller.Pawn:GetFullName(), true
end)
net.on("Progress", function(controller, text)
    local r = records[session.ids[controller:GetFullName()] or ""]
    if r and r.controller == controller:GetFullName() and #text < 20000 then r.text = text end
end)

function session.remember(controller)
    local id = session.ids[controller:GetFullName()]
    local r = id and records[id]
    if r and isPlayer(controller.Pawn) and controller.Pawn:GetFullName() == r.ready then keep(id, r, controller.Pawn) end
end

local function hook(path, fn)
    if hooked[path] or not valid(StaticFindObject(path)) then return end
    hooked[path] = true
    RegisterHook(path, fn)
end

local function hostTick(pc)
    hook(CONTROLLER .. ":ActorSaved", function() worldSaved = session.role == "host" end)
    -- Lädt der Host einen Spielstand, gilt auch für die Gäste wieder der Stand dieser Welt.
    hook(GAME .. ":Event_LoadLevel", function() if session.role == "host" then records = {} end end)
    -- Erfahrung schreibt das Spiel immer dem Host gut. In der gemeinsamen Welt zählt sie für alle.
    hook(LEVEL .. ":AddXP", function(self, xp, levelUp)
        if session.role ~= "host" or levelUp:get() then return end
        -- Ohne Figur hält das Spiel jedes Lager für eben entdeckt und verschenkt dafür Punkte.
        if not isPlayer(session.localController().Pawn) then return end
        for _, controller in ipairs(net.guests()) do net.toGuest(controller, "Experience", tostring(xp:get())) end
    end)
    if isPlayer(pc.Pawn) then
        -- Stirbt ein Gast, setzt das Spiel die Fähigkeiten des Hosts zurück.
        hook(pc.Pawn:GetClass():GetFullName():match("^%S+ (.+)$") .. ":AfterDeath", function(self)
            local host = session.localController()
            if session.role == "host" and own and host and self:get():GetAddress() ~= hostPawn then apply(host.PassiveSkillsComponent, own) end
        end)
        hostPawn = pc.Pawn:GetAddress()
        if not pc.Pawn["PlayerDead?"] then own = describe(pc.PassiveSkillsComponent) end
    end
    if seconds % 5 == 0 or worldSaved then
        for _, controller in ipairs(net.guests()) do session.remember(controller) end
    end
    if worldSaved then
        worldSaved = false
        for id in pairs(records) do
            local save, name = read(id), inWorld(pc, id)
            if save and name then game():SaveGameToSlot(save, name, 0) end
        end
    end
end

-- Gast ------------------------------------------------------------------------------------------------------------------

net.on("Experience", function(_, xp)
    local pc = session.localController()
    if tonumber(xp) and received then pc.LevellingComponent:AddXP(tonumber(xp), false, {}) end
end)
net.on("Earlier", function(_, text)
    received, sent, treeFor = text, nil, nil -- auch mitten im Spiel, wenn der Host einen Spielstand lädt
    local x, y, z = text:match("|(%-?%d+);(%-?%d+);(%-?%d+)$")
    if not x then return end
    local pc = session.localController()
    pc.RespawnPointEnabled = true
    pc.RespawnLoc = {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = {X = tonumber(x), Y = tonumber(y), Z = tonumber(z)}, Scale3D = {X = 1, Y = 1, Z = 1}}
end)
net.on("Empty", function()
    local pawn = session.localController().Pawn
    pawn.BP_JigMultiplayer:ClearJSIItems()
    pawn.InGameUI:ClearContainers()
    net.toHost("Emptied")
end)

local function guestTick(pc)
    if not isPlayer(pc.Pawn) or not valid(pc.Pawn.BP_JigMultiplayer) then return end
    if asked ~= pc.Pawn:GetFullName() and #pc.Pawn.BP_JigMultiplayer.LocalJSIContainers >= SLOTS and valid(pc.Pawn.InGameUI) then
        asked = pc.Pawn:GetFullName()
        net.toHost("Ready")
    end
    local ui = pc.Pawn.InGameUI
    if not received or not valid(ui) or not valid(ui.JournalUI) then return end
    if treeFor ~= ui:GetFullName() then
        -- Den Fähigkeitenbaum weist das Spiel nur beim Host zu.
        pc.TechTreeComponent:AssignTechTree(StaticFindObject(TREE), ui.JournalUI.Journal_SkillsUI.SkillTreeUI)
        -- Das Zuweisen leert den Baum, auch nach einem Tod: Gelerntes jedes Mal neu freischalten.
        local level, passive, tree, learned = (sent or received):match("^(.-)|(.-)|(.-)|([^|]*)")
        if level then
            local points = describe(pc.TechTreeComponent)
            learned = ";" .. learned .. ";"
            skills(function(a, name) if learned:find(";" .. name .. ";", 1, true) then pc.TechTreeComponent:UnlockTechnology(a) end end)
            apply(pc.TechTreeComponent, treeFor and points or tree)
        end
        if not treeFor then
            if level then
                apply(pc.LevellingComponent, level)
                apply(pc.PassiveSkillsComponent, passive)
            else
                pc.LevellingComponent:Reset() -- beim Beitritt hatte er noch keine Figur, siehe hostTick
            end
            -- Startet Balken und Aufstieg, auch das tut das Spiel nur beim Host.
            pc.LevellingComponent:LoadComponent()
            pc.PassiveSkillsComponent:LoadComponent()
        end
        treeFor = ui:GetFullName()
    end
    if seconds % 10 == 0 then
        local learned = {}
        skills(function(a, name) if pc.TechTreeComponent:IsTechnologyUnlocked(a) then learned[#learned + 1] = name end end)
        local bed = pc.RespawnPointEnabled and pc.RespawnLoc.Translation
        local text = table.concat({describe(pc.LevellingComponent), describe(pc.PassiveSkillsComponent), describe(pc.TechTreeComponent), table.concat(learned, ";"),
            bed and string.format("%.0f;%.0f;%.0f", bed.X, bed.Y, bed.Z) or ""}, "|")
        if text ~= sent then sent = text net.toHost("Progress", text) end
    end
end

function progress.tick()
    if not session.role then
        records, worldSaved, own, asked, received, sent, treeFor = {}, false, nil, nil, nil, nil, nil
        return
    end
    local pc = session.localController()
    if not pc or not valid(pc:GetWorld().NetDriver) then return end
    seconds = seconds + 1
    if session.role == "host" then hostTick(pc) else guestTick(pc) end
end

return progress
