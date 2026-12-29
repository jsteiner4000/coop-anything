#!/usr/bin/env bash
# read.sh host|guest Klassenpfad...: Logik aller Funktionen lesbar nach logs/bp/<Klasse>.txt
W=$(pwd -W); P=$(tail -n1 logs/pids-$1); r=$1; shift
[ -f build/Kismet.exe ] || "$WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe" -nologo -platform:x64 -optimize+ -codepage:65001 "-out:$(cygpath -w build/Kismet.exe)" "$(cygpath -w tools/bp/Kismet.cs)" || exit 1
for c in "$@"; do n=${c##*.}
bash tools/send.sh $r <<L | grep -E "fehlt|FEHLER|SYNTAX"
local o=StaticFindObject("$c") if not S.valid(o) then LoadAsset((("$c"):gsub("_C$",""))) o=StaticFindObject("$c") end if not S.valid(o) then out("fehlt $c") return end
local f=io.open("$W/logs/bp/$n.list","w") o:ForEachFunction(function(x) f:write(string.format("%d",x:GetAddress()),"|",x:GetFName():ToString(),"\n") end) f:close()
L
build/Kismet.exe $P "logs/bp/$n.list" "logs/bp/$n.txt"
grep -oE "\{[0-9]+\}" "logs/bp/$n.txt" | tr -d '{}' | sort -un > logs/bp/names
bash tools/send.sh $r <<L | grep -E "FEHLER|SYNTAX"
local g=io.open("$W/logs/bp/names.out","w") for l in io.lines("$W/logs/bp/names") do g:write(l,"\t",FName(tonumber(l)):ToString(),"\n") end g:close()
L
node -e 'const fs=require("fs"),m=new Map(fs.readFileSync("logs/bp/names.out","utf8").split(/\r?\n/).map(l=>l.replace(/_0$/,"").split("\t")));const p=process.argv[1];fs.writeFileSync(p,fs.readFileSync(p,"utf8").replace(/\{(\d+)\}/g,(x,k)=>m.get(k)??x))' "logs/bp/$n.txt"
echo "$n $(grep -c '^###' logs/bp/$n.txt) Funktionen, $(grep -c ABBRUCH logs/bp/$n.txt) Abbrüche"; rm logs/bp/$n.list; done
