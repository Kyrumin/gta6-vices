--!strict
-- VICES: works out what the player is consuming from the game's own item
-- interaction steps (TASK::GET_ITEM_INTERACTION_STATE) and the prop in hand.
--
-- Recorded on build 1.0.2.1 with larp-more-better 0.8.1 (see docs/signals.md).
-- Each step hash belongs to one kind of item. A drag is the small health cost
-- the game itself takes for each drag, counted only while a smoking step is
-- active, so falls, fights or car crashes are never read as smoking. The
-- medical vape costs no health, so its drags are counted by time in the drag step.

local Game = require("vices_game")

local M = {}

export type Kind = "cigarette" | "cigar" | "vape" | "medvape" | "joint" | "alcohol" | "cocaine" | "bag"

export type Event = {
    type: string, -- "start" | "drag" | "sip" | "dose" | "finish"
    kind: Kind,
    cost: number?, -- drag: health the game took
    drags: number?, -- finish: drags counted in the session
}

-- Step hash (32-bit) -> kind, and whether the step is a drag / sip / dose.
local STEP: { [number]: { kind: Kind, role: string? } } = {
    -- cigarette, on foot
    [0x05E8DD9C] = { kind = "cigarette" }, -- take out and light (variant A)
    [0x268B2F28] = { kind = "cigarette" }, -- take out (variant B)
    [0xD4D97A6B] = { kind = "cigarette" }, -- light (variant B)
    [0x53E02192] = { kind = "cigarette" },
    [0xDAB19AE6] = { kind = "cigarette" }, -- hold
    [0x2FEA41C9] = { kind = "cigarette", role = "drag" },
    [0x32DDB5C4] = { kind = "cigarette" },
    [0x1AC829B7] = { kind = "cigarette" },
    [0x7676FC17] = { kind = "cigarette", role = "drag" },
    [0xF9D1E8D1] = { kind = "cigarette", role = "end" }, -- flick away
    -- cigarette, in a vehicle
    [0xDCF98940] = { kind = "cigarette" },
    [0x4CD59202] = { kind = "cigarette", role = "drag" },
    [0x239C3FEB] = { kind = "cigarette" },
    [0x3426D188] = { kind = "cigarette" },
    [0x63B3BFBE] = { kind = "cigarette", role = "drag" },
    [0x3FBC77D0] = { kind = "cigarette", role = "drag" },
    -- cigar
    [0x5C0FD34C] = { kind = "cigar" },
    [0x14FA30D8] = { kind = "cigar", role = "drag" },
    [0x64243385] = { kind = "cigar", role = "end" },
    -- vape (both vapes share the steps; the prop tells them apart)
    [0xAAAC0854] = { kind = "vape" },
    [0xDA31FED8] = { kind = "vape", role = "drag" },
    [0xC52A996F] = { kind = "vape" },
    [0x06B46536] = { kind = "vape" },
    [0x1B4BF15C] = { kind = "vape", role = "end" },
    -- joint
    [0x0EE3098C] = { kind = "joint", role = "drag" },
    [0x1AF21F22] = { kind = "joint", role = "drag" },
    [0x79EEBF15] = { kind = "joint", role = "end" },
    -- alcohol (beer)
    [0x65D42F41] = { kind = "alcohol", role = "sip" },
    [0x950ADFC2] = { kind = "alcohol" },
    [0xAF7B8928] = { kind = "alcohol" },
    [0xFD13717E] = { kind = "alcohol" },
    [0x2FA17BBC] = { kind = "alcohol" },
    [0x1B402DD7] = { kind = "alcohol" },
    [0xB28E0759] = { kind = "alcohol" },
    [0x53A9649D] = { kind = "alcohol", role = "end" },
    -- drug bag (opening it is not a dose)
    [0x5B1EC812] = { kind = "bag" },
    [0x0A1CC3DE] = { kind = "bag" },
    -- cocaine
    [0x14E9486F] = { kind = "cocaine", role = "dose" },
}

-- Props whose model decides the kind when steps are shared, keyed by the
-- 64-bit model hash as 16 upper-case hex digits (see Game.hex64).
local PROP_KIND: { [string]: Kind } = {
    ["53442208CADE38BC"] = "cigarette",
    ["C3FD797A0FA6A16C"] = "cigar",
    ["062C98419A15F437"] = "vape",
    ["6CE1C77FC589BB0A"] = "medvape",
    ["954972CC61470DE4"] = "joint",
    ["13079B41246AD0F4"] = "cocaine",
}

local MEDVAPE_DRAG_MS = 1040 -- drag cadence measured on the medical vape
-- drag cadence while the drag button is held, measured in game (ms)
local DRAG_MS: { [string]: number } = { cigarette = 750, cigar = 540, vape = 1040, joint = 800 }
local LOW_HP = 6

local S = {
    step = 0,
    stepSince = 0,
    lastHp = nil :: number?,
    kind = nil :: Kind?,
    drags = 0,
    sipStep = false,
    doseStep = false,
    dragTimer = 0,
    unknownLogged = {} :: { [number]: boolean },
}

local function propKind(ped: any): Kind?
    for i = 0, 1 do
        local prop = Game.call("ITEM_PROP", ped, i)
        if Game.valid(prop) then
            local model = Game.hex64(Game.call("MODEL", prop))
            if model ~= "" then
                local k = PROP_KIND[model]
                if k then
                    return k
                end
            end
        end
    end
    return nil
end

-- Call once per tick. Returns the events seen this tick.
function M.step(ped: any, nowMs: number): { Event }
    local out: { Event } = {}
    local raw = Game.call("ITEM_STATE", ped, false)
    local step = Game.u32(raw)
    local hp = Game.call("HEALTH", ped)

    local info = STEP[step]
    if step ~= 0 and not info and not S.unknownLogged[step] then
        S.unknownLogged[step] = true
        vise.log(string.format("[vices] unknown item step 0x%08X (please report it)", step))
    end

    -- session start / end
    if step ~= 0 and S.kind == nil then
        local k: Kind? = if info then info.kind else nil
        if k then
            S.kind = k
            S.drags = 0
            table.insert(out, { type = "start", kind = k })
        end
    elseif step == 0 and S.kind ~= nil then
        table.insert(out, { type = "finish", kind = S.kind, drags = S.drags })
        S.kind = nil
    end

    -- the prop in hand overrides shared steps (vape vs medical vape vs joint)
    local kind: Kind? = info and info.kind or nil
    if kind == "vape" or kind == "joint" or kind == "cigarette" then
        local pk = propKind(ped)
        if pk and pk ~= "cocaine" then
            kind = pk
        end
    end
    if kind and S.kind and kind ~= S.kind and kind ~= "bag" then
        S.kind = kind :: Kind -- two items in turn: follow the one in use
    end

    if step ~= S.step then
        S.step = step
        S.stepSince = nowMs
        S.sipStep = false
        S.doseStep = false
        S.dragTimer = 0
    end

    local role = info and info.role or nil
    local smoking = kind == "cigarette" or kind == "cigar" or kind == "vape" or kind == "joint"

    -- drags: the game's own small health cost while a smoking step runs.
    -- With almost no health left the game takes none, so drags are timed instead.
    local lowHp = type(hp) == "number" and hp <= LOW_HP
    if smoking and lowHp and role == "drag" then
        local cadence = DRAG_MS[kind :: string] or 800
        local due = math.floor((nowMs - S.stepSince) / cadence)
        if due > S.dragTimer then
            S.dragTimer = due
            S.drags += 1
            table.insert(out, { type = "drag", kind = kind :: Kind, cost = 0 })
        end
    elseif smoking and type(hp) == "number" and S.lastHp and hp < S.lastHp then
        local cost = S.lastHp - hp
        if cost >= 1 and cost <= 6 then
            S.drags += 1
            table.insert(out, { type = "drag", kind = kind :: Kind, cost = cost })
        end
    end
    -- medical vape: no health cost, count by time in the drag step
    if kind == "medvape" and role == "drag" then
        local inStep = nowMs - S.stepSince
        local due = math.floor(inStep / MEDVAPE_DRAG_MS)
        if due > S.dragTimer then
            S.dragTimer = due
            S.drags += 1
            table.insert(out, { type = "drag", kind = "medvape" :: Kind, cost = 0 })
        end
    end
    -- a sip each time the drinking step starts
    if kind == "alcohol" and role == "sip" and not S.sipStep then
        S.sipStep = true
        table.insert(out, { type = "sip", kind = "alcohol" :: Kind })
    end
    -- a dose once per dose step
    if role == "dose" and not S.doseStep then
        S.doseStep = true
        table.insert(out, { type = "dose", kind = kind :: Kind })
    end

    if type(hp) == "number" then
        S.lastHp = hp
    end
    return out
end

function M.reset()
    S.kind = nil
    S.step = 0
    S.lastHp = nil
end

return M
