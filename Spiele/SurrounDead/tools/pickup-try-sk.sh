#!/usr/bin/env bash
# pickup-try.sh host|guest Name: Figur vor den abgelegten Gegenstand stellen, zielen, F
role=$1; P=$(tail -n1 logs/pids-$role)
bash tools/send.sh host <<E >/dev/null
for _,a in ipairs(FindAllOf("BP_SkeletalMeshPickup_C") or {}) do if S.valid(a) and not S.valid(a:GetAttachParentActor()) and a:GetClass():GetFName():ToString():find("$2") then local l=a:K2_GetActorLocation() local p=("$role"=="guest") and GP or localPC().Pawn p:K2_TeleportTo({X=l.X-140,Y=l.Y,Z=l.Z+100},{Pitch=0,Yaw=0,Roll=0}) end end
E
powershell -NoProfile -ExecutionPolicy Bypass -File tools/front.ps1 -Id $P >/dev/null; sleep 1
for i in 1 2 3 4 5 6 7 8 9; do { echo "WHAT='$2'"; cat tools/lua/lookp-sk.lua; } | bash tools/send.sh $role | cut -c10- | grep -v ^OK; done; sleep .7; bash tools/pic.sh $role p-a
powershell -NoProfile -ExecutionPolicy Bypass -File tools/hold.ps1 -Id $P -Keys 70 -Ms ${3:-120}; sleep 1.5; bash tools/pic.sh $role p-b
