-- Hosten, Beitreten, Figuren der Gäste. session.role ist nil, solange normal allein gespielt wird.
local link = require("link")
local session = {role = nil, message = nil, ids = {}} -- ids: Steuerung eines Gasts -> seine Steam-Nummer, nur beim Host

local WORLD = "/Game/Levels/PersistentLevel"
local MAP = "LongdownValley"
local READY = "koop-ready" -- der Gast meldet über seinen Spielernamen, dass seine Karte geladen ist
local ADDRESS = "127.0.0.1:7788"
local GUEST_USER = "KoopGast" -- eigener Speicherbereich: Das Spiel speichert auch in fremden Welten

local engine
local world -- Zustand der laufenden Sitzung
local stopIn -- Ticks, bis der Tunnel schließt
local guests = {} -- Figuren, die der Host für Gäste erzeugt hat
local beds = {} -- Steuerung eines Gasts -> Aufwachort für die nächste Figur

local function valid(o) return o ~= nil and o:IsValid() end
local function statics() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end
session.valid = valid

function session.localController()
    if not valid(engine) then engine = FindFirstOf("GameEngine") end
    if not valid(engine) or not valid(engine.GameInstance) then return end
    local player = engine.GameInstance.LocalPlayers[1]
    if valid(player) and valid(player.PlayerController) then return player.PlayerController end
end

function session.characters(w)
    local list = {}
    for _, p in ipairs(FindAllOf("BP_PlayerCharacter_C") or {}) do
        if valid(p) and not p.bActorIsBeingDestroyed and valid(p:GetWorld()) and p:GetWorld():GetAddress() == w:GetAddress() then list[#list + 1] = p end
    end
    return list
end

function session.saves() return StaticFindObject("/Script/EasyMultiSave.Default__EMSFunctionLibrary") end

function session.shown(class)
    for _, w in ipairs(FindAllOf(class) or {}) do
        if valid(w) and w:IsInViewport() then return w end
    end
end

-- Schließt das Spiel ein Fenster, nimmt es die Maus weg, auch wenn noch das Inventar offen ist.
function session.mouse()
    local pc, inventory = session.localController(), session.shown("BP_Inventory_C")
    if not pc or not inventory then return end
    StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary"):SetInputMode_GameAndUIEx(pc, inventory, 2, false, false)
    pc.bShowMouseCursor = true
end

-- Kurzer Hinweis im Stil des Spiels.
function session.notify(text)
    StaticFindObject("/Game/Blueprints/GameFunctionLibrary.Default__GameFunctionLibrary_C"):CreateNotificationUI(
        FText(text), nil, {R = 1, G = 1, B = 1, A = 1}, 4, false, session.localController())
end

-- Steams Netzwerktreiber startet hier nicht, siehe docs/ergebnis-weg-a.md
local function useIpDriver()
    engine.NetDriverDefinitions:ForEach(function(_, d)
        d:get().DriverClassName = FName("/Script/OnlineSubsystemUtils.IpNetDriver")
    end)
end

local function open(where, options)
    useIpDriver()
    statics():OpenLevel(session.localController(), FName(where), true, options)
end

-- slot: Name eines Spielstands oder nil für eine neue Welt
function session.host(slot)
    stopIn = nil
    link.send("host")
    session.role, session.message = "host", nil
    world = {slot = slot, load = true, age = 0, lost = 0}
    open(WORLD, "listen")
end

function session.join(id)
    stopIn = nil
    link.send("join " .. id)
    session.role, session.message = "guest", nil
    world = {age = 0, lost = 0}
end

local function freshMenu(pc)
    local menu = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary"):Create(pc, StaticFindObject("/Game/UI/Menus/Menu/MenuWidget.MenuWidget_C"), pc)
    menu:AddToViewport(0)
    return menu
end

local function finish(message)
    stopIn = 3 -- das Spiel meldet sich erst noch beim anderen ab
    local pc = session.localController()
    if session.role == "guest" and pc then
        session.saves():SetCurrentSaveUserName(pc, "")
        -- Ein schon offenes Hauptmenü kennt noch die Spielstände des Gast-Bereichs.
        local old = session.shown("MenuWidget_C")
        if old then old:RemoveFromParent() freshMenu(pc) end
    end
    session.page = session.role == "host" and "host" or "join"
    session.role, session.message, world, guests, beds, session.ids = nil, message, nil, {}, {}, {}
end

function session.leave(message)
    local online = world and (world.online or world.joining)
    finish(message)
    if online then open(WORLD, "") end
end

local function spawnFor(controller, host, name)
    local key = controller:GetFullName()
    session.ids[key] = session.ids[key] or name:match(";Id=(%d+)$")
    local at, side = host:K2_GetActorLocation(), host:GetActorRightVector()
    if beds[key] then at, side, beds[key] = beds[key], {X = 0, Y = 0}, nil end
    local where = StaticFindObject("/Script/Engine.Default__KismetMathLibrary"):MakeTransform(
        {X = at.X + side.X * 150, Y = at.Y + side.Y * 150, Z = at.Z + 60}, {Pitch = 0, Yaw = host:K2_GetActorRotation().Yaw, Roll = 0}, {X = 1, Y = 1, Z = 1})
    local pawn = statics():BeginDeferredActorSpawnFromClass(host:GetWorld(), host:GetClass(), where, 1, nil, 1)
    if not valid(pawn) then return end
    pawn["SpawnStartingItems?"] = not (session.ids[key] and session.known(session.ids[key])) -- wirkt nur vor FinishSpawningActor
    statics():FinishSpawningActor(pawn, where, 1)
    controller:Possess(pawn)
    guests[#guests + 1] = pawn
end

-- „Quit To Main Menu“ und „Back“ tauschen im Spiel nur die Karte aus, die Verbindung bliebe offen
-- und der andere stünde im Nichts. Steht das Hauptmenü mehrere Sekunden, ist die Runde vorbei.
local function quitToMenu()
    local menu = session.shown("MenuWidget_C") and not session.shown("LoadingScreenWidget_C")
    world.menu = menu and (world.menu or 0) + 1 or 0
    if world.menu < 3 then return false end
    session.leave()
    return true
end

-- Neue Welten nie in einen vorhandenen Spielstand speichern.
local function freeSlot(pc)
    local n = 1
    while session.saves():DoesSaveSlotExist(pc, "Coop_" .. n, false) do n = n + 1 end
    return "Coop_" .. n
end

-- Der Gast ist tot und will weiterspielen: hostTick erzeugt ihm danach eine neue Figur.
function session.respawn(controller, bed)
    local pawn = controller.Pawn
    if valid(pawn) and pawn["PlayerDead?"] then
        beds[controller:GetFullName()] = bed
        session.remember(controller)
        pawn:K2_DestroyActor()
    end
end

local function slotWidget(list, name)
    local path = list:GetFullName():match(" (.*)$")
    for _, w in ipairs(FindAllOf("SaveGameSlot_C") or {}) do
        if valid(w) and w:GetFullName():find(path, 1, true) and w.SaveName:ToString() == name then
            return w
        end
    end
end

local function selectSlot(list, name)
    local w = slotWidget(list, name)
    if not w then return false end
    list:SelectSaveSlot(w)
    return valid(list.CurrentSelectedSlot) and list.CurrentSelectedSlot.SaveName:ToString() == name
end

-- Löscht über das Spielmenü. Die Aufgaben vergisst es dabei: Es sucht sie unter einem falschen Namen.
function session.delete(list, name)
    local w = slotWidget(list, name)
    if not w then return end
    list.SlotToDelete = w
    list:DeleteSlot()
    statics():DeleteGameInSlot(name .. "_SDQuests", 0)
end

-- Nach dem Neuladen als Host: Startbildschirm überspringen, dann die gewählte Welt über das Spielmenü laden.
local function loadChosen(pc)
    if session.shown("LoadingScreenWidget_C") then return end
    local start, menu = session.shown("PressAnyKeyWidget_C"), session.shown("MenuWidget_C")
    if not start and not menu then return end
    world.load = false
    if start then start:RemoveFromParent() end
    menu = menu or freshMenu(pc)
    if world.slot then
        -- Lieber abbrechen als die falsche Welt laden und später überschreiben.
        if not selectSlot(menu.SaveMenu, world.slot) then session.leave("This world could not be loaded.") return end
        menu.SaveMenu["BndEvt__SaveMenu_Load_YES_K2Node_ComponentBoundEvent_7_OnButtonClickedEvent__DelegateSignature"](menu.SaveMenu)
    else
        world.newSlot = freeSlot(pc)
        menu["BndEvt__Play_K2Node_ComponentBoundEvent_11_OnButtonClickedEvent__DelegateSignature"](menu)
    end
end

-- Die Figur des Hosts, auch wenn sie tot ist: Das Spiel trennt sie dann von ihm.
function session.body()
    local own = world and world.own
    if valid(own) and not own.bActorIsBeingDestroyed then return own end
end

local function hostTick(pc, w)
    if world.load then loadChosen(pc) elseif quitToMenu() then return end
    if not world then return end -- die gewählte Welt ließ sich nicht laden
    if not valid(w.GameState) then return end
    -- Das Spiel überträgt auch die Hülle der Figur, zusätzlich zur eigentlichen Bewegung. Diese verspätete
    -- zweite Position setzt den Gast bei sich selbst ständig zurück: Er zittert.
    for _, p in ipairs(session.characters(w)) do
        if p.CapsuleComponent.bReplicates then p.CapsuleComponent:SetIsReplicated(false) end
    end
    for i = #guests, 1, -1 do
        local p = guests[i]
        if not valid(p) then
            table.remove(guests, i)
        elseif not valid(p.Controller) then
            p:K2_DestroyActor()
            table.remove(guests, i)
        end
    end
    -- Stirbt ein Gast, nimmt das Spiel dem Host die Figur weg (es kennt nur „den Spieler“).
    if valid(pc.Pawn) then
        world.own = pc.Pawn
    elseif valid(world.own) and not world.own.bActorIsBeingDestroyed and world.own["PlayerDead?"] == false then
        pc:Possess(world.own)
    end
    local body = valid(pc.Pawn) and pc.Pawn or session.body() -- auch neben einem toten Host geht es für den Gast weiter
    if not body then return end
    if world.newSlot and valid(pc.Pawn) and pc.Pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then
        session.saves():SetCurrentSaveGameName(pc, world.newSlot) -- erst jetzt, der Weltstart setzt den Namen zurück
        world.newSlot = nil
    end
    w.GameState.PlayerArray:ForEach(function(_, e)
        local state = e:get()
        local controller = state.Owner
        if valid(controller) and controller:GetAddress() ~= pc:GetAddress() and not valid(controller.Pawn)
            and state:GetPlayerName():ToString():sub(1, 4) == "koop" then
            spawnFor(controller, body, state:GetPlayerName():ToString())
        end
    end)
end

local function guestTick(pc, w)
    if not world.map then
        world.map = true
        -- Jeden Schritt einzeln senden, damit der Host den Gast gleichmäßiger laufen sieht.
        StaticFindObject("/Script/Engine.Default__KismetSystemLibrary"):ExecuteConsoleCommand(pc, "p.NetEnableMoveCombining 0", pc)
        w.OwningGameInstance["NewGame?"] = true
        w.OwningGameInstance:Event_LoadLevel(FName(MAP))
        return
    end
    -- Das Spiel erzeugt beim Laden eine rein lokale Figur (Role 3 = Authority).
    for _, p in ipairs(session.characters(w)) do
        if p.Role == 3 then p:K2_DestroyActor() end
    end
    -- Beim Betreten erscheint noch das Startmenü des Spiels, erst danach bedeutet es „Verlassen“.
    if valid(pc.Pawn) and pc.Pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then
        world.played = (world.played or 0) + 1
        if world.pawn ~= pc.Pawn:GetAddress() then
            world.pawn = pc.Pawn:GetAddress()
            -- Vom Hauptmenü oder Todesbildschirm ist noch Menüsteuerung aktiv, Tasten kämen nicht an.
            StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary"):SetInputMode_GameOnly(pc, true)
            pc.bShowMouseCursor = false
        elseif pc.Pawn["PlayerDead?"] == false and not valid(pc.Pawn.InGameUI) then
            pc.Pawn:Client_AddUI() -- nach einem Wiedereinstieg fehlt sonst die Lebens- und Waffenanzeige
        end
    end
    if (world.played or 0) >= 5 then
        if quitToMenu() then return end
    else
        for _, class in ipairs({"PressAnyKeyWidget_C", "MenuWidget_C"}) do
            local w = session.shown(class)
            if w then w:RemoveFromParent() end
        end
    end
    if not world.ready then
        w.StreamingLevels:ForEach(function(_, e)
            local level = e:get().LoadedLevel
            if valid(level) and level:GetFullName():find(MAP, 1, true) then
                world.ready = true
                local own = link.read()
                pc:ServerChangeName(READY .. ";Name=" .. session.clean(own.me) .. ";Id=" .. own.id)
            end
        end)
    end
end

-- Namen kommen von anderen Rechnern: Trennzeichen entfernen, Länge begrenzen.
function session.clean(name)
    name = name:gsub("[%c;=|>@]", " "):sub(1, 96)
    while #name > 0 and not utf8.len(name) do name = name:sub(1, -2) end
    if utf8.len(name) > 24 then name = name:sub(1, utf8.offset(name, 25) - 1) end
    return name
end

function session.tick()
    if stopIn then
        stopIn = stopIn - 1
        if stopIn <= 0 then stopIn = nil link.send("stop") end
    end
    local pc = session.localController()
    if not pc or not world then return end
    local w = pc:GetWorld()
    world.age = world.age + 1
    if valid(w.NetDriver) then
        world.online, world.lost = true, 0
        if session.role == "host" then hostTick(pc, w) else guestTick(pc, w) end
    elseif world.online then
        -- Beim Kartenwechsel fehlt der Treiber kurz.
        world.lost = world.lost + 1
        if world.lost >= 3 then finish(session.role == "guest" and "The connection to your friend was lost." or nil) end
    elseif session.role == "guest" and not world.joining then
        local status = link.read().status
        if status:match("^waiting") or status:match("^connected") then
            world.joining = true
            session.saves():SetCurrentSaveUserName(pc, GUEST_USER)
            open(ADDRESS, "")
        elseif status:match("^error") or world.age > 10 then
            finish(status:match("^error (.*)") or "The co-op connection is not running. Please restart the game and try again.")
        end
    elseif world.age > 60 then
        finish("Your friend's world did not answer. Please try again.")
    end
end

return session
