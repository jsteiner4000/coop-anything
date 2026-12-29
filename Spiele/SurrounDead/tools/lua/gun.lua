-- AK vor den Gast legen
local n="/Game/Inventory/Items/Pickups/Weapons/Firearms/Rifles/BP_AK74Pickup.BP_AK74Pickup" LoadAsset(n)
local l,f=GP:K2_GetActorLocation(),GP:GetActorForwardVector() local G=StaticFindObject("/Script/Engine.Default__GameplayStatics")
local t=StaticFindObject("/Script/Engine.Default__KismetMathLibrary"):MakeTransform({X=l.X+f.X*140,Y=l.Y+f.Y*140,Z=l.Z-20},{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})
local a=G:BeginDeferredActorSpawnFromClass(localPC():GetWorld(),StaticFindObject(n.."_C"),t,1,nil,1) G:FinishSpawningActor(a,t,1)
