for _,p in ipairs(S.characters(localPC():GetWorld())) do if p:GetAddress()~=localPC().Pawn:GetAddress() then GP=p end p.bCanBeDamaged=false end
local cls=StaticFindObject("/Game/AI/Zombies/BP_Zombie_Roamer.BP_Zombie_Roamer_C") if not S.valid(cls) then local z=FindFirstOf("BP_Zombie_Roamer_C") cls=S.valid(z) and z:GetClass() or nil end
out("Klasse",cls and cls:GetFullName() or "nil") if cls then
local l,f=GP:K2_GetActorLocation(),GP:GetActorForwardVector() local G=StaticFindObject("/Script/Engine.Default__GameplayStatics") local M=StaticFindObject("/Script/Engine.Default__KismetMathLibrary")
local t=M:MakeTransform({X=l.X+f.X*110,Y=l.Y+f.Y*110,Z=l.Z+20},{Pitch=0,Yaw=GP:K2_GetActorRotation().Yaw+180,Roll=0},{X=1,Y=1,Z=1})
ZO=G:BeginDeferredActorSpawnFromClass(GP:GetWorld(),cls,t,1,nil,1) G:FinishSpawningActor(ZO,t,1) ZO.CharacterMovement:DisableMovement()
ZN={} local function scan(o,pre) local k=o:GetClass() while S.valid(k) and k:GetFullName():find("/Game/") do k:ForEachProperty(function(q) local x,t=q:GetFName():ToString(),q:GetClass():GetFName():ToString() if x:lower():find("health") and (t=="DoubleProperty" or t=="FloatProperty") then ZN[#ZN+1]={o,x,pre} elseif t=="ObjectProperty" and pre=="" and x:lower():find("component") then local c=o[x] if S.valid(c) and c:GetClass():GetFullName():find("/Game/") then scan(c,x..".") end end end) k=k:GetSuperStruct() end end scan(ZO,"") end
function ZH() local t={} for _,e in ipairs(ZN) do if S.valid(e[1]) then t[#t+1]=e[3]..e[2].."="..tostring(e[1][e[2]]) end end out(#t>0 and table.concat(t," ") or "Zombie weg") end ZH()
