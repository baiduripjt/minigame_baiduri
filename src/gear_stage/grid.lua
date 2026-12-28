-- Grid system (5x5) for gear puzzle
---@diagnostic disable: undefined-global

local Grid = {}
Grid.__index = Grid

function Grid.new(opts)
    local self = setmetatable({}, Grid)
    self.cols = (opts and opts.cols) or 5
    self.rows = (opts and opts.rows) or 5
    self.cell = (opts and opts.cell) or 96
    self.ox = (opts and opts.ox) or 110
    self.oy = (opts and opts.oy) or 120
    return self
end

function Grid.cellCenter(self, cx, cy)
    local x = self.ox + (cx - 0.5) * self.cell
    local y = self.oy + (cy - 0.5) * self.cell
    return x, y
end

function Grid.screenToCell(self, x, y)
    local gx = x - self.ox
    local gy = y - self.oy
    if gx < 0 or gy < 0 then return nil end
    local cx = math.floor(gx / self.cell) + 1
    local cy = math.floor(gy / self.cell) + 1
    if cx < 1 or cx > self.cols or cy < 1 or cy > self.rows then
        return nil
    end
    return cx, cy
end

function Grid.draw(self)
    love.graphics.setColor(1, 1, 1, 0.12)
    for x = 0, self.cols do
        love.graphics.line(self.ox + x * self.cell, self.oy, self.ox + x * self.cell, self.oy + self.rows * self.cell)
    end
    for y = 0, self.rows do
        love.graphics.line(self.ox, self.oy + y * self.cell, self.ox + self.cols * self.cell, self.oy + y * self.cell)
    end
end

return Grid

