-- Bauen und Schlafen. Das Spiel kennt dabei nur „den Spieler“: Beim Gast erschiene nichts Gebautes, Abgebautes landete beim
-- Host, und dessen Schlafmenü ginge auf. Hier gibt der Host weiter, was dem Gast gehört.
local session = require("session")
local net = require("net")
local valid = session.valid
local build = {}

local MASTER = "/Game/Blueprints/BuildingSystem/Actors/Buildable_MASTER.Buildable_MASTER_C"
local COMPONENT = "/Game/Blueprints/Components/BuildingComponent.BuildingComponent_C"
local CONTAINER = "/Game/Blueprints/BuildingSystem/Actors/Containers/BuildableMaster_Container.BuildableMaster_Container_C"
local BED = "/Game/Blueprints/Components/BedComponent.BedComponent_C"
local SLEEP = "/Game/UI/Widgets/Buildable/SleepingUI.SleepingUI_C"
local ITEM = "/Game/JigSInventory/Jigsaw/Data/DataAsset/JigsawItem_DataAsset.JigsawItem_DataAsset_C"
local BEDTIME, WAKEUP = 1930, 630 -- wie im Spiel

local hooked = {}
local home -- beim Host: sein eigener Aufwachort
local take, tries -- beim Gast: Klasse des Abgebauten, das noch vor ihm liegt

local function game() return StaticFindObject("/Script/Engine.Default__GameplayStatics") end

local function hook(path, fn)
    if hooked[path] or not valid(StaticFindObject(path)) then return end
    hooked[path] = true
    RegisterHook(path, fn)
end

local function guestOf(pawn)
    if session.role ~= "host" or not valid(pawn) then return end
    for _, controller in ipairs(net.guests()) do
        if valid(controller.Pawn) and controller.Pawn:GetAddress() == pawn:GetAddress() then return controller end
    end
end

-- Wer ein Bauwerk gerade benutzt, steht in CurrentActor. Schlafsäcke der Welt haben das nicht, sie laufen nur bei einem selbst.
local function userOf(actor)
    if valid(actor) and actor:IsA(MASTER) then return guestOf(actor.CurrentActor) end
end

local function place(t) return {Rotation = {X = 0, Y = 0, Z = 0, W = 1}, Translation = t, Scale3D = {X = 1, Y = 1, Z = 1}} end

-- Host ------------------------------------------------------------------------------------------------------------------

-- Der Gast baut: Ohne diese Angabe weiß der Host nicht, was erscheinen soll.
net.on("Build", function(controller, path)
    if not path:match("^/Game/") then return end
    LoadAsset(path)
    local item = StaticFindObject(path)
    if not valid(item) or not item:IsA(ITEM) or not valid(controller.Pawn) then return end
    local component = controller.Pawn.BuildingComponent
    component.DARef = item
    component["ReplacingObject?"] = false
end)

local function sunrise()
    local sky = FindFirstOf("Ultra_Dynamic_Sky_C")
    local time = valid(sky) and sky["Time of Day"]
    if time and (time >= BEDTIME or time <= WAKEUP) then sky["Transition Time of Day"](sky, 650, 2, 7, 2, false) return true end
end
net.on("Sleep", function() if sunrise() then session.notify("Your friend went to sleep. Good morning!") end end)

local function hostTick(pc)
    home = {on = pc.RespawnPointEnabled, at = {X = pc.RespawnLoc.Translation.X, Y = pc.RespawnLoc.Translation.Y, Z = pc.RespawnLoc.Translation.Z}}
    hook(COMPONENT .. ":SpawnBuild", function(self)
        local controller = guestOf(self:get():GetOwner())
        if not controller then return end
        self:get().DARef = nil -- ein Bauplan gilt einmal, sonst ergäbe ein schneller Doppelklick zwei zum Preis von einem
        net.toGuest(controller, "Built")
    end)
    hook(MASTER .. ":ReplacingObject", function(self)
        local controller = userOf(self:get())
        if not controller then return end
        session.localController().Pawn.BuildingComponent:Event_StopBuildMode() -- hat das Spiel eben beim Host begonnen
        net.toGuest(controller, "Replace")
        local component = controller.Pawn.BuildingComponent
        component.DARef = self:get().PickupDataAsset
        component["ReplacingObject?"], component.ReplacingActor = true, self:get()
    end)
    hook(MASTER .. ":Svr_Spawn", function(self)
        local built = self:get()
        local controller = userOf(built)
        if not controller then return end
        local item = built.PickupDataAsset
        local class = item.PickupClass:GetFName():ToString()
        -- Das Bauwerk selbst ist hier schon entfernt und kennt seinen Ort nicht mehr.
        local at, front = controller.Pawn:K2_GetActorLocation(), controller.Pawn:GetActorForwardVector()
        local where = place({X = at.X + front.X * 60, Y = at.Y + front.Y * 60, Z = at.Z})
        -- Das Spiel hat es eben dem Host gegeben oder, ohne Platz, vor ihn gelegt. Beides zurück und vor den Gast legen,
        -- der hebt es selbst auf.
        local dropped
        for _, a in ipairs(FindAllOf(class) or {}) do
            if valid(a) and not a.bActorIsBeingDestroyed and a:GetGameTimeSinceCreation() < 0.01 then dropped = a end
        end
        if dropped then
            dropped:K2_DestroyActor()
        else
            local jig, result, found = session.localController().Pawn.BP_JigMultiplayer, {}, {}
            jig:FindJigItemByDA(item, {}, true, false, 1, result, found)
            if not result.Result or not valid(found.Found) then return end
            local u = found.Found.ItemUniqueID
            jig:SERVER_RequestRemoveItem(jig, {A = u.A, B = u.B, C = u.C, D = u.D}, 1, true)
        end
        local pickup = game():BeginDeferredActorSpawnFromClass(controller.Pawn:GetWorld(), item.PickupClass, where, 1, nil, 1)
        game():FinishSpawningActor(pickup, where, 1)
        net.toGuest(controller, "Take", class)
    end)
    -- Umbenennen und die Rückfrage beim Abbauen voller Kisten gehen immer beim Host auf.
    hook(CONTAINER .. ":OnServerExecuteInteract", function(self, option)
        local controller = userOf(self:get())
        if not controller then return end
        local choice, hud = option:get().TagName:ToString(), session.localController():GetHUD()
        if choice == "Jig.InteractOptions.Option2" then
            hud:ShowChangeObjectNameWidget(false, nil)
            net.toGuest(controller, "Hint", "Only the host can rename this")
        elseif choice == "Jig.InteractOptions.Option4" and session.shown("ModularYesNoUI_C") then
            hud:YesAndNoUI(false, FText(""), {})
            net.toGuest(controller, "Hint", "Empty it before picking it up")
        end
        session.mouse()
    end)
    hook(BED .. ":GoToBed", function(self)
        local controller = userOf(self:get():GetOwner())
        if not controller then return end
        local window = session.shown("SleepingUI_C")
        if window then window:Exit() end
        session.mouse()
        net.toGuest(controller, "Bed", "sleep")
    end)
    hook(BED .. ":SetSpawnPoint", function(self)
        local controller = userOf(self:get():GetOwner())
        if not controller then return end
        local own = session.localController()
        own.RespawnPointEnabled, own.RespawnLoc = home.on, place(home.at)
        net.toGuest(controller, "Bed", "home")
    end)
end

-- Gast ------------------------------------------------------------------------------------------------------------------

local function plan(item) net.toHost("Build", item:GetFullName():match("^%S+ (.+)$")) end
local function used() return session.localController().Pawn.BP_JigHelperComp.InteractExecutedActor end

net.on("Built", function()
    local pawn = session.localController().Pawn
    local component, jig = pawn.BuildingComponent, pawn.BP_JigMultiplayer
    if not component["BuildModeOn?"] then return end
    local item, u = component.DARef, component.BuildUID
    if component["ReplacingObject?"] then component:Event_StopBuildMode() return end
    -- Wie im Spiel: eins verbrauchen und weiterbauen, solange noch eins da ist.
    local id = {A = u.A, B = u.B, C = u.C, D = u.D}
    jig:SERVER_RequestConsumeItem(jig, id, 1, "")
    -- Das Inventar beim Gast hinkt der Leitung hinterher, erst danach zählt, was noch da ist.
    ExecuteInGameThreadWithDelay(500, function()
        if not valid(component) or not component["BuildModeOn?"] then return end
        local result, found = {}, {}
        jig:FindJigItemByDA(item, {}, true, false, 1, result, found)
        if not result.Result or not valid(found.Found) then component:Event_StopBuildMode() return end
        local n = found.Found.ItemUniqueID
        component.BuildUID = {A = n.A, B = n.B, C = n.C, D = n.D}
        plan(item)
    end)
end)
net.on("Replace", function() if valid(used()) and used():IsA(MASTER) then used():ReplacingObject() end end)
net.on("Hint", function(_, text) session.notify(text) end)
net.on("Take", function(_, class) take, tries = class, 5 end)
net.on("Bed", function(_, what)
    local bed = valid(used()) and used().BedComponent
    if not bed or not valid(bed) then return end
    if what == "sleep" then
        bed:GoToBed(BEDTIME, WAKEUP)
    else
        local at = used().RespawnLocation:K2_GetComponentLocation()
        bed:SetSpawnPoint(place({X = at.X, Y = at.Y, Z = at.Z}))
    end
end)

local function pickUp(pawn)
    tries = tries - 1
    for _, a in ipairs(FindAllOf(take) or {}) do
        if valid(a) and not a.bActorIsBeingDestroyed and not valid(a:GetAttachParentActor()) and a:GetDistanceTo(pawn) < 600 then
            take = nil
            pawn.BP_JigHelperComp:TryPickup(a, nil, {})
            return
        end
    end
    if tries <= 0 then take = nil end
end

local function guestTick(pc)
    hook(COMPONENT .. ":Event_LaunchBuildMode", function(self, item, replacing)
        if session.role ~= "guest" or replacing:get() then return end
        if valid(item:get()) then plan(item:get()) end
    end)
    hook(SLEEP .. ":BndEvt__Button_60_K2Node_ComponentBoundEvent_0_OnButtonClickedEvent__DelegateSignature", function()
        if session.role == "guest" then net.toHost("Sleep") end
    end)
    if take then pickUp(pc.Pawn) end
end

function build.tick()
    if not session.role then take = nil return end
    local pc = session.localController()
    if not pc or not valid(pc:GetWorld().NetDriver) or not valid(pc.Pawn) or pc.Pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
    if session.role == "host" then hostTick(pc) else guestTick(pc) end
end

return build
