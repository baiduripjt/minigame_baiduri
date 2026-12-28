-- Operator Kamar Mesin PKS – Stage 1 (Reflex) -> Stage 2 (Gear Puzzle)
---@diagnostic disable: undefined-global

local ReflexGame = require("src.game")
local ReflexUI = require("src.ui")
local GearStage = require("src.gear_stage.main")

local stage = "reflex" -- reflex | pregear | question | gear
local survivedStage1 = false
local stage1Limit = 45.0

local pregear = {
    btn = { x = 402, y = 420, w = 220, h = 56 },
}

local question = {
    bank = {
        {
            prompt = "Apa nama komponen yang menghasilkan uap di PKS?",
            choices = { "Boiler", "Turbin", "Generator", "Water Feed" },
            answer = 1,
        },
        {
            prompt = "Tombol mana yang digunakan untuk memperbaiki generator?",
            choices = { "B", "T", "G", "W" },
            answer = 3,
        },
        {
            prompt = "Jika sistem error, apa yang harus dilakukan?",
            choices = { "Tekan tombol yang benar", "Tunggu saja", "Reset game", "Matikan komputer" },
            answer = 1,
        },
    },
    current = nil,
    feedback = "",
    hover = nil,
}

local function answerQuestion(choiceIndex)
    if not question.current then return end
    if choiceIndex == question.current.answer then
        question.feedback = "Benar! Masuk ke Stage 2."
        stage = "gear"
        GearStage.init({
            fontSmall = love.graphics.newFont(13),
            fontMedium = love.graphics.newFont(18),
            fontTitle = love.graphics.newFont(34),
        })
        return
    end

    question.feedback = "Jawaban salah. Coba lagi."
end

local function chooseQuestion()
    question.current = question.bank[math.random(1, #question.bank)]
    question.feedback = ""
    question.hover = nil
end

function love.load()
    love.window.setTitle("Operator Kamar Mesin – Time Attack / Reflex (PKS)")
    love.window.setMode(1024, 640, { resizable = false, vsync = true })
    math.randomseed(os.time())

    ReflexUI.init({
        w = 1024,
        h = 640,
        fontSmall = love.graphics.newFont(13),
        fontMedium = love.graphics.newFont(18),
        fontLarge = love.graphics.newFont(26),
        fontTitle = love.graphics.newFont(34),
    })

    GearStage.init({
        fontSmall = love.graphics.newFont(13),
        fontMedium = love.graphics.newFont(18),
        fontTitle = love.graphics.newFont(34),
    })

    stage = "reflex"
    survivedStage1 = false
    ReflexGame.init()
end

function love.update(dt)
    if stage == "reflex" then
        ReflexGame.update(dt)

        -- Stage 1 success condition: survive 45 seconds
        if (not survivedStage1) and ReflexGame.state == "playing" and ReflexGame.timeAlive >= stage1Limit then
            survivedStage1 = true
            stage = "pregear"
        end

        ReflexUI.update(dt, ReflexGame)
        return
    end

    if stage == "pregear" then
        -- wait for click to start stage 2
        return
    end

    if stage == "question" then
        local mx, my = love.mouse.getPosition()
        question.hover = nil
        if question.current then
            for i = 1, #question.current.choices do
                local x, y, w, h = 180, 260 + (i - 1) * 80, 660, 56
                if mx >= x and mx <= x + w and my >= y and my <= y + h then
                    question.hover = i
                    break
                end
            end
        end
        return
    end

    -- stage 2 (gear)
    GearStage.update(dt)
    if GearStage.consumeBackToStage1Request() then
        stage = "reflex"
        survivedStage1 = false
        ReflexGame.resetToMenu()
        ReflexUI.reset()
    end
end

function love.draw()
    if stage == "reflex" then
        ReflexUI.draw(ReflexGame)

        -- show stage timer goal during play
        if ReflexGame.state == "playing" then
            local remaining = math.max(0, stage1Limit - ReflexGame.timeAlive)
            love.graphics.setColor(0, 0, 0, 0.55)
            love.graphics.rectangle("fill", 760, 18, 240, 40, 12, 12)
            love.graphics.setColor(0.85, 0.95, 1, 0.95)
            love.graphics.setFont(love.graphics.newFont(13))
            love.graphics.printf(("Stage 1: %ds left"):format(math.ceil(remaining)), 760, 30, 240, "center")
        end
        return
    end

    if stage == "pregear" then
        -- draw stage 1 screen in background
        ReflexUI.draw(ReflexGame)

        love.graphics.setColor(0, 0, 0, 0.78)
        love.graphics.rectangle("fill", 0, 0, 1024, 640)
        love.graphics.setColor(1, 0.25, 0.2, 0.95)
        love.graphics.setFont(love.graphics.newFont(34))
        love.graphics.printf("MESIN RUSAK!", 0, 200, 1024, "center")
        love.graphics.setColor(0.9, 0.95, 1, 0.95)
        love.graphics.setFont(love.graphics.newFont(18))
        love.graphics.printf(
            "Ada kerusakan mekanik di stasiun kamar mesin.\nKita harus menyusun roda gigi agar sistem kembali berputar!",
            0, 255, 1024, "center"
        )

        local mx, my = love.mouse.getPosition()
        local b = pregear.btn
        local hovered = mx >= b.x and mx <= b.x + b.w and my >= b.y and my <= b.y + b.h
        local mul = hovered and 1.12 or 1.0
        love.graphics.setColor(0.25 * mul, 0.9 * mul, 0.35 * mul, 0.18)
        love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 12, 12)
        love.graphics.setColor(0.25 * mul, 0.9 * mul, 0.35 * mul, 0.85)
        love.graphics.rectangle("line", b.x, b.y, b.w, b.h, 12, 12)
        love.graphics.setColor(1, 1, 1, 0.95)
        love.graphics.setFont(love.graphics.newFont(18))
        love.graphics.printf("MULAI PERBAIKAN", b.x, b.y + 18, b.w, "center")

        love.graphics.setColor(0.7, 0.85, 1, 0.9)
        love.graphics.setFont(love.graphics.newFont(13))
        love.graphics.printf("Klik tombol untuk menjawab pertanyaan sebelum Stage 2.", 0, 500, 1024, "center")
        return
    end

    if stage == "question" then
        ReflexUI.draw(ReflexGame)
        love.graphics.setColor(0, 0, 0, 0.82)
        love.graphics.rectangle("fill", 0, 0, 1024, 640)

        love.graphics.setColor(1, 0.8, 0.2, 0.95)
        love.graphics.setFont(love.graphics.newFont(34))
        love.graphics.printf("SESI PERTANYAAN", 0, 100, 1024, "center")

        if question.current then
            love.graphics.setColor(0.9, 0.95, 1, 0.95)
            love.graphics.setFont(love.graphics.newFont(20))
            love.graphics.printf(question.current.prompt, 130, 180, 760, "left")

            for i, choice in ipairs(question.current.choices) do
                local x, y, w, h = 180, 260 + (i - 1) * 80, 660, 56
                local hovered = question.hover == i
                love.graphics.setColor(0.15, 0.35, 0.7, hovered and 0.26 or 0.16)
                love.graphics.rectangle("fill", x, y, w, h, 14, 14)
                love.graphics.setColor(0.45, 0.75, 1, hovered and 0.95 or 0.8)
                love.graphics.rectangle("line", x, y, w, h, 14, 14)
                love.graphics.setColor(1, 1, 1, 0.95)
                love.graphics.setFont(love.graphics.newFont(18))
                love.graphics.printf(("(%d) %s"):format(i, choice), x + 22, y + 16, w - 44, "left")
            end

            love.graphics.setFont(love.graphics.newFont(14))
            love.graphics.setColor(0.7, 0.85, 1, 0.9)
            love.graphics.printf("Klik jawaban atau tekan 1-4. Tekan ESC untuk kembali.", 0, 540, 1024, "center")

            if question.feedback ~= "" then
                love.graphics.setColor(1, 0.6, 0.6, 0.95)
                love.graphics.setFont(love.graphics.newFont(16))
                love.graphics.printf(question.feedback, 0, 500, 1024, "center")
            end
        end
        return
    end

    GearStage.draw()
    
    -- Display player name continuously
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.setFont(love.graphics.newFont(16))
    love.graphics.printf("Masitoh Intan Baiduri Panjaitan 202415035", 0, 10, 1024, "center")
end

function love.keypressed(key)
    if stage == "reflex" then
        ReflexGame.keypressed(key)
    elseif stage == "pregear" then
        if key == "escape" then
            love.event.quit()
        end
    elseif stage == "question" then
        if key == "escape" then
            stage = "pregear"
            return
        end
        local choiceIndex = tonumber(key)
        if choiceIndex and question.current and choiceIndex >= 1 and choiceIndex <= #question.current.choices then
            answerQuestion(choiceIndex)
        end
    else
        GearStage.keypressed(key)
    end
end

function love.mousepressed(x, y, button)
    if stage == "reflex" then
        ReflexUI.mousepressed(ReflexGame, x, y, button)
    elseif stage == "pregear" then
        if button ~= 1 then return end
        local b = pregear.btn
        if x >= b.x and x <= b.x + b.w and y >= b.y and y <= b.y + b.h then
            stage = "question"
            chooseQuestion()
        end
    elseif stage == "question" then
        if button ~= 1 then return end
        if question.current then
            for i = 1, #question.current.choices do
                local bx, by, bw, bh = 180, 260 + (i - 1) * 80, 660, 56
                if x >= bx and x <= bx + bw and y >= by and y <= by + bh then
                    answerQuestion(i)
                    return
                end
            end
        end
    else
        GearStage.mousepressed(x, y, button)
    end
end