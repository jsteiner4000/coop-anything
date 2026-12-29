#!/usr/bin/env bash
# installer-test.sh: Installer an einem nachgemachten Spielordner prüfen (lädt UE4SS von GitHub)
I=build/SurrounDead-Koop-Installer.exe; T=$(mktemp -d); G="$T/Spiel ü"; W="$G/SurrounDead/Binaries/Win64"; n=0
run(){ "$I" $1 "$(cygpath -w "$G")" | cat; return ${PIPESTATUS[0]}; }
ok(){ if eval "$2"; then echo "OK      $1"; else echo "FEHLER  $1"; n=1; fi; }
ok "ohne Spiel: Meldung" '! run install'
mkdir -p "$W"; echo x > "$W/SurrounDead-Win64-Shipping.exe"
mkdir "$W/ue4ss"; ok "fremder Mod-Lader bleibt unberührt" '! run install && [ -z "$(ls -A "$W/ue4ss")" ]'; rmdir "$W/ue4ss"
ok "installieren" 'run install && [ -f "$W/dwmapi.dll" ] && [ -f "$W/ue4ss/Mods/Koop/enabled.txt" ]'
ok "Inhalt vollständig" 'diff -r mod/Koop/Scripts "$W/ue4ss/Mods/Koop/Scripts" && cmp build/KoopTunnel.exe "$W/ue4ss/Mods/Koop/KoopTunnel.exe"'
echo alt > "$W/ue4ss/Mods/Koop/Scripts/alt.lua"
ok "aktualisieren räumt Altes weg" 'run install && [ ! -e "$W/ue4ss/Mods/Koop/Scripts/alt.lua" ]'
mkdir "$W/ue4ss/Mods/Anderer"; mkdir -p "$G/Koop/Sicherungen/a"
ok "entfernen lässt andere Mods stehen" 'run uninstall && [ ! -e "$W/ue4ss/Mods/Koop" ] && [ -d "$W/ue4ss/Mods/Anderer" ] && [ -f "$W/dwmapi.dll" ]'
rmdir "$W/ue4ss/Mods/Anderer"; run install >/dev/null
ok "entfernen ist restlos, Sicherungen bleiben" 'run uninstall && [ "$(ls "$W")" = SurrounDead-Win64-Shipping.exe ] && [ -d "$G/Koop/Sicherungen/a" ]'
rm -rf "${T:?}"; exit $n
