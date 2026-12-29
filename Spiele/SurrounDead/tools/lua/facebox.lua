for _,p in ipairs(S.characters(localPC():GetWorld())) do if p:GetAddress()~=localPC().Pawn:GetAddress() then GP=p end end
BOX=nil local best=1e9 for _,a in ipairs(FindAllOf("Container_MedicalLoot_C") or {}) do if S.valid(a) and a:GetDistanceTo(GP)<best then best=a:GetDistanceTo(GP) BOX=a end end
local l,f=BOX:K2_GetActorLocation(),BOX:GetActorForwardVector() out(BOX:GetFName():ToString(),math.floor(best),"Kisten",#BOX.BP_JigMultiplayer.MainJigContainers)
local ho=localPC().Pawn GP:K2_TeleportTo({X=l.X+f.X*130,Y=l.Y+f.Y*130,Z=l.Z+110},{Pitch=0,Yaw=0,Roll=0}) ho:K2_TeleportTo({X=l.X-f.X*150,Y=l.Y-f.Y*150,Z=l.Z+120},{Pitch=0,Yaw=0,Roll=0})
