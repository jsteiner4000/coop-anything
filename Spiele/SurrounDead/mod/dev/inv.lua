-- Inventar kompakt: beim Host die Listen beider Spieler, beim Gast sein sichtbares Inventar
local I,N="ContainerItems_16_16E3D87B4C0AC5D6C9C861B96B5ABA8B","ItemInfo_25_937A083B4BD3D9B590E0A69C76A4F6F7"
local U="UniqueServerID_37_C49AE0DA449ACAE3BE4633A263303B68"
for _,p in ipairs(S.characters(localPC():GetWorld())) do local me=p:GetAddress()==localPC().Pawn:GetAddress() local j=p.BP_JigMultiplayer local t={}
 if S.role=="host" then for i=1,#j.MainJigContainers do local c=j.MainJigContainers[i][I] for k=1,#c do local it=c[k][N] t[#t+1]=string.format("%d:%s x%d %.2f #%d",i,it["ItemID_28_01CA27D84AF7D1014D9E2E83894C1848"]:GetFName():ToString(),it["Count_8_DD79AF2A46126A338C8DCCB4616D91CD"],it["Durability_22_A3557C454274D193D47AB9B71FB0C0CA"].X,c[k][U].A) end end
 elseif me then for i=1,#j.LocalJSIContainers do local c=j.LocalJSIContainers[i].ArrayOfItems for k=1,#c do local s=c[k] t[#t+1]=string.format("%d:%s x%d %.2f #%d",i,s.JigDataAsset:GetFName():ToString(),s.ItemCount,s.Dur,s.ItemUniqueID.A) end end end
 if #t>0 then out(S.role=="guest" and "GAST-SICHT " or me and "HOST " or "GAST ",table.concat(t," | ")) end end
