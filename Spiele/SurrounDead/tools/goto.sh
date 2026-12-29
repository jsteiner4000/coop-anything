#!/usr/bin/env bash
# goto.sh x y (in Metern): beide Figuren auf den Boden an diesem Ort setzen
bash tools/send.sh host <<< "for i,p in ipairs(S.characters(localPC():GetWorld())) do p.bCanBeDamaged=false p.CharacterMovement:DisableMovement() p:K2_TeleportTo({X=$1*100+i*150,Y=$2*100,Z=${3:-6000}},p:K2_GetActorRotation()) end" | grep -v OK
sleep ${4:-9}
bash tools/send.sh host <<'E' | cut -c10- | grep -v "^OK"
local K=StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") for _,p in ipairs(S.characters(localPC():GetWorld())) do local l=p:K2_GetActorLocation() local hit={} local ok=K:LineTraceSingle(p,{X=l.X,Y=l.Y,Z=60000},{X=l.X,Y=l.Y,Z=-10000},0,false,{},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)
local z=ok and hit.ImpactPoint and hit.ImpactPoint.Z or hit.Location and hit.Location.Z if z then p:K2_TeleportTo({X=l.X,Y=l.Y,Z=z+100},p:K2_GetActorRotation()) end p.CharacterMovement:SetMovementMode(1,0) out("Boden",tostring(ok),tostring(z)) end
E
