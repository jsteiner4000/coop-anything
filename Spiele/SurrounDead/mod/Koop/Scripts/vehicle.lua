-- Autos: Das Spiel kennt nur einen Insassen und meint damit immer den eigenen Spieler. Beim Gast läuft das Einsteigen deshalb
-- nur auf seinem Rechner. Der Host setzt ihn hier wirklich ins Auto und gibt dessen Lenkung weiter.
-- Der erste im Auto fährt, die anderen fahren mit. Steigt der Fahrer aus, rutscht der Nächste nach.
local session = require("session")
local net = require("net")
local valid = session.valid
local vehicle = {}

local SIT = "/Game/Character/Anims/Interaction/Chr_SitInCar_Montage.Chr_SitInCar_Montage"
local MOVEMENT = "/Script/ChaosVehicles.ChaosVehicleMovementComponent:"
local TAGS = {"Player", "ScaresAnimals", "AI", "BanditCanAttack", "MilitaryCanAttack"} -- wie beim Einsteigen im Spiel
local SEATS = 4
local REACH = 1200 -- cm, so weit weg darf das Auto beim Einsteigen sein

local cars = {}     -- Host: Name des Autos -> {car, people = {{pawn, controller}, ...}, input}
local mine          -- Gast: {car, seat = "wait" | "drive" | "ride", input}
local riders = {}   -- Gast: Nummer eines Mitspielers -> sein Platz im Auto
local running = {}  -- Gast: Autos, in denen andere sitzen
local passing = false
local hooked, ticks = false, 0

local function key(o) return o:GetFullName() end
local function same(a, b) return valid(a) and valid(b) and a:GetAddress() == b:GetAddress() end
local function kismet() return StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end
local function still() return {throttle = 0, steer = 0, brake = 0, hand = false} end

local function vehicles(world, fn)
    for _, car in ipairs(FindAllOf("BP_VehicleMaster_C") or {}) do
        if valid(car) and not car.bActorIsBeingDestroyed and same(car:GetWorld(), world) then fn(car) end
    end
end

local function drive(entry)
    local m, i = entry.car.VehicleMovementComponent, entry.input
    passing = true
    m:SetThrottleInput(i.throttle) m:SetSteeringInput(i.steer) m:SetBrakeInput(i.brake) m:SetHandbrakeInput(i.hand)
    passing = false
end

-- Insassen dürfen nicht mit dem eigenen Auto zusammenstoßen; der Motor läuft hörbar.
local function occupied(car, on)
    car.Mesh:SetCollisionResponseToChannel(4, on and 0 or 2)
    car.Mesh:SetCollisionResponseToChannel(2, on and 0 or 2)
    if on and car.FuelComponent.CurrentFuel > 0 then
        car.EngineSound:Activate(true)
        kismet():K2_SetTimer(car, "VehicleSound", 0.2, true, false, 0, 0)
    elseif not on then
        car.EngineSound:FadeOut(2.5, 0, 0)
        kismet():K2_ClearTimer(car, "VehicleSound")
    end
end

local function setTags(car, on)
    local list, own = {}, {}
    for _, t in ipairs(TAGS) do own[t] = true end
    for i = 1, #car.Tags do
        local name = car.Tags[i]:ToString()
        if not own[name] then list[#list + 1] = FName(name) end
    end
    if on then for _, t in ipairs(TAGS) do list[#list + 1] = FName(t) end end
    car.Tags = list
end

local function seat(pawn, car, i)
    if not same(pawn:GetAttachParentActor(), car) then pawn:K2_AttachToActor(car, FName("None"), 1, 1, 1, true) end
    local base = car.PlayerLocation.RelativeLocation
    pawn:K2_SetActorRelativeLocation({X = base.X - (i > 2 and 90 or 0), Y = i % 2 == 0 and -base.Y or base.Y, Z = base.Z}, false, {}, true)
    pawn:K2_SetActorRelativeRotation({Pitch = 0, Yaw = 0, Roll = 0}, false, {}, true)
end

-- Unreal überträgt für Mitfahrer nur die Mitte des Autos. Wer wo sitzt, sagen wir den Gästen deshalb selbst.
local function tell(pawn, i)
    if not valid(pawn.PlayerState) then return end
    for _, controller in ipairs(net.guests()) do
        if not same(controller, pawn.Controller) then net.toGuest(controller, "Ride", pawn.PlayerState.PlayerId .. "," .. i) end
    end
end

local function arrange(entry)
    local car = entry.car
    for i, p in ipairs(entry.people) do
        seat(p.pawn, car, i)
        tell(p.pawn, i)
        if p.controller then net.toGuest(p.controller, "Seat", tostring(i)) end
    end
    entry.input = still()
    setTags(car, true)
    occupied(car, true)
    car.FuelComponent:StartFuelSpend()
    kismet():K2_SetTimer(car, "CheckWater", 0.5, true, false, 0, 0)
    drive(entry)
end

local function empty(entry)
    entry.input = {throttle = 0, steer = 0, brake = 0, hand = true}
    if not valid(entry.car) then return end
    drive(entry)
    setTags(entry.car, false)
    occupied(entry.car, false)
    entry.car.FuelComponent:StopSpendFuel()
    kismet():K2_ClearTimer(entry.car, "CheckWater")
end

local function seatOf(pawn)
    for name, entry in pairs(cars) do
        for i, p in ipairs(entry.people) do if same(p.pawn, pawn) then return entry, i, name end end
    end
end

local function enter(car, pawn, controller)
    local entry = cars[key(car)] or {car = car, people = {}, input = still()}
    if #entry.people >= SEATS then return false end
    cars[key(car)] = entry
    entry.people[#entry.people + 1] = {pawn = pawn, controller = controller}
    if controller then
        pawn["InVehicle?"] = true
        pawn.CharacterMovement:DisableMovement()
        pawn.CharacterMovement.bIgnoreClientMovementErrorChecksAndCorrection = true -- sein Platz bewegt sich mit dem Auto
    end
    car.bAlwaysRelevant = true -- sonst verschwindet es für weit entfernte Gäste, und mit ihm der Insasse
    pawn:SetReplicateMovement(false)
    pawn:MC_Montage(StaticFindObject(SIT), 1, false)
    arrange(entry)
    return true
end

-- Der Host steigt über das Spiel selbst aus, Gäste stellt er hier neben das Auto.
local function leave(entry, i, name)
    local p = table.remove(entry.people, i)
    if valid(p.pawn) then
        p.pawn:MC_StopMontage(StaticFindObject(SIT), true)
        p.pawn:SetReplicateMovement(true)
        tell(p.pawn, 0)
        if p.controller then
            p.pawn["InVehicle?"] = false
            p.pawn:K2_DetachFromActor(1, 1, 1)
            p.pawn.CharacterMovement.bIgnoreClientMovementErrorChecksAndCorrection = false
            if valid(entry.car) then
                local at = entry.car.Mesh:GetSocketLocation(FName(i % 2 == 0 and "PassengerSide" or "DriverSide"))
                p.pawn:K2_TeleportTo(at, {Pitch = 0, Yaw = p.pawn:K2_GetActorRotation().Yaw, Roll = 0})
            end
            if not p.pawn["PlayerDead?"] then p.pawn.CharacterMovement:SetMovementMode(1, 0) end
        end
    end
    if #entry.people > 0 and valid(entry.car) then arrange(entry) else empty(entry) cars[name] = nil end
end

net.on("Sit", function(controller)
    local pawn = controller.Pawn
    if not valid(pawn) or pawn["PlayerDead?"] or seatOf(pawn) then return end
    local car, near = nil, REACH
    vehicles(pawn:GetWorld(), function(c)
        local d = c:GetDistanceTo(pawn)
        if d < near then car, near = c, d end
    end)
    if not car or not enter(car, pawn, controller) then net.toGuest(controller, "Seat", "none") end
end)

net.on("Leave", function(controller)
    local entry, i, name = seatOf(controller.Pawn)
    if entry then leave(entry, i, name) end
end)

local function clamp(text, low) return math.max(low, math.min(1, tonumber(text) or 0)) end
net.on("Drive", function(controller, text)
    local entry, i = seatOf(controller.Pawn)
    if i ~= 1 then return end
    local throttle, steer, brake, hand = text:match("^([^,]*),([^,]*),([^,]*),([^,]*)$")
    entry.input = {throttle = clamp(throttle, 0), steer = clamp(steer, -1), brake = clamp(brake, 0), hand = hand == "1"}
    drive(entry)
end)

-- Hupe, Licht und Aufrichten: wer im Auto sitzt, löst es bei den anderen Insassen mit aus.
local EXTRAS = {Horn = true, TurnOnOffLights = true, Event_FlipVehicle = true}
local function extra(car, name)
    passing = true
    local ok, err = pcall(function() car[name](car) end)
    passing = false
    if not ok then error(err) end
end
local function share(entry, name, except)
    for _, p in ipairs(entry.people) do
        if p.controller and not (except and same(p.controller, except)) then net.toGuest(p.controller, "Extra", name) end
    end
end
net.on("Extra", function(controller, name)
    if not EXTRAS[name] then return end
    if not controller then
        if mine and valid(mine.car) and name ~= "Event_FlipVehicle" then extra(mine.car, name) end
        return
    end
    local entry = seatOf(controller.Pawn)
    if entry then extra(entry.car, name) share(entry, name, controller) end
end)

net.on("Ride", function(_, text)
    local id, i = text:match("^(%d+),(%d)$")
    if id then riders[tonumber(id)] = tonumber(i) end
end)

net.on("Seat", function(_, seat)
    if not mine or not valid(mine.car) then return end
    if seat == "none" then mine.car:ExitVehicle({}) return end
    mine.place = tonumber(seat)
    mine.seat, mine.input, mine.sent = mine.place == 1 and "drive" or "ride", still(), nil
end)

-- Tank und Zustand führt der Host.
net.on("Car", function(_, text)
    if not mine or not valid(mine.car) then return end
    local fuel, health, engine = text:match("^([^,]*),([^,]*),([^,]*)$")
    local car = mine.car
    car.FuelComponent.CurrentFuel, car.VehicleHealthComponent.CurrentHealth = tonumber(fuel), tonumber(health)
    car.FuelComponent.Empty, car["EngineOn?"] = tonumber(fuel) <= 0, engine == "1"
    if valid(car.VehicleUI) then
        car.VehicleUI:UpdateFuel(car.FuelComponent.CurrentFuel, car.FuelComponent.MaxFuel)
        car.VehicleUI:UpdateHealth(car.VehicleHealthComponent.CurrentHealth, car.VehicleHealthComponent.MaxHealth)
    end
end)

-- Jede Lenkeingabe des Spiels läuft hier durch: Beim Host gilt die des Fahrers, beim Gast merken wir sie uns zum Senden.
local function filter(name, field, rest)
    RegisterHook(MOVEMENT .. name, function(self, value)
        if passing or not session.role then return end
        local car = self:get():GetOwner()
        if session.role == "host" then
            local entry = cars[key(car)]
            if entry and entry.people[1].controller then value:set(entry.input[field]) end
        elseif mine and same(car, mine.car) then
            if mine.seat == "drive" then mine.input[field] = value:get() else value:set(rest) end
        end
    end)
end

local function hook(car)
    hooked = true
    filter("SetThrottleInput", "throttle", 0)
    filter("SetSteeringInput", "steer", 0)
    filter("SetBrakeInput", "brake", 0)
    filter("SetHandbrakeInput", "hand", false)
    local class = car:GetClass()
    while class:GetFName():ToString() ~= "BP_VehicleMaster_C" do class = class:GetSuperStruct() end
    for name in pairs(EXTRAS) do
        RegisterHook(class:GetFullName():match("^%S+ (.+)$") .. ":" .. name, function(self)
            if passing or not session.role then return end
            if session.role == "guest" then
                if mine and same(self:get(), mine.car) then net.toHost("Extra", name) end
            else
                local entry = cars[key(self:get())]
                if entry then share(entry, name) end
            end
        end)
    end
end

local function hostFast(pc)
    local own, known = pc.Pawn, nil
    for name, entry in pairs(cars) do
        for i = #entry.people, 1, -1 do
            local p = entry.people[i]
            if not valid(entry.car) or not valid(p.pawn) or p.pawn["PlayerDead?"] or not p.pawn["InVehicle?"] then leave(entry, i, name) break end
        end
    end
    if valid(own) and own["InVehicle?"] and valid(own.VehicleDrivingComponent.Vehicle) and not seatOf(own) then
        -- Das Spiel setzt den Spieler verzögert auf den Platz, vorher würde es unsere Anordnung überschreiben.
        enter(own.VehicleDrivingComponent.Vehicle, own, nil)
    end
end

-- Mitspieler auf ihren Platz setzen oder wieder herausnehmen
local function guestRiders(pc)
    if not next(riders) then return end
    for _, p in ipairs(session.characters(pc:GetWorld())) do
        local i = valid(p.PlayerState) and not same(p, pc.Pawn) and riders[p.PlayerState.PlayerId]
        local car = i and p:GetAttachParentActor()
        if i and i <= 0 then
            if i == 0 then
                if valid(car) then p:K2_DetachFromActor(1, 1, 1) end
                p["InVehicle?"] = false
            end
            riders[p.PlayerState.PlayerId] = i > -3 and i - 1 or nil
            -- Sein Platz neben dem Auto kam schon an, als er für uns noch saß. Ohne das stünde er daneben, bis er losläuft.
            if i == -3 then p:K2_SetActorLocation(p.ReplicatedMovement.Location, false, {}, true) end
        elseif i then
            if not valid(car) then
                local near = REACH
                vehicles(pc:GetWorld(), function(c)
                    local d = c:GetDistanceTo(p)
                    if d < near then car, near = c, d end
                end)
            end
            if valid(car) then
                p["InVehicle?"] = true -- für die Sitzhaltung
                seat(p, car, i)
            end
        end
    end
end

local function guestFast(pc)
    guestRiders(pc)
    local pawn = pc.Pawn
    local car = pawn["InVehicle?"] and pawn.VehicleDrivingComponent.Vehicle
    if mine and not (car and same(car, mine.car)) then
        net.toHost("Leave")
        mine = nil
    end
    if not mine and car and valid(car) then
        mine = {car = car, seat = "wait", input = still()}
        net.toHost("Sit")
    end
    -- Das Spiel setzt jeden auf den Fahrerplatz, und das mit Verzögerung.
    if mine and mine.place and same(pawn:GetAttachParentActor(), mine.car) then seat(pawn, mine.car, mine.place) end
    if not mine or mine.seat ~= "drive" then return end
    local i = mine.input
    local text = string.format("%.2f,%.2f,%.2f,%d", i.throttle, i.steer, i.brake, i.hand and 1 or 0)
    if text ~= mine.sent then mine.sent = text net.toHost("Drive", text) end
end

local function ready()
    local pc = session.localController()
    if session.role and pc and valid(pc:GetWorld().NetDriver) and valid(pc.Pawn) and pc.Pawn:GetClass():GetFName():ToString() == "BP_PlayerCharacter_C" then return pc end
end

function vehicle.fast()
    local pc = ready()
    if not pc then if not session.role then cars, mine, running, riders = {}, nil, {}, {} end return end
    if not hooked then
        local car = FindFirstOf("BP_VehicleMaster_C")
        if not valid(car) then return end
        hook(car)
    end
    if session.role == "host" then hostFast(pc) else guestFast(pc) end
end

function vehicle.tick()
    local pc = ready()
    if not pc then return end
    ticks = ticks + 1
    if session.role == "host" then
        for _, entry in pairs(cars) do
            local car = entry.car
            if valid(car) then
                local text = string.format("%.2f,%.2f,%d", car.FuelComponent.CurrentFuel, car.VehicleHealthComponent.CurrentHealth, car["EngineOn?"] and 1 or 0)
                for i, p in ipairs(entry.people) do
                    if p.controller then net.toGuest(p.controller, "Car", text) end
                    tell(p.pawn, i) -- wiederholt, falls jemand später dazukommt
                end
                if ticks % 2 == 0 and car.FuelComponent.CurrentFuel > 0 then car:Event_Noise() end -- Zombies hören den Motor
            end
        end
        return
    end
    -- Autos, in denen andere sitzen
    local now = {}
    for _, p in ipairs(session.characters(pc:GetWorld())) do
        local car = p:GetAttachParentActor()
        if not same(p, pc.Pawn) and valid(car) and not (mine and same(car, mine.car)) then now[key(car)] = car end
    end
    for name, car in pairs(now) do if not running[name] then occupied(car, true) end end
    for name, car in pairs(running) do if not now[name] and valid(car) and not (mine and same(car, mine.car)) then occupied(car, false) end end
    running = now
end

return vehicle
