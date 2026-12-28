-- Gear object + connection/rotation helpers
---@diagnostic disable: undefined-global

local Gear = {}
Gear.__index = Gear

function Gear.new(opts)
    return setmetatable({
        cx = opts.cx,
        cy = opts.cy,
        x = opts.x,
        y = opts.y,
        r = opts.r,
        angle = 0,
        connected = false,
        dir = 0,       -- -1 / +1
        speed = 0,     -- rad/s
        isSource = opts.isSource or false,
        isTarget = opts.isTarget or false,
    }, Gear)
end

function Gear.update(self, dt)
    if self.connected and self.dir ~= 0 then
        self.angle = self.angle + self.speed * self.dir * dt
    end
end

function Gear.draw(self)
    local okCol = { 0.2, 0.85, 0.35 }
    local badCol = { 1.0, 0.25, 0.2 }
    local srcCol = { 0.25, 0.7, 1.0 }
    local tgtCol = { 1.0, 0.85, 0.2 }

    local c = self.connected and okCol or badCol
    if self.isSource then c = srcCol end
    if self.isTarget then c = tgtCol end

    -- shadow
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.circle("fill", self.x + 4, self.y + 4, self.r * 0.92)

    -- draw gear with visible teeth
    love.graphics.push()
    love.graphics.translate(self.x, self.y)
    love.graphics.rotate(self.angle)

    local rOuter = self.r * 0.92
    local rInner = self.r * 0.70
    local teeth = 14
    local toothW = self.r * 0.22
    local toothH = self.r * 0.22

    -- body
    love.graphics.setColor(c[1] * 0.25, c[2] * 0.25, c[3] * 0.25, 0.9)
    love.graphics.circle("fill", 0, 0, rOuter)
    love.graphics.setColor(c[1], c[2], c[3], 0.85)
    love.graphics.circle("line", 0, 0, rOuter)

    -- teeth (small rectangles around rim)
    for i = 1, teeth do
        local a = (i / teeth) * (math.pi * 2)
        local tx = math.cos(a) * rOuter
        local ty = math.sin(a) * rOuter
        love.graphics.push()
        love.graphics.translate(tx, ty)
        love.graphics.rotate(a)
        love.graphics.setColor(c[1], c[2], c[3], 0.55)
        love.graphics.rectangle("fill", -toothW / 2, -toothH, toothW, toothH, 3, 3)
        love.graphics.pop()
    end

    -- inner ring + spokes
    love.graphics.setColor(0, 0, 0, 0.22)
    love.graphics.circle("fill", 0, 0, rInner)
    love.graphics.setColor(c[1], c[2], c[3], 0.25)
    love.graphics.circle("line", 0, 0, rInner)

    local spokes = 6
    for i = 1, spokes do
        local a = (i / spokes) * (math.pi * 2)
        local x1 = math.cos(a) * (rInner * 0.15)
        local y1 = math.sin(a) * (rInner * 0.15)
        local x2 = math.cos(a) * (rInner * 0.95)
        local y2 = math.sin(a) * (rInner * 0.95)
        love.graphics.setColor(1, 1, 1, 0.08)
        love.graphics.setLineWidth(3)
        love.graphics.line(x1, y1, x2, y2)
    end
    love.graphics.setLineWidth(1)

    -- center hub
    love.graphics.setColor(c[1], c[2], c[3], 0.85)
    love.graphics.circle("fill", 0, 0, self.r * 0.12)
    love.graphics.setColor(1, 1, 1, 0.15)
    love.graphics.circle("line", 0, 0, self.r * 0.12)

    love.graphics.pop()
end

function Gear.touches(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dist = math.sqrt(dx * dx + dy * dy)
    -- small tolerance so grid-adjacent gears connect smoothly
    return dist <= (a.r + b.r + 2)
end

return Gear

