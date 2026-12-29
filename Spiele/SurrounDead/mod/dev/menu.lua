-- meldet TASTE am Startbildschirm und MENUE im Hauptmenü
if S.shown("LoadingScreenWidget_C") then return end
if S.shown("MenuWidget_C") then cmd("t.MaxFPS 30") out("MENUE") elseif S.shown("PressAnyKeyWidget_C") then out("TASTE") end
