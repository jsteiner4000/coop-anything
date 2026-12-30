-- Probe: liegen die Loot-Punkte dort, wo die Karte des Spiels denselben Behälter hinrechnet? Karte muss offen sein.
local L=require("loot") local w=localPC().Pawn.MinimapSystemComponent.MapWidget local place=L.scaleOf(w) local worst,n=0,0
for _,a in ipairs(FindAllOf("BP_LootContainer_C") or {}) do if S.valid(a) and n<200 then n=n+1 local r={} w["Calculate Actor Position"](w,a,r) r=r.Location or r local l=a:K2_GetActorLocation() local x,y=place(l.X,l.Y) worst=math.max(worst,math.abs(x-r.X),math.abs(y-r.Y)) end end
local t=os.clock() local text=L.collect(localPC().Pawn) out(S.role,"Behälter geprüft",n,"größte Abweichung",worst,"Suche dauert ms",(os.clock()-t)*1000//1,"Zeichen",#text)
