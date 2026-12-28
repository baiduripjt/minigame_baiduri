-- Time Attack / Reflex: Operator Kamar Mesin PKS
---@diagnostic disable: undefined-global

local Systems = require("src.systems")

local Game = {
    state = "menu", -- menu | tutorial | playing | gameover
    score = 0,
    timeAlive = 0,
    gameOverReason = "",

    -- difficulty
    spawnInterval = 2.4,
    spawnIntervalMin = 0.75,
    spawnTimer = 0,
    fixTime = 3.0,
    fixTimeMin = 1.2,
    difficultyT = 0,
}

function Game.init()
    Game.resetToMenu()
end

function Game.resetToMenu()
    Game.state = "menu"
    Game.score = 0
    Game.timeAlive = 0
    Game.gameOverReason = ""
    Game.spawnInterval = 2.4
    Game.spawnTimer = 0
    Game.fixTime = 3.0
    Game.difficultyT = 0
    Game.systems = Systems.new()
end

function Game.start()
    Game.state = "playing"
    Game.score = 0
    Game.timeAlive = 0
    Game.gameOverReason = ""
    Game.spawnTimer = 0
    Game.difficultyT = 0
    Game.spawnInterval = 2.4
    Game.fixTime = 3.0
    Game.systems = Systems.new()
end

function Game.showTutorial()
    Game.state = "tutorial"
end

function Game.gameOver(reason)
    if Game.state == "gameover" then return end
    Game.state = "gameover"
    Game.gameOverReason = reason or "Kamu gagal merespon kerusakan."
end

function Game.update(dt)
    if Game.state ~= "playing" then
        return
    end

    Game.timeAlive = Game.timeAlive + dt
    Game.score = Game.score + dt * 2 -- score bertambah seiring waktu

    -- difficulty scaling
    Game.difficultyT = Game.difficultyT + dt
    local k = math.min(1, Game.difficultyT / 60) -- 0..1 in 60s
    Game.spawnInterval = Game.spawnIntervalMin + (2.4 - Game.spawnIntervalMin) * (1 - k)
    Game.fixTime = Game.fixTimeMin + (3.0 - Game.fixTimeMin) * (1 - k)

    -- update active error timer, check timeout
    Systems.update(Game.systems, dt)
    local expiredId = Systems.getExpiredError(Game.systems)
    if expiredId then
        local sys = Systems.get(Game.systems, expiredId)
        Game.gameOver(("Terlambat! %s tidak diperbaiki tepat waktu."):format(sys.name))
        return
    end

    -- spawn random error if none active
    Game.spawnTimer = Game.spawnTimer + dt
    if Game.spawnTimer >= Game.spawnInterval then
        Game.spawnTimer = 0
        if not Systems.hasAnyError(Game.systems) then
            Systems.triggerRandomError(Game.systems, Game.fixTime)
        end
    end
end

local KEY_TO_SYSTEM = {
    b = "boiler",
    t = "turbin",
    g = "generator",
    w = "water",
}

function Game.keypressed(key)
    if key == "escape" then
        love.event.quit()
        return
    end

    if Game.state == "menu" then
        if key == "return" or key == "space" then
            Game.start()
        elseif key == "h" then
            Game.showTutorial()
        end
        return
    end

    if Game.state == "tutorial" then
        if key == "escape" or key == "backspace" or key == "return" then
            Game.resetToMenu()
        elseif key == "space" then
            Game.start()
        end
        return
    end

    if Game.state == "gameover" then
        if key == "r" or key == "return" or key == "space" then
            Game.start()
        elseif key == "m" then
            Game.resetToMenu()
        end
        return
    end

    -- playing: reflex repair
    local target = KEY_TO_SYSTEM[key]
    if not target then
        return
    end

    local activeError = Systems.getActiveError(Game.systems)
    if not activeError then
        Game.gameOver("Salah tombol! Tidak ada sistem yang error saat itu.")
        return
    end

    if activeError.id ~= target then
        Game.gameOver(("Salah tombol! Yang error: %s, kamu menekan: %s."):format(activeError.name, KEY_TO_SYSTEM[key] or key))
        return
    end

    Systems.fix(Game.systems, target)
    Game.score = Game.score + 50
end

return Game