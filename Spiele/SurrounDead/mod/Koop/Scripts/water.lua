-- Schwimmen: Ob eine Figur schwimmt, stellt nur der Host fest und überträgt es im Original nicht. Außerdem schaltet das Spiel
-- dafür die ganze Welt auf Wasser um. Damit dann nicht alle anderen mitschwimmen, darf es nur, wer wirklich im Wasser ist.
local session = require("session")
local valid = session.valid
local water = {}

function water.fast()
    local pc = session.localController()
    if not session.role or not pc or not valid(pc:GetWorld().NetDriver) then return end
    local volume, any = nil, false
    for _, p in ipairs(session.characters(pc:GetWorld())) do
        local c = p.SwimmingComponent
        if valid(c) then
            if session.role == "host" then
                if not c.bReplicates then c:SetIsReplicated(true) end
            elseif not valid(c.Player) then
                c.Player = p -- setzt das Spiel nur beim Host
            end
            local swims = c["IsSwimming?"]
            any = any or swims
            volume = p.CharacterMovement:GetPhysicsVolume()
            p.CharacterMovement.NavAgentProps.bCanSwim = swims
        end
    end
    -- Steigt einer aus dem Wasser, schaltet das Spiel die Welt zurück, auch wenn der andere noch schwimmt.
    if valid(volume) and volume.bWaterVolume ~= any then volume.bWaterVolume = any end
end

return water
