#!/usr/bin/env bash
# car-test.sh (nach tools/hidden.sh): Gast fährt, Host fährt mit und umgekehrt, Fahrerwechsel, Aussteigen. Zeigt je Schritt, wer wo sitzt.
g(){ bash tools/send.sh $1 6 | cut -c10- | grep -v "^OK"; }
both(){ echo "== $1"; for r in host guest; do g $r <<< 'local s="" for _,p in ipairs(S.characters(localPC():GetWorld())) do local c=p:GetAttachParentActor() local r=p.CapsuleComponent.RelativeLocation local own=p:GetAddress()==localPC().Pawn:GetAddress()
s=s..((own==(S.role=="host")) and "HOST" or "GAST")..(S.valid(c) and string.format(" sitzt Y=%.0f",r.Y) or " draussen").."  " end if not S.valid(CAR) then CAR=nil end local m=CAR and CAR.VehicleMovementComponent local l=CAR and CAR:K2_GetActorLocation() out(S.role,s,CAR and string.format("Auto %.0f/%.0f %.0f mph Hand=%s Tank=%.1f",l.X/100,l.Y/100,m:GetForwardSpeedMPH(),tostring(m:GetHandbrakeInput()),CAR.FuelComponent.CurrentFuel) or "")'; done; }
IN='local b,bd for _,c in ipairs(FindAllOf("BP_VehicleMaster_C") or {}) do if S.valid(c) and not c.bActorIsBeingDestroyed and c:GetFullName():find("SUV") then local d=c:GetDistanceTo(localPC().Pawn) if not bd or d<bd then b,bd=c,d end end end CAR=b b:Interact_GetInVehicle()'
OUT='if not S.valid(CAR) then return end local p=localPC().Pawn local o={} CAR:ExitVehicle(o) p:VehicleInteraction(false,CAR) p["InVehicle?"]=false p.VehicleDrivingComponent.Vehicle=nil' # wie die Taste im Spiel
gas(){ g $1 <<< "local m=CAR.VehicleMovementComponent m:SetHandbrakeInput(false) m:SetThrottleInput($2)"; }
g host < tools/lua/car.lua; sleep 4
g guest <<< "$IN"; sleep 1.5; both "Gast steigt ein"
g host <<< "$IN"; sleep 1.5; gas host 0; gas guest 1; sleep 2; both "Host dazu, Gast gibt Gas"
gas guest 0; g guest <<< 'CAR.VehicleMovementComponent:SetHandbrakeInput(true)'; sleep 2
g guest <<< "$OUT"; sleep 1.5; both "Gast raus, Host rutscht ans Steuer"
gas host 1; sleep 2; both "Host gibt Gas"; gas host 0; g host <<< 'CAR.VehicleMovementComponent:SetHandbrakeInput(true)'; sleep 1.5
g host <<< "$OUT"; sleep 1.5; both "beide draussen"
