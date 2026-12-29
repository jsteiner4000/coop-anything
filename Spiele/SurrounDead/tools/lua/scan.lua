-- Eigenschaften und Funktionen einer Klasse (CLS) samt Spiel-Elternklassen; r = wird übertragen, S/M/C = Server/Multicast/Client-Aufruf
local o=StaticFindObject(CLS) if not S.valid(o) then LoadAsset((CLS:gsub("_C$",""))) o=StaticFindObject(CLS) end
if not S.valid(o) then out("fehlt",CLS) return end
local k=o while S.valid(k) and k:GetFullName():find("/Game/") do out("##",k:GetFullName())
 local p,q={},{} k:ForEachProperty(function(x) p[#p+1]=x:GetFName():ToString()..":"..x:GetClass():GetFName():ToString():gsub("Property","") end)
 k:ForEachFunction(function(x) local f=x:GetFunctionFlags() local t=(f&0x200000>0 and "[S]" or "")..(f&0x4000>0 and "[M]" or "")..(f&0x1000000>0 and "[C]" or "") q[#q+1]=t..x:GetFName():ToString() end)
 out("P",table.concat(p," ")) out("F",table.concat(q," ")) k=k:GetSuperStruct() end
