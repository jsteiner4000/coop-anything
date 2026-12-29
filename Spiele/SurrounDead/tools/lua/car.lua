-- nächstes Auto suchen, beide Figuren davor
local best,bd for _,c in ipairs(FindAllOf("BP_VehicleMaster_C")) do if S.valid(c) and c:GetFullName():find("Persistent") and c:GetClass():GetFName():ToString()==(KIND or "Vehicle_SUV_C") then local d=c:GetDistanceTo(localPC().Pawn) if not bd or d<bd then best,bd=c,d end end end
CAR=best local l,r,f=best:K2_GetActorLocation(),best:GetActorRightVector(),best:GetActorForwardVector()
for i,p in ipairs(S.characters(localPC():GetWorld())) do p.bCanBeDamaged=false p:K2_TeleportTo({X=l.X-r.X*(250+i*80),Y=l.Y-r.Y*(250+i*80),Z=l.Z+150},{Pitch=0,Yaw=best:K2_GetActorRotation().Yaw+90,Roll=0}) end out("Auto",best:GetFullName():match("[^.]+$"),l.X,l.Y,l.Z, best.FuelComponent.CurrentFuel)
