-- Offline checks of the data, the counting and the addon wiring, against a fake game.
local root = ...;
package.path = root .. '/?.lua;' .. package.path;
local passed = 0;
local function check(cond, what) assert(cond, what); passed = passed + 1; end

local data = require('data');
local core = require('core');

check(#data.list == 300 + 48 + 100 + 3, 'recipe count');
local seen_result = {};
local function once(r) return r.repeatable or r.key:find(':75b$') ~= nil or not seen_result[r.result]; end
for _, r in ipairs(data.list) do
    check((r.base or r.gil) and r.result and once(r), 'ids ' .. r.key);
    seen_result[r.result] = true;
    for _, m in ipairs(r.materials) do
        check(m.qty > 0, 'qty ' .. r.key);
        for _, s in ipairs(m.sources) do check(data.NMS[s.name], 'unknown monster ' .. s.name); end
        if (m.craft) then check(data.NMS[m.craft.nm], 'unknown monster ' .. m.craft.nm); end
        if ((r.tier == '+1' or r.tier == '+2') and not m.craft) then check(#m.sources > 0, 'no source ' .. r.key); end
    end
end

local war = data.recipes['+1:WAR:1'];
check(war.base == 12008 and war.result == 11164 and war.materials[1].id == 3110 and war.materials[1].qty == 8, 'WAR head +1');
local sch = data.recipes['+2:SCH:5'];
check(sch.base == 11263 and sch.materials[1].id == 3227 and sch.materials[1].qty == 6, 'SCH feet +2 is Coin of Voyage');
check(data.recipes['af2:COR:1'].base == 11469, 'COR relic +1');

local function item(index, id, count, extra)
    local t = { index = index, id = id, count = count, flags = 0 };
    for k, v in pairs(extra or {}) do t[k] = v; end
    return t;
end

-- Split stacks, an augmented copy and an equipped copy.
local bags = { [0] = { item(1, 12008, 1, { augmented = true }), item(2, 12008, 1), item(3, 3110, 5), item(4, 3110, 9),
                       item(5, 12008, 1, { equipped = true }) } };
local plan = assert(core.plan_trade(bags, war));
check(#plan.items == 3 and plan.items[1].index == 2 and not plan.augmented, 'plain copy preferred');
check(plan.items[2].count == 5 and plan.items[3].count == 3, 'exact quantity across stacks');
check(core.status(data, core.totals(bags), war) == 'ready', 'ready');
check(not core.plan_trade({ [0] = { item(1, 12008, 1, { equipped = true }), item(3, 3110, 9) } }, war), 'worn piece refused');
check(not core.plan_trade({ [0] = { item(1, 12008, 1), item(3, 3110, 7) } }, war), 'short refused');
check(core.status(data, core.totals({ [0] = { item(1, 12008, 1) }, [1] = { item(1, 3110, 8) } }), war) == 'stored', 'stored');
check(core.status(data, core.totals({ [8] = { item(1, 11064, 1) } }), war) ~= 'done', '+2 owned does not mean +1 done');

local packet = core.trade_packet(17924366, 270, plan.items);
check(#packet == 64 and packet[1] == 0x36, 'packet size');
check(packet[5] + packet[6] * 256 + packet[7] * 65536 + packet[8] * 16777216 == 17924366, 'npc id');
check(packet[9] == 1 and packet[13] == 5 and packet[17] == 3, 'counts');
check(packet[0x30 + 1] == 2 and packet[0x31 + 1] == 3 and packet[0x32 + 1] == 4, 'slots');
check(packet[0x3A + 1] + packet[0x3B + 1] * 256 == 270 and packet[0x3C + 1] == 3, 'index and count');

-- Shared +2 materials are pooled across jobs.
local goals = { ['+2:WAR:1'] = true, ['+2:WHM:1'] = true };
local needs = core.needs(data, core.totals({ [0] = { item(1, 3210, 7) } }), goals);
check(#needs == 1 and needs[1].need == 12 and needs[1].short == 5, 'pooled need');
check(#core.hunt(data, {}, needs) > 0, 'hunt list');

-- Relic and mythic steps.
local spharai = data.recipes['relic:spharai:80'];
check(spharai.base == 18264 and spharai.result == 18265 and spharai.gil == 50002, 'Spharai 80');
check(data.recipes['relic:aegis:90'].materials[1].qty == 25 and data.recipes['relic:aegis:90'].gil == 50001, 'Aegis');
check(data.recipes['relic:gjallarhorn:85'].gil == 50015, 'Gjallarhorn gil');
local conq = data.recipes['mythic:conqueror:90'];
check(conq.base == 19080 and conq.materials[1].id == 18971 and conq.gil == 100000, 'Conqueror 90');
check(data.recipes['mythic:tupsimati:75b'].gil == 250019 and data.recipes['mythic:deathpenalty:80'].gil == 100016, 'mythic gil');
local relic_bags = { [0] = { item(1, 18264, 1), item(2, 2488, 60) }, gil = 50002 };
local p = assert(core.plan_trade(relic_bags, spharai));
check(#p.items == 3 and p.items[1].index == 0 and p.items[1].count == 50002 and p.items[3].count == 50, 'gil in slot 0');
local g = core.trade_packet(1, 2, p.items);
check(g[9] + g[10] * 256 == 50002 and g[0x30 + 1] == 0 and g[0x3C + 1] == 3, 'gil packet');
relic_bags.gil = 50001;
check(not core.plan_trade(relic_bags, spharai), 'not enough gil');
check(core.status(data, core.totals(relic_bags), spharai) == 'partial', 'gil short is not ready');
check(core.done(data, core.totals({ [8] = { item(1, 18651, 1) } }), spharai), 'Lv90 owned covers Lv80');
check(core.status(data, core.totals({ gil = 999999 }), data.recipes['mythic:conqueror:75b']) == 'none', 'nothing held');
check(core.gil_needed(data, core.totals({}), { ['mythic:vajra:75a'] = true, ['mythic:vajra:75b'] = true }) == 250005, 'one Lv75');

for key, id in pairs({ tyger = 2629, sarameya = 2619, tinnin = 2609 }) do
    local t = data.recipes['trophy:' .. key];
    check(t.base == id and core.status(data, core.totals({ [0] = { item(1, id, 1), item(2, 2736, 1) } }), t) == 'ready', key);
end

-- Armor stored on a storage slip.
local slips = require('slips');
local r = data.recipes['+1:WAR:1'];
local slot, position;
for id, s in pairs(slips) do
    for k, stored in ipairs(s.items) do
        if (stored == r.result) then slot, position = id, k; end
    end
end
check(slot, 'the +1 result is on a slip');
local bytes = {};
for i = 1, 24 do bytes[i] = 0; end
bytes[math.floor((position - 1) / 8) + 1] = 2 ^ ((position - 1) % 8);
local card = item(1, slot, 1);
card.extra = string.char(unpack(bytes));
local totals = core.totals({ [6] = { card } });
check(#core.on_slip(slips[slot], card.extra) == 1 and core.have(totals, r.result) == 1, 'one stored item');
check(core.free(totals, r.result) == 0 and core.done(data, totals, r), 'stored counts as owned');
check(core.where(totals, r.result):find('storage slip 09', 1, true), 'where it is');
local id, number = core.owned(data, totals, r);
check(id == r.result and number == 9, 'owned on a slip');
local both = core.totals({ [0] = { item(2, r.result, 1) }, [6] = { card } });
id, number = core.owned(data, both, r);
check(id == r.result and number == nil, 'a copy in a bag is not reported as slipped');
card.extra = string.rep(string.char(0), 24);
check(core.have(core.totals({ [6] = { card } }), r.result) == 0, 'empty slip');
for tier, numbers in pairs({ ['+1'] = true, ['+2'] = true, af2 = true }) do
    for _, piece in ipairs(data.list) do
        if (piece.tier == tier) then
            for _, id in ipairs({ piece.base, piece.result }) do
                local found = false;
                for _, s in pairs(slips) do
                    for _, stored in ipairs(s.items) do found = found or stored == id; end
                end
                check(found, 'slip holds ' .. id);
            end
        end
    end
end

-- The addon itself, loaded against a fake client.
local inventory = { item(1, 12008, 1), item(2, 3110, 8) };
local sent, printed, handlers, now = {}, {}, {}, 100;
os.clock = function () return now; end
local zone, distance, gil = 280, 81, 0; -- GetDistance is squared

local function noop() end
local mem = {
    GetParty = function () return { GetMemberTargetIndex = function () return 1 end, GetMemberZone = function () return zone end,
        GetMemberIsActive = function () return 1 end }; end,
    GetPlayer = function () return { GetMainJob = function () return 1 end }; end,
    GetTarget = function () return { GetTargetIndex = function () return 270 end }; end,
    GetEntity = function () return {
        GetRawEntity = function (_, i) return (i == 270) and {} or nil end,
        GetServerId = function () return 17924366 end, GetName = function () return 'Exchange' end,
        GetDistance = function () return distance end, GetStatus = function () return 0 end }; end,
    GetInventory = function () return {
        GetContainerCountMax = function (_, c) return (c == 0) and 80 or 0 end,
        GetContainerItem = function (_, c, i)
            if (i == 0) then return { Id = 65535, Count = gil, Flags = 0, Index = 0 }; end
            local x = inventory[i];
            return x and { Id = x.id, Count = x.count, Flags = x.flags, Index = x.index, Extra = '\0' } or nil;
        end,
        GetEquippedItem = function () return nil end }; end,
};
AshitaCore = {
    GetMemoryManager = function () return mem; end,
    GetResourceManager = function () return { GetItemById = function () return nil end }; end,
    GetPacketManager = function () return { AddOutgoingPacket = function (_, id, bytes) sent[#sent + 1] = { id, bytes } end }; end,
};
ashita = { events = { register = function (name, _, fn) handlers[name] = fn end } };
addon = {};
T = function (t) return t end;
print = function (s) printed[#printed + 1] = tostring(s) end;
getmetatable('').__index.args = function (s) local out = {}; for w in s:gmatch('%S+') do out[#out + 1] = w end return out; end
getmetatable('').__index.any = function (s, ...) for _, v in ipairs({ ... }) do if (s == v) then return true end end return false; end
package.loaded.common = true;
package.loaded.chat = { header = function () return { append = function (_, m) return m end }; end, message = function (s) return s end };
package.loaded.settings = { load = function (d) return d end, save = noop, register = noop };
package.loaded.imgui = {};

assert(loadfile(root .. '/sealkeeper.lua'))();
local function command(c) local e = { command = c }; handlers.command(e); return e.blocked; end

check(command('/sk trade war head +1') and #sent == 0, 'too far: nothing sent');
command('/sk confirm');
check(#sent == 0, 'confirm without a shown trade sends nothing');
distance = 16;
command('/sk trade war head +1');
check(#sent == 0, 'trade only shows');
inventory[2].count = 12;
inventory[2].index = 3;
command('/sk confirm');
check(#sent == 0, 'changed inventory is not sent');
command('/sk trade war head +1');
command('/sk confirm');
check(#sent == 1 and sent[1][1] == 0x36, 'confirmed trade sent once');
command('/sk confirm');
command('/sk trade war head +1');
command('/sk confirm');
check(#sent == 1, 'no second trade while waiting');
inventory = { item(1, 11164, 1) };
now = now + 2;
handlers.d3d_present();
check(printed[#printed]:find('Received'), 'result seen');
command('/sk track war head +2');
command('/sk status');
check(printed[#printed]:find('0/6'), 'tracked need listed');

-- Bearing, monster data and drawing every tab.
local d, way = core.bearing(0, 0, 10, 10);
check(math.floor(d) == 14 and way == 'NE', 'bearing');
check(select(2, core.bearing(0, 0, 0, -5)) == 'S', 'south');
local mobs = require('mobs');
for name in pairs(data.NMS) do
    check(mobs[name] and data.ZONE_IDS[data.NMS[name].zone], 'monster data ' .. name);
end
check(mobs['Minax Bugard'].pops[1].items[1].id == 3085, 'pop item');

local clicked, opened = nil, {};
local imgui = setmetatable({}, { __index = function (_, k)
    return function (label)
        if (k == 'BeginTabBar' or k == 'BeginTable' or k == 'Begin' or k == 'BeginTabItem' or k == 'BeginCombo' or k == 'CollapsingHeader') then return true; end
        if ((k == 'Button' or k == 'SmallButton' or k == 'Selectable') and label == clicked) then return true; end
        return false;
    end
end });
for _, n in ipairs({ 'ImGuiTableFlags_Borders', 'ImGuiTableFlags_RowBg', 'ImGuiCol_Text', 'ImGuiCond_FirstUseEver',
                     'ImGuiTabItemFlags_SetSelected', 'ImGuiWindowFlags_AlwaysAutoResize' }) do _G[n] = 1; end
local entity = mem.GetEntity();
entity.GetLocalPositionX = function () return 0 end;
entity.GetLocalPositionY = function () return 0 end;
entity.GetHPPercent = function () return 100 end;
entity.GetRenderFlags0 = function () return 0x200 end;
mem.GetEntity = function () return entity end;
mem.GetPlayer = function () return { GetMainJob = function () return 1 end, HasKeyItem = function () return false end }; end;
ashita.misc = { open_url = function (u) opened[#opened + 1] = u end };
local real = require('imgui');
setmetatable(real, getmetatable(imgui));
inventory = { item(1, 12008, 1), item(2, 3110, 8), item(3, 3210, 2) };
now = now + 20;
handlers.d3d_present();
command('/sk cancel');

-- Quick button beside the NPC: one click shows the list, a second confirms.
local before = #sent;
clicked = 'Trade for #11164##sk_q+1:WAR:1';
handlers.d3d_present();
check(#sent == before, 'quick button only shows');
clicked = 'Confirm trade##sk';
handlers.d3d_present();
check(#sent == before + 1, 'quick confirm sends once');
now = now + 20;
handlers.d3d_present();

-- A weapon step by command, and the Weapons tab.
inventory = { item(1, 18264, 1), item(2, 2488, 50) };
gil = 60000;
clicked = nil;
local count = #sent;
command('/sk trade spharai 80');
check(#sent == count, 'weapon trade only shows');
command('/sk confirm');
check(#sent == count + 1 and sent[#sent][2][9] + sent[#sent][2][10] * 256 == 50002, 'weapon gil sent');
now = now + 20;
handlers.d3d_present();

command('/sk');
for _, kind in ipairs({ 'relic', 'mythic' }) do
    local ui = require('ui');
    ui.kind = kind;
    clicked = 'BG##sk_weapon_link';
    handlers.d3d_present();
    check(opened[#opened]:find('bg-wiki', 1, true), 'weapon link ' .. kind);
end
for _, name in ipairs({ 'Sobek', 'Minax Bugard', 'Fistule' }) do
    zone = data.ZONE_IDS[data.NMS[name].zone];
    local ui = require('ui');
    ui.mob = name;
    clicked = 'BG##sk_mob';
    handlers.d3d_present();
    check(opened[#opened]:find('bg-wiki', 1, true), 'wiki link ' .. name);
end

local links = require('links');
check(links.bgwiki('Goetia Seal: Hn.') == 'https://www.bg-wiki.com/ffxi/Goetia_Seal:_Hn.', 'BG page address');
check(links.bgwiki("Tinnin's Fang") == 'https://www.bg-wiki.com/ffxi/Tinnin%27s_Fang', 'BG escaping');

-- Monster links on the Piece and Hunt lists.
local view = require('ui');
view.tier, view.job, view.slot = 1, 1, 1;
command('/sk track war head +1');
inventory = {};
now = now + 20;
for _, id in ipairs({ 'sk_src', 'sk_hunt' }) do
    local name = data.recipes['+1:WAR:1'].materials[1].sources[1].name;
    local seen = #opened;
    clicked = 'BG##' .. id .. name;
    handlers.d3d_present();
    check(#opened > seen and opened[#opened] == links.bgwiki(name), 'monster link ' .. id);
    clicked = 'DB##' .. id .. name;
    handlers.d3d_present();
    check(opened[#opened] == links.mob(require('dbids')[name]), 'monster DB link ' .. id);
end
-- The Hunt sorts: each draws every monster, with its links still working.
do
    local r = data.recipes['+1:WAR:1'];
    local name, item_id = r.materials[1].sources[1].name, r.materials[1].id;
    local groups = core.needs_by_job(data, core.totals({}), { ['+1:MNK:1'] = true, ['+1:WAR:1'] = true });
    check(#groups == 2 and groups[1].job == 'WAR' and groups[2].job == 'MNK', 'job order');
    check(#core.needs_by_job(data, core.totals({ [0] = { item(1, r.result, 1) } }), { [r.key] = true }) == 0, 'owned job left out');
    for _, sort in ipairs({ { 'Seal / item', '_i' .. item_id }, { 'Job', '_jWAR' }, { 'Zone', '' } }) do
        clicked = sort[1] .. '##sk_sort';
        handlers.d3d_present();
        clicked = '* ' .. sort[1] .. '##sk_sort'; -- marked once chosen
        handlers.d3d_present();
        local seen = #opened;
        clicked = 'BG##sk_hunt' .. sort[2] .. name;
        handlers.d3d_present();
        check(#opened > seen and opened[#opened] == links.bgwiki(name), 'hunt sort ' .. sort[1]);
    end
end
check(require('dbids')['Gieremund'] == 17658288 and require('dbids')['Fistule'] == 16838913, 'IDs seen on the database');
-- Icons: the files that hold tracked items, the command, and every tab drawn with an icon present.
local icons = require('icons');
for _, r in ipairs(data.list) do check(icons.locate(r.result), 'icon file for ' .. r.result); end
command('/sk icons');
local pictures = 0;
local plain = icons.draw;
icons.draw = function (_, id) if (icons.locate(id)) then pictures = pictures + 1; end end;
view.view = 'relic';
now = now + 20;
handlers.d3d_present();
check(pictures > 100, 'icons drawn: ' .. pictures);
icons.draw = plain;
command('/sk slips');
check(printed[#printed]:find('No storage slip', 1, true), 'slips command');
inventory = { item(1, 29320, 1) };
command('/sk slips');
check(printed[#printed]:find('slip 09 in Inventory: 0', 1, true), 'empty slip listed');
inventory = {};
-- The base Empyrean view.
do
    local r = data.recipes['+1:WAR:1'];
    local function state(bags) return core.base_state(data, core.totals(bags), r); end
    check(state({}) == 'none', 'no base');
    check(state({ [0] = { item(1, r.base, 1) } }) == 'owned', 'base owned');
    check(state({ [0] = { item(1, r.result, 1) } }) == 'none', 'owning the +1 is not owning the base');
    local slip_id, position;
    for id, s in pairs(require('slips')) do
        for k, stored in ipairs(s.items) do if (stored == r.base) then slip_id, position = id, k; end end
    end
    local bytes = {};
    for i = 1, 24 do bytes[i] = 0; end
    bytes[math.floor((position - 1) / 8) + 1] = 2 ^ ((position - 1) % 8);
    local card = item(1, slip_id, 1);
    card.extra = string.char(unpack(bytes));
    local what, number = state({ [6] = { card } });
    check(what == 'slip' and number == 8, 'base on a slip');
    view.view = 'relic';
    now = now + 20;
    clicked = 'Empyrean base##sk_base';
    handlers.d3d_present();
    check(view.base, 'base view chosen');
    clicked = '-##sk_base+1:BLM:2';
    handlers.d3d_present();
    clicked = nil;
    check(view.job == 4 and view.slot == 2 and view.want_tab == 'Piece' or data.JOBS[view.job] == 'BLM', 'base cell opens the piece');
    view.base = false;
end
-- Removing tracked turn-ins from the Hunt and Monster tabs.
do
    local goals = require('settings').load({ goals = {} }).goals;
    local r = data.recipes['+1:WAR:1'];
    local nm = r.materials[1].sources[1].name;
    check(#core.tracked(data, { [r.key] = true }, nm) == 1, 'tracked for its monster');
    check(#core.tracked(data, { [r.key] = true }, 'Nobody') == 0, 'not for another');
    command('/sk untrack war head +2');
    for _, case in ipairs({ { 'sk_untrack', 'Remove##sk_untrack' .. r.key }, { 'sk_mobuntrack', 'Remove##sk_mobuntrack' .. r.key },
                            { 'all', 'Remove all##sk_untrack' } }) do
        command('/sk track war head +1');
        if (case[1] == 'all') then command('/sk track war body +1'); end
        view.mob = nm;
        now = now + 20;
        printed = {};
        clicked = case[2];
        handlers.d3d_present();
        clicked = nil;
        command('/sk status');
        local left = false;
        for _, line in ipairs(printed) do left = left or line:find('/%d') ~= nil; end
        check(not left, 'removed by ' .. case[1]);
    end
    command('/sk track war head +1');
end
-- Weapon grids on the Overview, and a click opening the Weapons tab.
for kind, cell in pairs({ relic = 'sk_relic3_90', mythic = 'sk_mythic3_90' }) do
    view.view, view.weapon[kind], view.want_tab = kind, 1, nil;
    local hit = nil;
    local text = (kind == 'relic') and 'partial' or nil;
    for _, label in ipairs({ '-', 'partial', 'stored', 'READY', 'done', '* -', '* partial' }) do
        clicked = label .. '##' .. cell;
        view.want_tab = 'Overview';
        handlers.d3d_present();
        if (view.weapon[kind] == 3) then hit = label; break; end
    end
    check(hit and view.kind == kind, 'weapon grid click ' .. kind);
end
view.view = 'armor';

-- The armor grids name each job's Empyrean set; relic armor does not.
do
    view.view = 'relic';
    local seen, plain_text = {}, real.Text;
    real.Text = function (s) seen[s] = true; end;
    for _, job in ipairs(data.JOBS) do check(data.SETS[job], 'set name ' .. job); end
    for _, grid in ipairs({ { 'base' }, { 1 }, { 2 }, { 3 } }) do
        view.base = grid[1] == 'base';
        if (not view.base) then view.tier = grid[1]; end
        seen, now = {}, now + 20;
        handlers.d3d_present();
        local relic = grid[1] == 3;
        check((seen['THF Raid.'] == true) ~= relic and (seen['THF'] == true or not relic), 'set label ' .. tostring(grid[1]));
    end
    view.base, view.tier, real.Text = false, 1, plain_text;
end
for name in pairs(require('data').NMS) do
    check(require('dbids')[name], 'DB ID ' .. name);
end

return passed;
