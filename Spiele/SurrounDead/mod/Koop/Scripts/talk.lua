-- Händler und Aufträge. Gespräche darf nur der Host-Rechner beginnen, und das Spiel meint dabei immer den Host.
-- Aufträge gehören der gemeinsamen Welt: Sie laufen beim Host, der Gast sieht Marken und Meldungen.
local session = require("session")
local net = require("net")
local valid = session.valid
local talk = {}

local FORWARD = "/Game/JigSInventory/Jigsaw/Components/BP_JigComponent.BP_JigComponent_C:SERVER_ForwardInteract"
local TRADER = "/Game/Inventory/Traders/BP_TraderMaster.BP_TraderMaster_C"
local GIVER = "/Game/Quests/Blueprints/NPCs/BP_QuestGiver.BP_QuestGiver_C"
local WINDOW = "/Game/Quests/UI/BP_CustomNarrativeDefaultUI.BP_CustomNarrativeDefaultUI"
local REACH = 500 -- wie im Spiel

local hooked = {}
local trades = {} -- beim Host: Gast -> {trader, money}
local quests -- beim Host: Name -> Stand

local function is(o, class) return valid(o) and valid(StaticFindObject(class)) and o:IsA(class) end

local function hook(path, fn)
    if hooked[path] or not valid(StaticFindObject(path)) then return end
    hooked[path] = true
    RegisterHook(path, fn)
end

local function begin(controller, npc)
    local pc = session.localController()
    if is(npc, GIVER) then pc.NarrativeComponent:TryExitDialogue(0) end -- das Spiel hat es eben beim Host begonnen
    if npc:GetDistanceTo(controller.Pawn) > REACH then return end
    controller.NarrativeComponent:BeginDialogue(npc.Dialogue, {StartFromID = FName("None"), Priority = -1, bFreeMovement = true})
    if is(npc, TRADER) then trades[controller:GetFullName()] = {trader = npc} end
end

local function hostTick(pc)
    hook(FORWARD, function(self, actor)
        if session.role ~= "host" or not (is(actor:get(), TRADER) or is(actor:get(), GIVER)) then return end
        local pawn = self:get():GetOwner()
        for _, controller in ipairs(net.guests()) do
            if valid(controller.Pawn) and controller.Pawn:GetAddress() == pawn:GetAddress() then begin(controller, actor:get()) end
        end
    end)
    for _, controller in ipairs(net.guests()) do
        local t = trades[controller:GetFullName()]
        if t and (not valid(t.trader) or not valid(controller.Pawn) or t.trader:GetDistanceTo(controller.Pawn) > REACH) then
            trades[controller:GetFullName()] = nil
        elseif t and t.trader.BP_JigMultiplayer.VendorCurrentCurrencyAmount ~= t.money then
            t.money = t.trader.BP_JigMultiplayer.VendorCurrentCurrencyAmount
            net.toGuest(controller, "Money", tostring(t.money))
        end
    end
    -- Neues zu den Aufträgen melden. Was schon beim Beitritt lief, wird nicht noch einmal gemeldet.
    local now, narrative = {}, pc.NarrativeComponent
    for state, list in pairs({started = narrative:GetInProgressQuests(), completed = narrative:GetSucceededQuests(), failed = narrative:GetFailedQuests()}) do
        for i = 1, #list do
            local q = list[i]
            q = q.get and q:get() or q
            if valid(q) then now[q.QuestName:ToString()] = state end
        end
    end
    for name, state in pairs(now) do
        if quests and quests[name] ~= state then
            for _, controller in ipairs(net.guests()) do net.toGuest(controller, "Quest", state .. "|" .. name) end
        end
    end
    quests = now
end

-- Gast ------------------------------------------------------------------------------------------------------------------

local function npcOf(pawn)
    local npc = pawn.BP_JigHelperComp.InteractExecutedActor
    if is(npc, TRADER) then return npc end
end

net.on("Money", function(_, money)
    local npc = npcOf(session.localController().Pawn)
    if npc and tonumber(money) then npc.BP_JigMultiplayer.VendorCurrentCurrencyAmount = tonumber(money) end
end)
local NEWS = {started = "New quest: ", completed = "Quest completed: ", failed = "Quest failed: "}
net.on("Quest", function(_, text)
    local state, name = text:match("^(%a+)|(.+)$")
    if NEWS[state] then session.notify(NEWS[state] .. name) end
end)

local function guestTick(pc)
    -- Aufträge gibt das Spiel von selbst an den Host weiter, Händler nicht.
    hook(TRADER .. ":OnExecuteInteract", function(self)
        local own = session.role == "guest" and session.localController()
        if own and valid(own.Pawn) then own.Pawn.BP_JigMultiplayer:SERVER_ForwardInteract(self:get(), {TagName = FName("Jig.InteractOptions.Option1")}, {}) end
    end)
    -- Beim Gast endet das Gespräch erst nach dem Öffnen des Ladens und nähme ihm dort die Maus weg.
    hook(WINDOW .. "_C:On Dialogue Finished", function()
        if session.role == "guest" then session.mouse() end
    end)
    -- Das Gesprächsfenster legt das Spiel nur beim Host an, und jeder Tod entfernt es.
    if not pc.Pawn["PlayerDead?"] and valid(pc.Pawn.InGameUI) and not session.shown("BP_CustomNarrativeDefaultUI_C") then
        LoadAsset(WINDOW)
        local window = StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary"):Create(pc, StaticFindObject(WINDOW .. "_C"), pc)
        window.NarrativeComponent = pc.NarrativeComponent
        window:AddToViewport(0)
    end
end

function talk.tick()
    if not session.role then trades, quests = {}, nil return end
    local pc = session.localController()
    if not pc or not valid(pc:GetWorld().NetDriver) or not valid(pc.Pawn) or pc.Pawn:GetClass():GetFName():ToString() ~= "BP_PlayerCharacter_C" then return end
    if session.role == "host" then hostTick(pc) else guestTick(pc) end
end

return talk
