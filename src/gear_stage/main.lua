-- Stage 2: Gear puzzle (module style)
---@diagnostic disable: undefined-global

local Grid = require("src.gear_stage.grid")
local Gear = require("src.gear_stage.gear")
local UI = require("src.gear_stage.ui")

local Stage = {
    grid = nil,
    gears = nil, -- map "cx,cy" -> Gear
    selected = nil,
    levelComplete = false,
    allComplete = false,
    levelIndex = 1,
    maxLevels = 3,
    blocked = nil, -- map "cx,cy" -> true

    questionActive = false,
    currentQuestion = nil,
    questionFeedback = "",
    questionHover = nil,

    fontSmall = nil,
    fontMedium = nil,
    fontTitle = nil,
}

local QUESTIONS = {
    {
        prompt = "Apa fungsi utama roda gigi dalam mekanik PKS?",
        choices = { "Meneruskan putaran", "Menghasilkan energi listrik", "Mendinginkan mesin", "Mengukur tekanan" },
        answer = 1,
    },
    {
        prompt = "Kenapa jalur gear harus terhubung dari source ke target?",
        choices = { "Agar tenaga bisa sampai", "Agar warna sama", "Agar mesin berhenti", "Agar tidak berputar" },
        answer = 1,
    },
    {
        prompt = "Apa yang terjadi jika ada celah pada jalur roda gigi?",
        choices = { "Target tidak berputar", "Motor jadi lebih cepat", "Suara mesin lebih pelan", "Gear otomatis menyesuaikan" },
        answer = 1,
    },
}

local function key(cx, cy)
    return tostring(cx) .. "," .. tostring(cy)
end

local function eachGear(stage, fn)
    for _, g in pairs(stage.gears) do fn(g) end
end

local function clearConnections(stage)
    eachGear(stage, function(g)
        g.connected = false
        g.dir = 0
        g.speed = 0
    end)
end

local function rebuildConnections(stage)
    clearConnections(stage)

    -- find source
    local source = nil
    for _, g in pairs(stage.gears) do
        if g.isSource then source = g break end
    end
    if not source then return end

    source.connected = true
    source.dir = 1
    source.speed = 1.6

    -- BFS propagation
    local q = { source }
    local qi = 1
    while qi <= #q do
        local cur = q[qi]
        qi = qi + 1
        for _, n in pairs(stage.gears) do
            if n ~= cur and (not n.connected) and Gear.touches(cur, n) then
                n.connected = true
                n.dir = -cur.dir
                n.speed = cur.speed -- same speed for simplicity
                table.insert(q, n)
            end
        end
    end
end

local function isTargetConnected(stage)
    for _, g in pairs(stage.gears) do
        if g.isTarget then
            return g.connected
        end
    end
    return false
end

local LEVELS = {
    -- level 1: straight line
    {
        source = { 1, 3 },
        target = { 5, 3 },
        blocked = {},
    },
    -- level 2: force a turn (blocked middle row)
    {
        source = { 1, 2 },
        target = { 5, 4 },
        blocked = {
            { 2, 3 }, { 3, 3 }, { 4, 3 }, -- block straight path
        },
    },
    -- level 3: more obstacles, longer route
    {
        source = { 1, 1 },
        target = { 5, 5 },
        blocked = {
            { 2, 2 }, { 3, 2 }, { 4, 2 },
            { 2, 4 }, { 3, 4 }, { 4, 4 },
            { 3, 3 },
        },
    },
}

function Stage.loadLevel(levelIdx)
    Stage.levelIndex = levelIdx
    Stage.levelComplete = false
    Stage.allComplete = false
    Stage.gears = {}
    Stage.blocked = {}
    Stage.questionActive = false
    Stage.currentQuestion = nil
    Stage.questionFeedback = ""
    Stage.questionHover = nil

    local L = LEVELS[levelIdx]
    for _, b in ipairs(L.blocked) do
        Stage.blocked[key(b[1], b[2])] = true
    end

    local sx, sy = L.source[1], L.source[2]
    local tx, ty = L.target[1], L.target[2]

    local r = Stage.grid.cell * 0.50
    local x1, y1 = Stage.grid:cellCenter(sx, sy)
    local x2, y2 = Stage.grid:cellCenter(tx, ty)

    Stage.gears[key(sx, sy)] = Gear.new({ cx = sx, cy = sy, x = x1, y = y1, r = r, isSource = true })
    Stage.gears[key(tx, ty)] = Gear.new({ cx = tx, cy = ty, x = x2, y = y2, r = r, isTarget = true })

    -- place selection on first empty-ish cell
    Stage.selected = { cx = 3, cy = 3 }
    if Stage.blocked[key(Stage.selected.cx, Stage.selected.cy)] then
        Stage.selected = { cx = 3, cy = 1 }
    end

    rebuildConnections(Stage)
    Stage.questionActive = true
    Stage.currentQuestion = QUESTIONS[levelIdx]
end

function Stage.init(opts)
    Stage.fontSmall = opts and opts.fontSmall or love.graphics.newFont(13)
    Stage.fontMedium = opts and opts.fontMedium or love.graphics.newFont(18)
    Stage.fontTitle = opts and opts.fontTitle or love.graphics.newFont(34)

    Stage.grid = Grid.new({ cols = 5, rows = 5, cell = 96, ox = 110, oy = 140 })
    Stage.maxLevels = 3
    Stage.loadLevel(1)
end

function Stage.update(dt)
    if Stage.questionActive or Stage.levelComplete or Stage.allComplete then return end

    rebuildConnections(Stage)
    eachGear(Stage, function(g) g:update(dt) end)

    if isTargetConnected(Stage) then
        Stage.levelComplete = true
    end
end

function Stage.draw()
    -- background
    love.graphics.setColor(0.06, 0.09, 0.14)
    love.graphics.rectangle("fill", 0, 0, 1024, 640)

    -- grid
    Stage.grid:draw()

    -- blocked cells
    if Stage.blocked then
        for k, _ in pairs(Stage.blocked) do
            local cx, cy = k:match("^(%d+),(%d+)$")
            cx, cy = tonumber(cx), tonumber(cy)
            local x = Stage.grid.ox + (cx - 1) * Stage.grid.cell
            local y = Stage.grid.oy + (cy - 1) * Stage.grid.cell
            love.graphics.setColor(0.8, 0.25, 0.2, 0.12)
            love.graphics.rectangle("fill", x, y, Stage.grid.cell, Stage.grid.cell)
            love.graphics.setColor(1, 0.3, 0.2, 0.22)
            love.graphics.rectangle("line", x, y, Stage.grid.cell, Stage.grid.cell)
        end
    end

    -- selection
    UI.drawSelection(Stage.grid, Stage.selected)

    -- gears
    eachGear(Stage, function(g) g:draw() end)

    -- ui overlay
    UI.draw(Stage)

    if Stage.questionActive and Stage.currentQuestion then
        local mx, my = love.mouse.getPosition()
        Stage.questionHover = nil
        for i = 1, #Stage.currentQuestion.choices do
            local x, y, w, h = 180, 260 + (i - 1) * 80, 660, 56
            if mx >= x and mx <= x + w and my >= y and my <= y + h then
                Stage.questionHover = i
                break
            end
        end

        love.graphics.setColor(0, 0, 0, 0.85)
        love.graphics.rectangle("fill", 0, 0, 1024, 640)
        love.graphics.setColor(1, 0.85, 0.3, 0.95)
        love.graphics.setFont(Stage.fontTitle)
        love.graphics.printf("PERTANYAAN LEVEL " .. (Stage.levelIndex or 1), 0, 90, 1024, "center")
        love.graphics.setFont(Stage.fontMedium)
        love.graphics.setColor(0.94, 0.96, 1, 0.95)
        love.graphics.printf(Stage.currentQuestion.prompt, 140, 180, 760, "left")

        for i, choice in ipairs(Stage.currentQuestion.choices) do
            local x, y, w, h = 180, 260 + (i - 1) * 80, 660, 56
            local hovered = Stage.questionHover == i
            love.graphics.setColor(0.15, 0.35, 0.7, hovered and 0.26 or 0.14)
            love.graphics.rectangle("fill", x, y, w, h, 14, 14)
            love.graphics.setColor(0.45, 0.75, 1, hovered and 0.95 or 0.8)
            love.graphics.rectangle("line", x, y, w, h, 14, 14)
            love.graphics.setColor(1, 1, 1, 0.95)
            love.graphics.setFont(Stage.fontMedium)
            love.graphics.printf(("(%d) %s"):format(i, choice), x + 24, y + 18, w - 48, "left")
        end

        love.graphics.setFont(Stage.fontSmall)
        love.graphics.setColor(0.7, 0.85, 1, 0.9)
        love.graphics.printf("Pilih jawaban dengan klik atau tekan 1-4. Jawaban benar membuka level.", 0, 540, 1024, "center")
        if Stage.questionFeedback ~= "" then
            love.graphics.setColor(1, 0.6, 0.6, 0.95)
            love.graphics.setFont(Stage.fontMedium)
            love.graphics.printf(Stage.questionFeedback, 0, 500, 1024, "center")
        end
    end
end

function Stage.submitQuestion(choiceIndex)
    if not Stage.currentQuestion then return end
    if choiceIndex == Stage.currentQuestion.answer then
        Stage.questionActive = false
        Stage.questionFeedback = ""
    else
        Stage.questionFeedback = "Jawaban salah. Coba lagi."
    end
end

function Stage.mousepressed(x, y, button)
    if Stage.questionActive then
        if button ~= 1 or not Stage.currentQuestion then return end
        for i = 1, #Stage.currentQuestion.choices do
            local bx, by, bw, bh = 180, 260 + (i - 1) * 80, 660, 56
            if x >= bx and x <= bx + bw and y >= by and y <= by + bh then
                Stage.submitQuestion(i)
                return
            end
        end
        return
    end

    if button ~= 1 or Stage.levelComplete or Stage.allComplete then return end
    local cx, cy = Stage.grid:screenToCell(x, y)
    if not cx then return end
    Stage.selected = { cx = cx, cy = cy }
end

function Stage.keypressed(keyName)
    if Stage.questionActive then
        if keyName == "escape" then
            return
        end
        local choiceIndex = tonumber(keyName)
        if choiceIndex and Stage.currentQuestion and choiceIndex >= 1 and choiceIndex <= #Stage.currentQuestion.choices then
            Stage.submitQuestion(choiceIndex)
        end
        return
    end

    if keyName == "escape" then
        love.event.quit()
        return
    end

    if Stage.allComplete then
        if keyName == "return" then
            -- signal back to caller
            Stage._requestBackToStage1 = true
        end
        return
    end

    if Stage.levelComplete then
        if keyName == "return" or keyName == "space" then
            if Stage.levelIndex < Stage.maxLevels then
                Stage.loadLevel(Stage.levelIndex + 1)
            else
                Stage.levelComplete = false
                Stage.allComplete = true
            end
        end
        return
    end

    if not Stage.selected then return end
    local cx, cy = Stage.selected.cx, Stage.selected.cy
    local k = key(cx, cy)

    if Stage.blocked and Stage.blocked[k] then
        return
    end

    if keyName == "delete" or keyName == "backspace" then
        local g = Stage.gears[k]
        if g and (not g.isSource) and (not g.isTarget) then
            Stage.gears[k] = nil
        end
        return
    end

    if keyName == "space" then
        if not Stage.gears[k] then
            local x, y = Stage.grid:cellCenter(cx, cy)
            local r = Stage.grid.cell * 0.50
            Stage.gears[k] = Gear.new({ cx = cx, cy = cy, x = x, y = y, r = r })
        end
        return
    end

    if keyName == "r" then
        local g = Stage.gears[k]
        if g then
            g.angle = g.angle + math.pi / 8
        end
        return
    end
end

function Stage.consumeBackToStage1Request()
    if Stage._requestBackToStage1 then
        Stage._requestBackToStage1 = false
        return true
    end
    return false
end

return Stage

