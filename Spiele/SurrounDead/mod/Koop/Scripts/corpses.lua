-- Tote Zombies: Der Körper löst sich vom Objekt, und das springt auf den Kartennullpunkt. Unreal hält es dann für zu
-- weit weg und löscht es beim Gast. Der Host überträgt Tote deshalb immer, beim Gast fallen sie um und lassen sich durchsuchen.
local session = require("session")
local valid = session.valid
local corpses = {}

local ZOMBIE = "/Game/AI/Zombies/BP_MasterZombie.BP_MasterZombie_C"
local REPLICATED = 1 -- Role beim Gast: kommt vom Host
local hooked = false

-- where: Lage der Leiche laut Host, falls der Zombie außer Sichtweite gestorben ist
function corpses.fall(zombie, where)
    if not valid(zombie) or zombie.Dead or not zombie["IsDead?"] then return end
    local at = zombie:K2_GetActorLocation()
    if math.abs(at.X) < 100 and math.abs(at.Y) < 100 then
        if not where then return end
        zombie:SetReplicateMovement(false) -- sonst holt Unreal ihn auf den Nullpunkt zurück
        zombie:K2_SetActorLocation({X = where.X, Y = where.Y, Z = where.Z + 20}, false, {}, true)
    end
    zombie.Dead = true -- erst damit lässt das Spiel ihn durchsuchen
    zombie.CapsuleComponent:SetCollisionEnabled(0)
    zombie.CharacterMovement:DisableMovement()
    zombie.Mesh:SetCollisionProfileName(FName("Ragdoll"), true)
    zombie.Mesh:SetSimulatePhysics(true)
end

function corpses.tick()
    -- Die Klasse lädt das Spiel erst mit dem ersten Zombie.
    if hooked or not session.role or not valid(StaticFindObject(ZOMBIE)) then return end
    hooked = true
    RegisterHook(ZOMBIE .. ":OnRep_IsDead?", function(self)
        local zombie = self:get()
        if session.role == "host" then
            if zombie["IsDead?"] then zombie.bAlwaysRelevant = true end
        elseif session.role == "guest" and zombie.Role == REPLICATED then
            corpses.fall(zombie)
        end
    end)
end

return corpses
