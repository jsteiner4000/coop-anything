# lib.sh: Hilfen für die Testskripte (source tools/lib.sh)
f(){ tail -n 1 logs/$1.log | grep -oE '"(role|players|pawns)":("[a-z]+"|[0-9])' | sed 's/"[a-z]*"://' | tr -d '"' | tr '\n' ' '; }
until_state(){ for ((i=0;i<$2;i++)); do [ "$(f host)| $(f guest)" = "$1" ] && { echo "nach $i s: $1"; return; }; sleep 1; done; echo "NICHT ERREICHT: $(f host)| $(f guest)"; exit 1; }
errors(){ grep -aE "\[Koop\]" "E:/SteamLibrary/steamapps/common/SurrounDead/SurrounDead/Binaries/Win64/ue4ss/UE4SS.log" | cut -c42-370 | sort | uniq -c | sort -rn | head -8; }
press(){ bash tools/send.sh $1 <<< "press('$2')" | grep -oE "(GEDR|NICHT|FEHLER).*"; }
tap(){ for k in 1 2 3 4 5 6; do press $1 "$2" | grep GEDR && return; sleep .7; done; echo "FEHLT: $2"; exit 1; }
hosting(){ press host 'Host Game'; press host "${1:-Start Hosting}"; [ -n "$1" ] && press host "Start Hosting"; }
joining(){ press guest "Join Friend"; press guest Mika; }

# Loot-Proben: Inhalt der Kiste BOX und die Taschen beider Spieler; Taste bei host|guest drücken
show(){ echo "== $1"; bash tools/send.sh host < tools/lua/box.lua | cut -c10- | grep -v ^OK; bash tools/inv.sh | grep -oE "^(HOST|GAST-SICHT|GAST)|22:[^|]*" | paste -sd' '; }
key(){ local P=$(tail -n1 logs/pids-$1); powershell -NoProfile -ExecutionPolicy Bypass -Command "& tools/front.ps1 -Id $P | Out-Null; Start-Sleep -Milliseconds 400; & tools/hold.ps1 -Id $P -Keys $2 -Ms 80"; sleep 1.5; }

# Kampfproben: spawn Abstand host|guest stellt einen Zombie vor die Figur, die andere tritt zur Seite; life zeigt sein Leben.
# Zombies würfeln beim Entstehen 90-110 Leben, deshalb immer mit dem Wert "vorher" vergleichen.
life(){ bash tools/send.sh host <<< 'ZH()' | grep -oE "CurrentHealth=[0-9.]*|weg"; }
spawn(){ local W=GP; [ $2 = host ] && W='localPC().Pawn'
 { echo "for _,z in ipairs(FindAllOf('BP_MasterZombie_C') or {}) do if S.valid(z) and z:GetDistanceTo(GP)<9000 then z:K2_DestroyActor() end end LoadAsset('/Game/AI/Zombies/Roamer/BP_Zombie_Roamer.BP_Zombie_Roamer')"
   sed "s#/Game/AI/Zombies/BP_Zombie_Roamer#/Game/AI/Zombies/Roamer/BP_Zombie_Roamer#; s/110/$1/g; s/^local l,f=GP:/W=$W local l,f=W:/; s/,GP:GetActorForwardVector()/,W:GetActorForwardVector()/; s/GP:K2_GetActorRotation/W:K2_GetActorRotation/" tools/lua/zs.lua
   echo "local w=W local o=w:GetAddress()==GP:GetAddress() and localPC().Pawn or GP local l,f,r=w:K2_GetActorLocation(),w:GetActorForwardVector(),w:GetActorRightVector() o:K2_TeleportTo({X=l.X-f.X*300-r.X*300,Y=l.Y-f.Y*300-r.Y*300,Z=l.Z+30},{Pitch=0,Yaw=0,Roll=0})"; } | bash tools/send.sh host | grep FEHLER; sleep 1.2; echo "vorher $(life)"; }
aimz(){ local i; for i in 1 2 3 4 5 6; do bash tools/send.sh $1 < tools/lua/lookz.lua; done | grep Fehler | tail -1 | cut -c10-; }
