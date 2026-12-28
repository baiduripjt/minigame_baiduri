-- Systems: boiler, turbin, generator, water
---@diagnostic disable: undefined-global

local Systems = {}
Systems.__index = Systems

local EDU_LINES = {
    "Stasiun Kamar Mesin: Operator biasanya memantau tekanan uap, getaran turbin, dan indikator generator secara berkala.",
    "Boiler: Safety valve melindungi boiler dari over-pressure dengan membuang uap saat tekanan melewati set point.",
    "Boiler: Blowdown dilakukan untuk mengurangi TDS/kerak, menjaga efisiensi perpindahan panas pipa boiler.",
    "Boiler: Air umpan (feed water) idealnya sudah di-treatment agar tidak menimbulkan scaling dan korosi.",
    "Water Feed: Deaerator membantu mengurangi oksigen terlarut untuk mencegah korosi pada pipa dan drum boiler.",
    "Water Feed: Pompa BFW harus mampu mengatasi tekanan kerja boiler agar air bisa masuk ke sistem.",
    "Turbin: Pelumasan bearing penting. Kekurangan oli bisa membuat turbin cepat panas dan aus.",
    "Turbin: Getaran (vibration) tinggi bisa jadi tanda misalignment, imbalance, atau masalah bearing.",
    "Generator: Daya listrik stabil butuh putaran dan beban yang stabil; gangguan bisa memicu trip proteksi.",
    "Generator: Frekuensi (Hz) berkaitan langsung dengan kecepatan putar generator pada sistem sinkron.",
    "Panel/MCC: Proteksi overload dan MCB mencegah motor terbakar saat arus berlebih atau short.",
    "Siklus Uap: Uap menggerakkan turbin → listrik di generator → pabrik berjalan; gangguan satu titik bisa stop produksi.",
    "K3: Area kamar mesin bising dan panas—alat pelindung diri seperti earplug dan helm sangat penting.",
    "Biomassa PKS: Serabut (fiber) dan cangkang (shell) sering dipakai sebagai bahan bakar boiler, mengurangi limbah.",
}

local SYSTEM_DEFS = {
    { id = "boiler",    name = "Boiler",    key = "B", edu = "Boiler menghasilkan uap. Di dunia nyata ada safety valve untuk buang tekanan berlebih." },
    { id = "turbin",    name = "Turbin",    key = "T", edu = "Turbin mengubah energi uap menjadi putaran. RPM tinggi bisa merusak bearing dan sudu." },
    { id = "generator", name = "Generator", key = "G", edu = "Generator mengubah putaran menjadi listrik. Tegangan/frekuensi butuh kestabilan putaran." },
    { id = "water",     name = "Water Feed",key = "W", edu = "Air umpan penting untuk menjaga pipa boiler tidak overheat. Kekurangan air = risiko kerusakan." },
}

function Systems.new()
    local self = setmetatable({
        items = {},
        lastErrorId = nil,
        _eduIdx = 1,
    }, Systems)

    for _, d in ipairs(SYSTEM_DEFS) do
        self.items[d.id] = {
            id = d.id,
            name = d.name,
            key = d.key,
            edu = d.edu,
            status = "ok", -- ok | error
            timer = 0,
        }
    end

    return self
end

function Systems.get(self, id)
    return self.items[id]
end

function Systems.hasAnyError(self)
    for _, s in pairs(self.items) do
        if s.status == "error" then return true end
    end
    return false
end

function Systems.getActiveError(self)
    for _, s in pairs(self.items) do
        if s.status == "error" then return s end
    end
    return nil
end

function Systems.getExpiredError(self)
    for _, s in pairs(self.items) do
        if s.status == "error" and s.timer <= 0 then
            return s.id
        end
    end
    return nil
end

function Systems.update(self, dt)
    for _, s in pairs(self.items) do
        if s.status == "error" then
            s.timer = s.timer - dt
        end
    end
end

function Systems.triggerError(self, id, fixTime)
    local s = self.items[id]
    if not s then return end
    s.status = "error"
    s.timer = fixTime
    self.lastErrorId = id
end

function Systems.triggerRandomError(self, fixTime)
    -- choose a system that isn't already error
    local candidates = {}
    for _, d in ipairs(SYSTEM_DEFS) do
        local s = self.items[d.id]
        if s.status ~= "error" then
            table.insert(candidates, d.id)
        end
    end
    if #candidates == 0 then return end

    -- try to avoid repeating the same id back-to-back
    local pick = candidates[math.random(#candidates)]
    if #candidates > 1 and pick == self.lastErrorId then
        pick = candidates[(math.random(#candidates - 1) % #candidates) + 1]
    end

    Systems.triggerError(self, pick, fixTime)
end

function Systems.fix(self, id)
    local s = self.items[id]
    if not s then return end
    s.status = "ok"
    s.timer = 0
end

function Systems.getEducationLine(self)
    -- rotate: show error-related tip sometimes, otherwise cycle station tips
    self._eduIdx = (self._eduIdx % #EDU_LINES) + 1
    local base = EDU_LINES[self._eduIdx]

    if self.lastErrorId and self.items[self.lastErrorId] then
        -- 1/3 chance show system-specific line to match current "station"
        if math.random(1, 3) == 1 then
            base = self.items[self.lastErrorId].edu
        end
    end

    return "Info Stasiun: " .. base
end

return Systems

