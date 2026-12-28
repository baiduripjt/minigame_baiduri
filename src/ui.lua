-- UI for menu/tutorial/gameplay/gameover
---@diagnostic disable: undefined-global

local Systems = require("src.systems")

local UI = {
    w = 1024,
    h = 640,

    fontSmall = nil,
    fontMedium = nil,
    fontLarge = nil,
    fontTitle = nil,

    blinkT = 0,
    eduT = 0,
    eduLine = "",

    alarmSource = nil,
    alarmOn = false,

    bgT = 0,

    buttons = {
        start = { x = 310, y = 360, w = 180, h = 54, label = "MULAI" },
        tutorial = { x = 534, y = 360, w = 180, h = 54, label = "TUTORIAL" },
    },
}

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function pointIn(x, y, r)
    return x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h
end

local function makeAlarmBeep()
    local rate = 44100
    local len = 0.22
    local samples = math.floor(rate * len)
    local data = love.sound.newSoundData(samples, rate, 16, 1)
    local f = 880
    for i = 0, samples - 1 do
        local t = i / rate
        local s = math.sin(2 * math.pi * f * t) * 0.22
        local gate = (math.sin(2 * math.pi * 8 * t) > 0) and 1 or 0
        data:setSample(i, s * gate)
    end
    local src = love.audio.newSource(data, "static")
    src:setLooping(true)
    return src
end

local function drawButton(btn, hovered, accent)
    local r, g, b = accent[1], accent[2], accent[3]
    local mul = hovered and 1.15 or 1.0
    love.graphics.setColor(r * 0.25 * mul, g * 0.25 * mul, b * 0.25 * mul, 0.9)
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 12, 12)
    love.graphics.setColor(r * mul, g * mul, b * mul, 0.9)
    love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 12, 12)
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.setFont(UI.fontMedium or love.graphics.getFont())
    love.graphics.printf(btn.label, btn.x, btn.y + 16, btn.w, "center")
end

local function drawSystemCard(x, y, sys, blink)
    local ok = (sys.status == "ok")
    local green = { 0.2, 0.85, 0.35 }
    local red = { 1.0, 0.25, 0.2 }
    local c = ok and green or red

    local alpha = 1
    if (not ok) and blink then
        alpha = 0.5 + 0.5 * blink
    end

    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", x, y, 220, 120, 14, 14)
    love.graphics.setColor(c[1], c[2], c[3], 0.85 * alpha)
    love.graphics.rectangle("line", x, y, 220, 120, 14, 14)

    love.graphics.setFont(UI.fontMedium or love.graphics.getFont())
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.print(sys.name, x + 14, y + 12)

    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    love.graphics.setColor(0.75, 0.85, 1, 0.9)
    love.graphics.print(("Key: %s"):format(sys.key), x + 14, y + 40)

    if ok then
        love.graphics.setColor(0.85, 1, 0.9, 0.95)
        love.graphics.print("Status: OK", x + 14, y + 66)
    else
        love.graphics.setColor(1, 0.75, 0.7, 0.95)
        love.graphics.print(("Status: ERROR (%.1fs)"):format(math.max(0, sys.timer)), x + 14, y + 66)
        -- simple timer bar
        local barX, barY, barW, barH = x + 14, y + 92, 192, 14
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", barX, barY, barW, barH, 8, 8)
        -- ratio is relative; UI uses 3s baseline so players feel urgency even as fixTime scales
        local ratio = clamp(sys.timer / 3.0, 0, 1)
        love.graphics.setColor(1, 0.35, 0.25, 0.9)
        love.graphics.rectangle("fill", barX, barY, barW * ratio, barH, 8, 8)
        love.graphics.setColor(1, 1, 1, 0.25)
        love.graphics.rectangle("line", barX, barY, barW, barH, 8, 8)
    end
end

local function drawRoomBackground(t, w, h)
    -- floor / wall gradient
    love.graphics.setColor(0.06, 0.09, 0.14)
    love.graphics.rectangle("fill", 0, 0, w, h)
    love.graphics.setColor(0.08, 0.11, 0.16)
    love.graphics.rectangle("fill", 0, h * 0.55, w, h * 0.45)

    -- steel grid on floor
    love.graphics.setColor(0.12, 0.16, 0.22, 0.55)
    local step = 64
    local off = (t * 18) % step
    for x = -step, w + step, step do
        love.graphics.rectangle("fill", x + off, h * 0.55, 2, h * 0.45)
    end
    for y = h * 0.55, h, step do
        love.graphics.rectangle("fill", 0, y, w, 2)
    end

    -- pipes (simple illustration)
    love.graphics.setLineWidth(10)
    love.graphics.setColor(0.28, 0.32, 0.38, 0.9)
    love.graphics.line(70, 280, 980, 280)
    love.graphics.line(160, 280, 160, 520)
    love.graphics.line(600, 280, 600, 520)
    love.graphics.setLineWidth(4)
    love.graphics.setColor(0.5, 0.55, 0.6, 0.35)
    love.graphics.line(70, 286, 980, 286)

    -- valves
    local function valve(cx, cy)
        love.graphics.setColor(0.22, 0.24, 0.28, 0.95)
        love.graphics.circle("fill", cx, cy, 16)
        love.graphics.setColor(0.75, 0.25, 0.2, 0.9)
        love.graphics.rectangle("fill", cx - 22, cy - 4, 44, 8, 4, 4)
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.circle("line", cx, cy, 16)
    end
    valve(340, 280)
    valve(760, 280)

    -- control panel box with blinking lights
    love.graphics.setColor(0, 0, 0, 0.45)
    love.graphics.rectangle("fill", 820, 40, 180, 90, 12, 12)
    love.graphics.setColor(0.35, 0.4, 0.5, 0.5)
    love.graphics.rectangle("line", 820, 40, 180, 90, 12, 12)
    love.graphics.setColor(0.85, 0.9, 1, 0.85)
    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    love.graphics.print("Panel Indikator", 836, 54)

    local blink = (math.sin(t * 6) + 1) / 2
    local function light(x, y, col, a)
        love.graphics.setColor(col[1], col[2], col[3], a)
        love.graphics.circle("fill", x, y, 7)
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.circle("line", x, y, 7)
    end
    light(850, 95, { 0.2, 0.9, 0.35 }, 0.35 + 0.55 * blink)
    light(880, 95, { 1.0, 0.3, 0.2 }, 0.15 + 0.75 * (1 - blink))
    light(910, 95, { 1.0, 0.85, 0.2 }, 0.2 + 0.65 * (math.sin(t * 9) * 0.5 + 0.5))
end

function UI.init(opts)
    UI.w = (opts and opts.w) or UI.w
    UI.h = (opts and opts.h) or UI.h
    UI.fontSmall = opts and opts.fontSmall or UI.fontSmall
    UI.fontMedium = opts and opts.fontMedium or UI.fontMedium
    UI.fontLarge = opts and opts.fontLarge or UI.fontLarge
    UI.fontTitle = opts and opts.fontTitle or UI.fontTitle

    UI.alarmSource = makeAlarmBeep()
    UI.reset()
end

function UI.reset()
    UI.blinkT = 0
    UI.eduT = 0
    UI.eduLine = ""
    UI.alarmOn = false
    UI.bgT = 0
    if UI.alarmSource then UI.alarmSource:stop() end
end

function UI.update(dt, game)
    UI.blinkT = UI.blinkT + dt
    UI.bgT = UI.bgT + dt

    UI.eduT = UI.eduT + dt
    if UI.eduT >= 1 then
        UI.eduT = 0
        if game and game.systems and game.systems.getEducationLine then
            UI.eduLine = game.systems:getEducationLine()
        end
    end

    local hasError = false
    if game and game.systems then
        hasError = Systems.hasAnyError(game.systems)
    end

    if game and game.state == "playing" and hasError then
        if not UI.alarmOn and UI.alarmSource then
            UI.alarmSource:play()
            UI.alarmOn = true
        end
    else
        if UI.alarmOn and UI.alarmSource then
            UI.alarmSource:stop()
            UI.alarmOn = false
        end
    end
end

function UI.draw(game)
    -- illustrated background (less boring)
    drawRoomBackground(UI.bgT, UI.w, UI.h)

    if not game then return end

    if game.state == "menu" then
        UI._drawMenu(game)
        return
    end
    if game.state == "tutorial" then
        UI._drawTutorial(game)
        return
    end

    UI._drawPlaying(game)
    if game.state == "gameover" then
        UI._drawGameOver(game)
    end
end

function UI._drawMenu(_game)
    -- make menu feel like "station"
    drawRoomBackground(UI.bgT, UI.w, UI.h)

    love.graphics.setFont(UI.fontTitle or love.graphics.getFont())
    love.graphics.setColor(1, 0.85, 0.2)
    love.graphics.printf("OPERATOR KAMAR MESIN PKS", 0, 140, UI.w, "center")

    love.graphics.setFont(UI.fontMedium or love.graphics.getFont())
    love.graphics.setColor(0.8, 0.9, 1, 0.95)
    love.graphics.printf("Mode: Time Attack / Reflex\nRespon kerusakan secepatnya sebelum timer habis.", 0, 205, UI.w, "center")

    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    love.graphics.setColor(0.7, 0.8, 1, 0.9)
    love.graphics.printf("Shortcut: ENTER/SPACE = Mulai | H = Tutorial | ESC = Keluar", 0, 288, UI.w, "center")

    local mx, my = love.mouse.getPosition()
    drawButton(UI.buttons.start, pointIn(mx, my, UI.buttons.start), { 0.25, 0.9, 0.4 })
    drawButton(UI.buttons.tutorial, pointIn(mx, my, UI.buttons.tutorial), { 0.35, 0.65, 1.0 })

    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    love.graphics.setColor(0.65, 0.75, 0.9, 0.9)
    love.graphics.printf("Tips edukasi: setiap error punya info singkat tentang fungsinya di PKS.", 0, UI.h - 60, UI.w, "center")

    love.graphics.setColor(0.8, 0.9, 1, 0.95)
    love.graphics.printf("By Masitoh Intan Baiduri Panjaitan 202415035", 0, UI.h - 30, UI.w, "center")
end

function UI._drawTutorial(_game)
    drawRoomBackground(UI.bgT, UI.w, UI.h)

    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", 120, 90, UI.w - 240, UI.h - 180, 16, 16)
    love.graphics.setColor(0.35, 0.65, 1, 0.45)
    love.graphics.rectangle("line", 120, 90, UI.w - 240, UI.h - 180, 16, 16)

    love.graphics.setFont(UI.fontTitle or love.graphics.getFont())
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.printf("TUTORIAL", 0, 120, UI.w, "center")

    love.graphics.setFont(UI.fontMedium or love.graphics.getFont())
    love.graphics.setColor(0.85, 0.92, 1, 0.95)
    local text =
        "Tujuan: perbaiki sistem yang ERROR sebelum timer habis.\n\n" ..
        "Tombol perbaikan:\n" ..
        "- B = Boiler\n" ..
        "- T = Turbin\n" ..
        "- G = Generator\n" ..
        "- W = Water Feed\n\n" ..
        "Aturan:\n" ..
        "- Kalau salah tombol saat ada error → GAME OVER\n" ..
        "- Kalau telat (timer habis) → GAME OVER\n" ..
        "- Semakin lama bertahan, error makin sering dan timer makin pendek.\n\n" ..
        "Tekan SPACE untuk mulai, atau ENTER/BACKSPACE untuk kembali ke menu."
    love.graphics.printf(text, 170, 190, UI.w - 340, "left")

    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    love.graphics.setColor(0.8, 0.9, 1, 0.95)
    love.graphics.printf("By Masitoh Intan Baiduri Panjaitan 202415035", 170, UI.h - 80, UI.w - 340, "center")
end

function UI._drawPlaying(game)
    -- subtle dark overlay so cards readable
    love.graphics.setColor(0, 0, 0, 0.18)
    love.graphics.rectangle("fill", 0, 0, UI.w, UI.h)

    -- header
    love.graphics.setFont(UI.fontMedium or love.graphics.getFont())
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.print(("Score: %d"):format(math.floor(game.score)), 24, 18)
    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    love.graphics.setColor(0.75, 0.85, 1, 0.9)
    love.graphics.print(("Survive: %.1fs"):format(game.timeAlive), 24, 44)
    love.graphics.print(("Spawn interval: %.2fs | Fix time: %.2fs"):format(game.spawnInterval, game.fixTime), 24, 64)

    local blink = (math.sin(UI.blinkT * 10) + 1) / 2
    local s = game.systems
    if not s then return end

    drawSystemCard(90, 120, s:get("boiler"), blink)
    drawSystemCard(344, 120, s:get("turbin"), blink)
    drawSystemCard(598, 120, s:get("generator"), blink)
    drawSystemCard(852 - 220, 260, s:get("water"), blink)

    -- instruction footer
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", 24, UI.h - 92, UI.w - 48, 70, 12, 12)
    love.graphics.setColor(0.2, 0.9, 0.4, 0.18)
    love.graphics.rectangle("line", 24, UI.h - 92, UI.w - 48, 70, 12, 12)
    love.graphics.setColor(0.9, 1, 0.95, 0.95)
    love.graphics.setFont(UI.fontSmall or love.graphics.getFont())
    local line = UI.eduLine
    if line == "" then
        line = "Edukasi: tekan tombol sesuai sistem yang error (B/T/G/W)."
    end
    love.graphics.printf(line, 44, UI.h - 78, UI.w - 88, "left")
end

function UI._drawGameOver(game)
    love.graphics.setColor(0, 0, 0, 0.78)
    love.graphics.rectangle("fill", 0, 0, UI.w, UI.h)
    love.graphics.setFont(UI.fontTitle or love.graphics.getFont())
    love.graphics.setColor(1, 0.2, 0.15)
    love.graphics.printf("GAME OVER", 0, 210, UI.w, "center")
    love.graphics.setFont(UI.fontMedium or love.graphics.getFont())
    love.graphics.setColor(0.95, 0.9, 0.85)
    love.graphics.printf(game.gameOverReason or "Gagal.", 0, 270, UI.w, "center")
    love.graphics.setColor(0.7, 0.85, 1)
    love.graphics.printf("R / ENTER / SPACE = Restart | M = Menu", 0, 330, UI.w, "center")
end

function UI.mousepressed(game, x, y, button)
    if button ~= 1 then return end
    if not game or game.state ~= "menu" then return end

    if pointIn(x, y, UI.buttons.start) then
        game.start()
        return
    end
    if pointIn(x, y, UI.buttons.tutorial) then
        game.showTutorial()
        return
    end
end

return UI