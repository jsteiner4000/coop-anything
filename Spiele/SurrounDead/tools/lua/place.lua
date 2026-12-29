-- WHO, SIDE: Figur mit freier Sicht 170 vor die Kiste stellen
local p=WHO=="guest" and GP or localPC().Pawn local o=WHO=="guest" and localPC().Pawn or GP
local l,f=BOX:K2_GetActorLocation(),BOX:GetActorForwardVector()
local M=StaticFindObject("/Script/Engine.Default__KismetMathLibrary") local a=math.rad(SIDE) local dx,dy=f.X*math.cos(a)-f.Y*math.sin(a),f.X*math.sin(a)+f.Y*math.cos(a)
local at={X=l.X+dx*150,Y=l.Y+dy*150,Z=l.Z+110} p:K2_TeleportTo(at,M:FindLookAtRotation(at,{X=l.X,Y=l.Y,Z=at.Z})) o:K2_TeleportTo({X=l.X+dx*700,Y=l.Y+dy*700,Z=l.Z+150},{Pitch=0,Yaw=0,Roll=0})
