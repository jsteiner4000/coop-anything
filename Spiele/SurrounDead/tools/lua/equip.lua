-- Einer Figur (WHO) einen Gegenstand ins Hauptfach SLOT anlegen: EQUIP(WHO, Klassenpfad ohne _C, SLOT)
function EQUIP(who, n, slot)
  LoadAsset(n) local c=StaticFindObject(n.."_C") if not S.valid(c) then out("fehlt",n) return end
  local l=who:K2_GetActorLocation() local G=StaticFindObject("/Script/Engine.Default__GameplayStatics")
  local t=StaticFindObject("/Script/Engine.Default__KismetMathLibrary"):MakeTransform({X=l.X+90,Y=l.Y,Z=l.Z},{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1})
  local a=G:BeginDeferredActorSpawnFromClass(localPC():GetWorld(),c,t,1,nil,1) G:FinishSpawningActor(a,t,1)
  local u=who.BP_JigMultiplayer.MainContainersIDs[slot]
  who.BP_JigMultiplayer:SERVER_RequestEquipActorToContainer(a,{A=u.A,B=u.B,C=u.C,D=u.D})
  out("angelegt",n:match("[^.]+$"))
end
