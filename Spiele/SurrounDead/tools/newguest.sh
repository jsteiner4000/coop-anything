#!/usr/bin/env bash
# newguest.sh: dem Gast eine neue Figur geben, GP auf dem Host zeigt danach auf sie
bash tools/send.sh host <<< 'for _,p in ipairs(S.characters(localPC():GetWorld())) do if p:GetAddress()~=localPC().Pawn:GetAddress() then p:K2_DestroyActor() end end' >/dev/null; sleep 3.5
bash tools/send.sh host <<< 'for _,p in ipairs(S.characters(localPC():GetWorld())) do p.bCanBeDamaged=false if p:GetAddress()~=localPC().Pawn:GetAddress() then GP=p end end' >/dev/null
