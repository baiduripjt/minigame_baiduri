-- UI for gear puzzle stage
---@diagnostic disable: undefined-global

local UI = {}

local function drawBadge(x, y, w, h)
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", x, y, w, h, 12, 12)
    love.graphics.setColor(0.35, 0.65, 1, 0.35)
    love.graphics.rectangle("line", x, y, w, h, 12, 12)
end

local function drawButton(x, y, w, h, label, hovered, accent)
    local r, g, b = accent[1], accent[2], accent[3]
    local mul = hovered and 1.12 or 1.0
    love.graphics.setColor(r * 0.2 * mul, g * 0.2 * mul, b * 0.2 * mul, 0.9)
    love.graphics.rectangle("fill", x, y, w, h, 12, 12)
    love.graphics.setColor(r * mul, g * mul, b * mul, 0.75)
    love.graphics.rectangle("line", x, y, w, h, 12, 12)
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.setFont(UI._fontBtn or love.graphics.getFont())
    love.graphics.printf(label, x, y + math.floor(h / 2) - 10, w, "center")
end

function UI.draw(game)
    drawBadge(24, 18, 976, 88)
    love.graphics.setColor(1, 1, 1, 0.95)
    love.graphics.setFont(game.fontMedium)
    love.graphics.print(("STAGE 2: Puzzle Mekanik – Roda Gigi (Level %d/%d)"):format(game.levelIndex or 1, game.maxLevels or 3), 44, 34)

    love.graphics.setFont(game.fontSmall)
    love.graphics.setColor(0.75, 0.85, 1, 0.9)
    love.graphics.print("Klik cell untuk pilih. SPACE=place gear | DELETE=hapus | R=rotate gear (visual) | ESC=keluar", 44, 62)
    love.graphics.print("Tujuan: hubungkan gear SOURCE (biru) ke TARGET (kuning) sampai target ikut berputar.", 44, 80)
    love.graphics.print("Edukasi: gir dipasang untuk meneruskan putaran dari sumber ke target sehingga mesin kembali bekerja.", 44, 98)

    if game.levelComplete then
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", 0, 0, 1024, 640)
        love.graphics.setColor(0.2, 0.9, 0.35, 0.95)
        love.graphics.setFont(game.fontTitle)
        love.graphics.printf("LEVEL COMPLETE", 0, 240, 1024, "center")
        love.graphics.setColor(0.85, 0.95, 1, 0.95)
        love.graphics.setFont(game.fontMedium)
        if (game.levelIndex or 1) < (game.maxLevels or 3) then
            love.graphics.printf("Tekan ENTER / SPACE untuk lanjut ke level berikutnya.", 0, 310, 1024, "center")
        else
            love.graphics.printf("Tekan ENTER / SPACE untuk menyelesaikan perbaikan.", 0, 310, 1024, "center")
        end
    end

    if game.allComplete then
        love.graphics.setColor(0, 0, 0, 0.78)
        love.graphics.rectangle("fill", 0, 0, 1024, 640)
        love.graphics.setColor(0.2, 0.9, 0.35, 0.95)
        love.graphics.setFont(game.fontTitle)
        love.graphics.printf("MESIN TELAH DIPERBAIKI", 0, 230, 1024, "center")
        love.graphics.setColor(0.85, 0.95, 1, 0.95)
        love.graphics.setFont(game.fontMedium)
        love.graphics.printf("Rangkaian roda gigi sudah terhubung dan semua sistem kembali berputar normal.", 0, 295, 1024, "center")
        love.graphics.setFont(game.fontSmall)
        love.graphics.setColor(0.7, 0.85, 1, 0.95)
        love.graphics.printf("Tekan ENTER untuk kembali ke menu Stage 1.", 0, 340, 1024, "center")
    end
end

function UI.drawSelection(grid, sel)
    if not sel then return end
    local x = grid.ox + (sel.cx - 1) * grid.cell
    local y = grid.oy + (sel.cy - 1) * grid.cell
    love.graphics.setColor(1, 1, 1, 0.18)
    love.graphics.rectangle("fill", x, y, grid.cell, grid.cell)
    love.graphics.setColor(1, 1, 1, 0.35)
    love.graphics.rectangle("line", x, y, grid.cell, grid.cell)
end

return UI

