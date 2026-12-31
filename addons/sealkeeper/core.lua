-- Counting, status, hunt list and the trade packet. No game calls, so it can be tested offline.
-- bags: { [container] = { { index, id, count, flags, augmented, equipped }, ... }, ... }
local slips = require('slips');

local core = {};

core.INVENTORY = 0;
core.BAG_NAMES = { [0] = 'Inventory', [1] = 'Mog Safe', [2] = 'Storage', [4] = 'Mog Locker', [5] = 'Satchel',
    [6] = 'Sack', [7] = 'Case', [8] = 'Wardrobe', [9] = 'Mog Safe 2', [10] = 'Wardrobe 2', [11] = 'Wardrobe 3',
    [12] = 'Wardrobe 4', [13] = 'Wardrobe 5', [14] = 'Wardrobe 6', [15] = 'Wardrobe 7', [16] = 'Wardrobe 8' };

core.TRADE_SLOTS = 8;
core.GIL = 65535; -- always inventory slot 0; bags.gil holds the amount
core.RANGE = 6;

-- totals[id] = { all, inventory (free to trade), bags = { [name] = n } }
-- Item IDs recorded on a storage slip: one bit per list position in its item data.
function core.on_slip(slip, extra)
    local out = {};
    for k, id in ipairs(slip.items) do
        local byte = extra:byte(math.floor((k - 1) / 8) + 1) or 0;
        if (math.floor(byte / 2 ^ ((k - 1) % 8)) % 2 == 1) then out[#out + 1] = id; end
    end
    return out;
end

-- Armor on a slip counts as owned, but not as in the inventory: a Porter Moogle has to return it.
function core.totals(bags)
    local totals = { gil = bags.gil or 0 };
    for container = 0, 16 do
        for _, item in ipairs(bags[container] or {}) do
            local name = core.BAG_NAMES[container];
            local slip = slips[item.id];
            if (name and slip and item.extra) then
                for _, id in ipairs(core.on_slip(slip, item.extra)) do
                    local t = totals[id];
                    if (not t) then t = { all = 0, inventory = 0, bags = {} }; totals[id] = t; end
                    t.all = t.all + 1;
                    t.slip = slip.number;
                end
            end
            if (name) then
                local t = totals[item.id];
                if (not t) then t = { all = 0, inventory = 0, bags = {} }; totals[item.id] = t; end
                t.all = t.all + item.count;
                t.bags[name] = (t.bags[name] or 0) + item.count;
                if (container == core.INVENTORY and item.flags == 0 and not item.equipped) then
                    t.inventory = t.inventory + item.count;
                end
            end
        end
    end
    return totals;
end

local function have(totals, id) return totals[id] and totals[id].all or 0; end
local function free(totals, id) return totals[id] and totals[id].inventory or 0; end
core.have, core.free = have, free;

function core.where(totals, id)
    local t = totals[id];
    if (not t) then return 'none'; end
    local out = {};
    for name, n in pairs(t.bags) do out[#out + 1] = ('%s %d'):format(name, n); end
    table.sort(out);
    if (t.slip) then out[#out + 1] = ('Porter Moogle, storage slip %02d'):format(t.slip); end
    return table.concat(out, ', ');
end

-- Whether this turn-in's result is already owned. Armor tiers are separate items; a weapon also
-- counts when a later level of it is owned, since upgrading uses the weapon up.
function core.done(data, totals, r)
    if (r.repeatable) then return false; end
    if (have(totals, r.result) > 0) then return true; end
    for _, id in ipairs(r.later or {}) do
        if (have(totals, id) > 0) then return true; end
    end
    return false;
end

-- Tracked turn-ins, sorted by key; with a monster name, only those whose materials come from it.
function core.tracked(data, goals, monster)
    local out = {};
    for key in pairs(goals) do
        local r = data.recipes[key];
        local wanted = r ~= nil and monster == nil;
        for _, m in ipairs(r and monster and r.materials or {}) do
            if (m.craft and m.craft.nm == monster) then wanted = true; end
            for _, s in ipairs(m.sources or {}) do wanted = wanted or s.name == monster; end
        end
        if (wanted) then out[#out + 1] = r; end
    end
    table.sort(out, function (a, b) return a.key < b.key; end);
    return out;
end

-- For a finished turn-in: the piece that is owned (the result or a later upgrade of it), and its
-- slip number when the only copy is on a storage slip.
function core.owned(data, totals, r)
    local ids = { r.result };
    for _, id in ipairs(r.later or {}) do ids[#ids + 1] = id; end
    local stored_id, number;
    for _, id in ipairs(ids) do
        local t = totals[id];
        if (t) then
            if (next(t.bags)) then return id, nil; end
            stored_id, number = stored_id or id, number or t.slip;
        end
    end
    return stored_id, number;
end

-- The unupgraded Empyrean piece behind a +1 turn-in: 'owned', 'slip' (with its number) or 'none'.
function core.base_state(data, totals, r)
    local t = totals[r.base];
    if (t) then
        if (next(t.bags)) then return 'owned'; end
        return 'slip', t.slip;
    end
    return 'none';
end

-- 'done', 'ready' (tradeable now), 'stored' (all owned, not all in inventory),
-- 'partial' (something owned) or 'none'.
function core.status(data, totals, r)
    if (core.done(data, totals, r)) then return 'done'; end
    local paid = (totals.gil or 0) >= (r.gil or 0);
    local all = paid and (not r.base or have(totals, r.base) > 0);
    local here = paid and (not r.base or free(totals, r.base) > 0);
    local any = r.base ~= nil and have(totals, r.base) > 0;
    for _, m in ipairs(r.materials) do
        all = all and have(totals, m.id) >= m.qty;
        here = here and free(totals, m.id) >= m.qty;
        any = any or have(totals, m.id) > 0;
    end
    if (here) then return 'ready'; end
    if (all) then return 'stored'; end
    return any and 'partial' or 'none';
end

-- What the tracked turn-ins still need. Materials shared between jobs are pooled.
-- goals: { [recipe key] = true }. Returns a sorted list { id, need, have, short, keys, material }.
function core.needs(data, totals, goals)
    local by_id, order = {}, {};
    for _, r in ipairs(data.list) do
        if (goals[r.key] and not core.done(data, totals, r)) then
            for _, m in ipairs(r.materials) do
                local n = by_id[m.id];
                if (not n) then
                    n = { id = m.id, need = 0, keys = {}, material = m };
                    by_id[m.id] = n;
                    order[#order + 1] = n;
                end
                n.need = n.need + m.qty;
                n.keys[#n.keys + 1] = r.key;
            end
        end
    end
    for _, n in ipairs(order) do
        n.have = have(totals, n.id);
        n.short = math.max(0, n.need - n.have);
    end
    table.sort(order, function (a, b) return a.id < b.id end);
    return order;
end

-- Gil the tracked, unfinished steps add up to. Either Lv75 mythic method counts once.
function core.gil_needed(data, totals, goals)
    local sum, seen = 0, {};
    for _, r in ipairs(data.list) do
        if (r.gil and goals[r.key] and not seen[r.result] and not core.done(data, totals, r)) then
            seen[r.result] = true;
            sum = sum + r.gil;
        end
    end
    return sum;
end

-- Monsters to kill for the shortfall, grouped by zone.
-- Returns { { zone, nms = { { name, info, drops = { { id, short, rank, craft } } } } } }.
function core.hunt(data, totals, needs)
    local zones, nms = {}, {};
    local function drop(name, id, short, rank, craft)
        local info = data.NMS[name];
        local z = zones[info.zone];
        if (not z) then z = {}; zones[info.zone] = z; end
        local entry = nms[name];
        if (not entry) then
            entry = { name = name, info = info, drops = {} };
            nms[name] = entry;
            z[#z + 1] = entry;
        end
        entry.drops[#entry.drops + 1] = { id = id, short = short, rank = rank, craft = craft };
    end
    for _, n in ipairs(needs) do
        local m = n.material;
        if (n.short > 0) then
            if (m.craft) then
                -- One ingredient makes at least one seal, so held ingredients cover that much.
                local short = n.short - have(totals, m.craft.id);
                if (short > 0) then drop(m.craft.nm, m.craft.id, short, nil, n.id); end
            end
            for _, s in ipairs(m.sources) do drop(s.name, n.id, n.short, s.rank); end
        end
    end
    local out = {};
    for zone, list in pairs(zones) do
        table.sort(list, function (a, b)
            if (a.info.conflux ~= b.info.conflux) then return a.info.conflux < b.info.conflux; end
            return a.name < b.name;
        end);
        out[#out + 1] = { zone = zone, nms = list };
    end
    table.sort(out, function (a, b) return a.zone < b.zone end);
    return out;
end

-- What the tracked turn-ins need, one group per job in job order, then any without a job.
-- Returns { { job, needs } }; each job's needs are counted on their own, and finished jobs are left out.
function core.needs_by_job(data, totals, goals)
    local by_job = {};
    for key in pairs(goals) do
        local r = data.recipes[key];
        if (r) then
            local job = r.job or 'Weapons';
            by_job[job] = by_job[job] or {};
            by_job[job][key] = true;
        end
    end
    local order = {};
    for _, job in ipairs(data.JOBS) do order[#order + 1] = job; end
    order[#order + 1] = 'Weapons';
    local out = {};
    for _, job in ipairs(order) do
        if (by_job[job]) then
            local needs = core.needs(data, totals, by_job[job]);
            if (#needs > 0) then out[#out + 1] = { job = job, needs = needs }; end
        end
    end
    return out;
end

-- The inventory slots a turn-in would trade: { recipe, items = { { index, id, count } }, augmented }.
-- Returns nil and the reason when it cannot be built.
function core.plan_trade(bags, r)
    local function usable(id)
        local out = {};
        for _, item in ipairs(bags[core.INVENTORY] or {}) do
            if (item.id == id and item.flags == 0 and not item.equipped and item.count > 0) then out[#out + 1] = item; end
        end
        -- Unaugmented copies first, so an augmented one is not handed over by chance.
        table.sort(out, function (a, b)
            if (a.augmented ~= b.augmented) then return not a.augmented; end
            return a.index < b.index;
        end);
        return out;
    end

    local plan = { key = r.key, augmented = false, items = {} };
    local count = 0; -- item slots used; gil has its own
    local function take(item, id, n)
        plan.items[#plan.items + 1] = { index = item.index, id = id, count = n };
        plan.augmented = plan.augmented or item.augmented == true;
        count = count + 1;
    end

    if (r.gil) then
        if ((bags.gil or 0) < r.gil) then return nil, ('you need %d gil'):format(r.gil); end
        plan.items[1] = { index = 0, id = core.GIL, count = r.gil };
    end
    if (r.base) then
        local base = usable(r.base)[1];
        if (not base) then return nil, 'the base piece is not in your inventory (unequipped)'; end
        take(base, r.base, 1);
    end
    for _, m in ipairs(r.materials) do
        local left = m.qty;
        for _, item in ipairs(usable(m.id)) do
            if (left <= 0) then break; end
            local n = math.min(left, item.count);
            take(item, m.id, n);
            left = left - n;
        end
        if (left > 0) then return nil, ('%d more material needed in your inventory'):format(left); end
    end
    if (count > core.TRADE_SLOTS) then return nil, 'materials are in too many small stacks; sort your inventory'; end
    return plan;
end

function core.same_plan(a, b)
    if (a.key ~= b.key or #a.items ~= #b.items or a.augmented ~= b.augmented) then return false; end
    for i, x in ipairs(a.items) do
        local y = b.items[i];
        if (x.index ~= y.index or x.id ~= y.id or x.count ~= y.count) then return false; end
    end
    return true;
end

-- "120 yalms NE". Coordinates are { east, north }.
local COMPASS = { 'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW' };
function core.bearing(from_x, from_y, to_x, to_y)
    local dx, dy = to_x - from_x, to_y - from_y;
    local angle = math.atan2(dx, dy) * 180 / math.pi;
    return math.sqrt(dx * dx + dy * dy), COMPASS[math.floor(((angle + 360 + 22.5) % 360) / 45) + 1];
end

-- Turn-ins that could be traded right now, tracked ones first.
function core.ready(data, bags, goals)
    local totals, out = core.totals(bags), {};
    for _, r in ipairs(data.list) do
        if (core.status(data, totals, r) == 'ready') then out[#out + 1] = r; end
    end
    local order = {};
    for i, r in ipairs(data.list) do order[r.key] = i; end
    table.sort(out, function (a, b)
        if ((goals[a.key] == true) ~= (goals[b.key] == true)) then return goals[a.key] == true; end
        return order[a.key] < order[b.key];
    end);
    return out;
end

-- Outgoing 0x036 (trade to NPC), 64 bytes: id at 0x04, ten counts at 0x08, ten
-- inventory slots at 0x30, NPC index at 0x3A, item count at 0x3C.
function core.trade_packet(npc_id, npc_index, items)
    local b = {};
    for i = 1, 64 do b[i] = 0; end
    local function put(off, value, size)
        for i = 0, size - 1 do
            b[off + i + 1] = value % 256;
            value = math.floor(value / 256);
        end
    end
    b[1], b[2] = 0x36, 0x20;
    put(0x04, npc_id, 4);
    for i, item in ipairs(items) do
        put(0x08 + (i - 1) * 4, item.count, 4);
        put(0x30 + i - 1, item.index, 1);
    end
    put(0x3A, npc_index, 2);
    put(0x3C, #items, 1);
    return b;
end

return core;
