-- Zeichnet die sichtbare Bewegung beider Figuren auf: r;Zeit;ich;Akteur X;Y;Mesh X;Y;Tempo;MaxTempo
local pc=localPC() local list={} for _,p in ipairs(S.characters(pc:GetWorld())) do list[#list+1]={p=p,me=p:GetAddress()==pc.Pawn:GetAddress()} end
REC={} RECON=true
if not RECLOOP then RECLOOP=true LoopInGameThreadWithDelay(8,function() if not RECON then return end
 for _,e in ipairs(RECLIST) do if S.valid(e.p) then local cam=pc.PlayerCameraManager:GetCameraLocation() local a,m,v=e.p:K2_GetActorLocation(),e.p.Mesh:K2_GetComponentLocation(),e.p:GetVelocity()
 REC[#REC+1]=string.format("%.4f;%d;%.2f;%.2f;%.2f;%.2f;%.0f;%.0f;%.2f;%.2f",os.clock(),e.me and 1 or 0,a.X,a.Y,m.X,m.Y,math.sqrt(v.X^2+v.Y^2),e.p.CharacterMovement.MaxWalkSpeed,cam.X,cam.Y) end end end) end
RECLIST=list
