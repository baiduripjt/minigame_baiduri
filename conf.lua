---@diagnostic disable: undefined-global
function love.conf(t)
    t.identity = "kamar-mesin-pks"
    t.console = false

    t.window.title = "Kamar Mesin – Pabrik Kelapa Sawit"
    t.window.width = 1024
    t.window.height = 640
    t.window.resizable = false
    t.window.vsync = 1
end