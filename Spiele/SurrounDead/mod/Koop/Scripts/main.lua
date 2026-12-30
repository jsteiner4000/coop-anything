-- Koop: gemeinsame Welt über Unreals eigenen Listen-Server. Ohne KOOP_DIR (normaler Start über Steam) gibt es nur den Knopf "Co-op".
local modules = not os.getenv("KOOP_DIR") and {require("menu")} or {require("session"), require("menu"), require("outfit"), require("actions"), require("players"), require("guest"),
    require("items"), require("world"), require("corpses"), require("beings"), require("vehicle"), require("water"), require("map"), require("progress"), require("talk"), require("build"), require("loot"), require("craft")}
pcall(require, "dev") -- nur in Testinstallationen vorhanden

local function every(ms, name)
    LoopInGameThreadWithDelay(ms, function()
        for _, m in ipairs(modules) do
            local ok, err = pcall(m[name] or function() end)
            if not ok then print("[Koop] " .. tostring(err) .. "\n") end
        end
    end)
end
every(1000, "tick")
every(100, "fast")
