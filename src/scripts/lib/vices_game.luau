--!strict
-- VICES: thin wrapper around the game natives the mod uses.
-- Every call is guarded: a native that keeps failing is switched off and logged once.

local M = {}

local TAG = "[vices] "

-- name -> { native, signature }
local NAT: { [string]: { string } } = {
    PLAYER_PED = { "PLAYER::PLAYER_PED_ID", "->h" },
    PLAYER_INDEX = { "PLAYER::GET_PLAYER_INDEX", "->i32" },
    CHARACTER = { "PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32" },
    IS_DEAD = { "PLAYER::IS_PLAYER_DEAD", "i32->b" },
    FREE_AIM = { "PLAYER::IS_PLAYER_FREE_AIMING", "i32->b" },
    LANGUAGE = { "LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32" },

    HEALTH = { "ENTITY::GET_ENTITY_HEALTH", "h->i32" },
    SET_HEALTH = { "ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->" },
    MODEL = { "ENTITY::GET_ENTITY_MODEL", "h->u64" },
    IN_VEHICLE = { "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b" },

    ITEM_STATE = { "TASK::GET_ITEM_INTERACTION_STATE", "h,b->u64" },
    ITEM_TASK = { "TASK::IS_PED_RUNNING_TASK_ITEM_INTERACTION", "h,b->b" },
    ITEM_PROP = { "TASK::_GET_ITEM_INTERACTION_PROP_ENTITY", "h,i32->h" },

    DRUNK_HOW = { "PED::_HOW_DRUNK_IS_PED", "h,b->f32" },
    DRUNK_SET = { "PED::_SET_PED_DRUNKNESS", "h,b,f32->" },
    DRUNK_RESET = { "PED::_RESET_PED_DRUNKNESS", "h->" },

    FOCUS_GET = { "0xCB46515410D66217", "h,i32->f32" }, -- points (20 full, 25 boosted)
    FOCUS_SET = { "0x74C5D2DAF356C98E", "h,i32,f32->" }, -- fraction 0..1 of the bar
    FOCUS_ACTIVE = { "PLAYER::IS_SPECIAL_ABILITY_ACTIVE", "h,i32->b" },

    STAMINA = { "PED::_GET_PED_STAMINA", "h->f32" },
    STAMINA_DEPLETION = { "PED::_SET_STAMINA_DEPLETION_MULTIPLIER", "h,f32->" },
    STAMINA_RECHARGE = { "0xC5754B5BCBA36066", "h,f32->" },
    HEALTH_RECHARGE = { "0x57C5EAAF21E4E6F8", "h,f32->" },

    SHAKE = { "CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->" },
    SHAKE_AMP = { "CAMERA::SET_GAMEPLAY_CAM_SHAKE_AMPLITUDE", "f32->" },
    SHAKE_STOP = { "CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->" },
    PAIN = { "AUDIO::PLAY_PAIN", "h,i32,f32,b->" },

    CLOCK_H = { "CLOCK::GET_CLOCK_HOURS", "->i32" },
    CLOCK_M = { "CLOCK::GET_CLOCK_MINUTES", "->i32" },
    CLOCK_S = { "CLOCK::GET_CLOCK_SECONDS", "->i32" },
    FRAME_COUNT = { "MISC::GET_FRAME_COUNT", "->i32" },
    CUTSCENE = { "ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b" },
    FADED_OUT = { "CAMERA::IS_SCREEN_FADED_OUT", "->b" },
    SWITCHING = { "STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "->b" },
}

local fails: { [string]: number } = {}
local off: { [string]: boolean } = {}

function M.call(key: string, ...: any): (any, any, any)
    if off[key] then
        return nil
    end
    local spec = NAT[key]
    local ok, a, b, c = pcall(vise.native.call, spec[1], spec[2], ...)
    if ok then
        fails[key] = 0
        return a, b, c
    end
    local n = (fails[key] or 0) + 1
    fails[key] = n
    if n >= 10 then
        off[key] = true
        vise.log(TAG .. "native switched off after repeated errors: " .. key .. " (" .. tostring(a) .. ")")
    end
    return nil
end

function M.valid(h: any): boolean
    return h ~= nil and h ~= 0 and vise.native.handle_valid(h)
end

-- VISE 1.1 returns u64 results as a boxed value whose text is "0x0000000014E9486F";
-- older builds gave a plain number. Both are read here.
local function hexOf(v: any): string?
    if type(v) == "number" then
        if v ~= v then
            return nil
        end
        local r = v % 18446744073709551616
        if r < 0 then
            r += 18446744073709551616
        end
        return string.format("%016X", r)
    end
    if v == nil then
        return nil
    end
    local s = tostring(v)
    local h = string.match(s, "0[xX](%x+)")
    if h then
        h = string.upper(h)
        if #h < 16 then
            h = string.rep("0", 16 - #h) .. h
        end
        return string.sub(h, -16)
    end
    local n = tonumber(s)
    if n then
        return hexOf(n)
    end
    return nil
end

-- Full 64-bit value as 16 upper-case hex digits ("" when unreadable).
function M.hex64(v: any): string
    return hexOf(v) or ""
end

-- Low 32 bits of a value the game gives as a 64-bit number.
function M.u32(v: any): number
    if type(v) == "number" then
        local r = v % 4294967296
        if r < 0 then
            r += 4294967296
        end
        return math.floor(r)
    end
    local h = hexOf(v)
    if not h then
        return 0
    end
    return tonumber(string.sub(h, -8), 16) or 0
end

-- In-game time of day in game seconds (0..86399), or nil.
function M.clock(): number?
    local h, m, s = M.call("CLOCK_H"), M.call("CLOCK_M"), M.call("CLOCK_S")
    if type(h) ~= "number" or type(m) ~= "number" or type(s) ~= "number" then
        return nil
    end
    return (h * 60 + m) * 60 + s
end

-- True while the game shows something the mod must not act during.
function M.busy(): boolean
    return M.call("CUTSCENE") == true or M.call("FADED_OUT") == true or M.call("SWITCHING") == true
end

M.CAM_SHAKE_HAND = 0xEC6AA82D -- "HAND_SHAKE"
M.CAM_SHAKE_DRUNK = 0x38208C89 -- "DRUNK_SHAKE"

return M
