addon.name    = 'sealkeeper';
addon.author  = 'sarthax';
addon.version = '0.1.4';
addon.desc    = 'Tracks Valhalla Exchange NPC turn-ins (seals and upgrade materials) and trades them after you confirm.';

require('common');
local chat = require('chat');
local settings = require('settings');
local core = require('core');
local data = require('data');
local ui = require('ui');
local links = require('links');
local mobs = require('mobs');
local dbids = require('dbids');
local icons = require('icons');

local RESULT_WAIT = 10; -- seconds to wait for the new item after a trade

local options = settings.load(T{ goals = T{}, npc_id = 0, announce = true, hunt_sort = 'zone' });

local app = { log = {} };
local state = { totals = nil, bags = nil, scanned = -10, confirming = nil, pending = nil, seen = nil };

local function say(text)
    print(chat.header(addon.name):append(chat.message(text)));
    table.insert(app.log, 1, os.date('%H:%M:%S ') .. text);
    app.log[41] = nil;
end

local function memory() return AshitaCore:GetMemoryManager(); end
local function my_index() return memory():GetParty():GetMemberTargetIndex(0); end

function app.name(id)
    if (id == core.GIL) then return 'Gil'; end
    local item = AshitaCore:GetResourceManager():GetItemById(id);
    if (item and item.Name[1]) then return item.Name[1]; end
    return '#' .. tostring(id);
end

-- Weapons keep one name across levels, so the level is added.
function app.result_name(r)
    if (r.level) then return ('%s Lv%d'):format(app.name(r.result), r.level); end
    return app.name(r.result);
end

local function equipped_slots()
    local inv, out = memory():GetInventory(), {};
    for slot = 0, 15 do
        local e = inv:GetEquippedItem(slot);
        if (e and e.Index % 256 ~= 0) then
            out[(math.floor(e.Index / 256) % 256) .. ':' .. (e.Index % 256)] = true;
        end
    end
    return out;
end

local function read_bags()
    local inv, worn, bags = memory():GetInventory(), equipped_slots(), {};
    for container in pairs(core.BAG_NAMES) do
        local list = {};
        for i = 1, inv:GetContainerCountMax(container) do
            local item = inv:GetContainerItem(container, i);
            if (item and item.Id ~= 0 and item.Id ~= 65535 and item.Count > 0) then
                -- Extra starting 2 or 3 is an augmented piece of equipment.
                local kind = item.Extra and item.Extra:byte(1) or 0;
                list[#list + 1] = { index = item.Index, id = item.Id, count = item.Count, flags = item.Flags,
                    augmented = (kind == 2 or kind == 3), equipped = worn[container .. ':' .. item.Index] == true,
                    extra = item.Extra };
            end
        end
        bags[container] = list;
    end
    local gil = inv:GetContainerItem(core.INVENTORY, 0);
    bags.gil = gil and gil.Count or 0;
    return bags;
end

-- Say when a tracked material goes up.
local function announce(totals)
    local needs = core.needs(data, totals, options.goals);
    local seen = {};
    for _, n in ipairs(needs) do
        seen[n.id] = n.have;
        if (options.announce and state.seen and state.seen[n.id] and n.have > state.seen[n.id]) then
            say(('%s %d/%d%s'):format(app.name(n.id), n.have, n.need, n.short == 0 and ' - complete' or ''));
        end
    end
    state.seen = seen;
end

local function scan(force)
    if (not force and os.clock() - state.scanned < 1) then return; end
    state.scanned = os.clock();
    state.bags = read_bags();
    state.totals = core.totals(state.bags);
    announce(state.totals);
end

function app.totals() if (not state.totals) then scan(true); end return state.totals; end
function app.goals() return options.goals; end
function app.hunt_sort() return options.hunt_sort; end
function app.set_hunt_sort(sort) options.hunt_sort = sort; settings.save(); end
function app.pending() return state.pending; end
function app.confirming() return state.confirming; end
function app.cancel() state.confirming = nil; end

function app.track(key, on)
    options.goals[key] = on and true or nil;
    state.seen = nil;
    settings.save();
end

local function npc_id() return options.npc_id ~= 0 and options.npc_id or data.NPC_ID; end

-- The Exchange NPC's entity index and distance in yalms, when it is around.
local function find_npc()
    local entity, id = memory():GetEntity(), npc_id();
    local function match(i) return entity:GetRawEntity(i) ~= nil and entity:GetServerId(i) == id; end
    local index = state.npc_index;
    if (not index or not match(index)) then
        index = nil;
        -- A full search is only repeated once a second.
        if (os.clock() - (state.searched or -10) < 1) then return nil; end
        state.searched = os.clock();
        for i = 0, 0x8FF do
            if (match(i)) then index = i; break; end
        end
        state.npc_index = index;
    end
    if (index) then return index, math.sqrt(entity:GetDistance(index)); end
end

function app.npc_text()
    if (memory():GetParty():GetMemberZone(0) ~= data.NPC_ZONE) then return 'Exchange NPC: go to your Mog Garden.'; end
    local index, distance = find_npc();
    if (not index) then return 'Exchange NPC not found. Target it and type /sk npc.'; end
    return ('Exchange NPC %.1f yalms away.'):format(distance);
end

function app.in_range()
    if (memory():GetParty():GetMemberZone(0) ~= data.NPC_ZONE) then return false; end
    local index, distance = find_npc();
    return index ~= nil and distance <= core.RANGE;
end

function app.ready()
    if (not state.bags) then scan(true); end
    if (state.ready_at ~= state.scanned) then
        state.ready_at, state.ready_list = state.scanned, core.ready(data, state.bags, options.goals);
    end
    return state.ready_list;
end
function app.mob(name) return mobs[name]; end
function app.mob_id(name) return dbids[name]; end
function app.has_key_item(id) return memory():GetPlayer():HasKeyItem(id); end
function app.wiki(name) ashita.misc.open_url(links.bgwiki(name)); end
function app.fandom(name) ashita.misc.open_url(links.fandom(name)); end
function app.database(id) ashita.misc.open_url(links.item(id)); end
function app.mob_database(id) ashita.misc.open_url(links.mob(id)); end

local function position(index)
    local entity = memory():GetEntity();
    return entity:GetLocalPositionX(index), entity:GetLocalPositionY(index);
end

-- Distance and direction to a { east, north } point, when you are in that zone.
function app.to_point(zone, point)
    if (memory():GetParty():GetMemberZone(0) ~= data.ZONE_IDS[zone]) then return nil; end
    local x, y = position(my_index());
    local distance, way = core.bearing(x, y, point[1], point[2]);
    return ('%.0f yalms %s'):format(distance, way);
end

-- Where a living monster of this name is, if your client can see it.
function app.find(name, zone)
    if (memory():GetParty():GetMemberZone(0) ~= data.ZONE_IDS[zone]) then return nil; end
    local entity, best = memory():GetEntity(), nil;
    local x, y = position(my_index());
    for i = 0, 0x3FF do
        if (entity:GetRawEntity(i) ~= nil and entity:GetName(i) == name and entity:GetHPPercent(i) > 0
            and bit.band(entity:GetRenderFlags0(i), 0x200) == 0x200) then
            local distance, way = core.bearing(x, y, position(i));
            if (not best or distance < best.distance) then
                best = { distance = distance, way = way, hp = entity:GetHPPercent(i) };
            end
        end
    end
    if (best) then return ('%.0f yalms %s, HP %d%%'):format(best.distance, best.way, best.hp); end
    return 'not visible from here';
end

-- The trade that would be sent now, or nil and why not.
function app.can_trade(r)
    if (memory():GetParty():GetMemberZone(0) ~= data.NPC_ZONE) then return nil, 'you are not in the Mog Garden'; end
    local index, distance = find_npc();
    if (not index) then return nil, 'the Exchange NPC is not here (target it and type /sk npc)'; end
    if (distance > core.RANGE) then return nil, ('walk closer to the Exchange NPC (%.1f yalms)'):format(distance); end
    if (memory():GetEntity():GetStatus(my_index()) ~= 0) then return nil, 'you are busy'; end
    local plan, why = core.plan_trade(state.bags or read_bags(), r);
    if (not plan) then return nil, why; end
    return plan, nil, index;
end

function app.prepare(r)
    scan(true);
    local plan, why = app.can_trade(r);
    if (not plan) then say('Cannot trade: ' .. why .. '.'); return; end
    state.confirming = plan;
    local parts = {};
    for _, item in ipairs(plan.items) do parts[#parts + 1] = ('%s x%d'):format(app.name(item.id), item.count); end
    say(('Trade %s for %s? Press Confirm or type /sk confirm.'):format(table.concat(parts, ', '), app.result_name(r)));
    if (plan.augmented) then say('WARNING: an item in this trade is augmented; the augments will be lost.'); end
end

-- Sends the one trade that was shown, and only if nothing changed since.
function app.confirm()
    local shown = state.confirming;
    if (not shown or state.pending) then say('Nothing to confirm.'); return; end
    state.confirming = nil;
    scan(true);
    local r = data.recipes[shown.key];
    local plan, why, index = app.can_trade(r);
    if (not plan) then say('Not sent: ' .. why .. '.'); return; end
    if (not core.same_plan(shown, plan)) then say('Not sent: your inventory changed. Check the list again.'); return; end
    local packet = core.trade_packet(npc_id(), index, plan.items);
    AshitaCore:GetPacketManager():AddOutgoingPacket(0x36, packet);
    state.pending = { key = r.key, before = core.have(state.totals, r.result), at = os.clock() };
    say('Trade sent for ' .. app.result_name(r) .. '.');
end

local function check_result()
    local p = state.pending;
    if (not p) then return; end
    scan(os.clock() - state.scanned > 0.5);
    local r = data.recipes[p.key];
    if (core.have(state.totals, r.result) > p.before) then
        state.pending = nil;
        say('Received ' .. app.result_name(r) .. '.');
    elseif (os.clock() - p.at > RESULT_WAIT) then
        state.pending = nil;
        say(('%s has not arrived. Check your inventory; nothing is sent again by itself.'):format(app.result_name(r)));
    end
end

local SLOT_NAMES = { head = 1, body = 2, hands = 3, legs = 4, feet = 5 };
local TIER_NAMES = { ['+1'] = '+1', ['1'] = '+1', ['+2'] = '+2', ['2'] = '+2', af2 = 'af2', relic = 'af2' };

-- "war head +1" -> recipe
local function parse_piece(args, first)
    local job, slot, tier = args[first], SLOT_NAMES[(args[first + 1] or ''):lower()], TIER_NAMES[(args[first + 2] or ''):lower()];
    if (not job or not slot or not tier) then return nil; end
    return data.recipes[('%s:%s:%d'):format(tier, job:upper(), slot)];
end

-- "death penalty 80" -> recipe. At Lv75 the method you can trade now is picked.
local function parse_weapon(args, first)
    local words = {};
    for i = first, #args - 1 do words[#words + 1] = args[i]:lower(); end
    local name, level = table.concat(words), args[#args];
    for _, kind in ipairs({ 'relic', 'mythic' }) do
        local key = ('%s:%s:%s'):format(kind, name, level or '');
        if (data.recipes[key]) then return data.recipes[key]; end
        local a, b = data.recipes[key .. 'a'], data.recipes[key .. 'b'];
        if (a) then return (core.status(data, app.totals(), b) == 'ready') and b or a; end
    end
end

ashita.events.register('command', 'command_cb', function (e)
    local args = e.command:args();
    if (#args == 0 or not args[1]:any('/sk', '/sealkeeper')) then return; end
    e.blocked = true;
    local cmd = (args[2] or 'ui'):lower();
    if (cmd == 'ui') then
        ui.is_open[1] = not ui.is_open[1];
    elseif (cmd == 'npc') then
        local index = memory():GetTarget():GetTargetIndex(0);
        if (index == 0 or memory():GetParty():GetMemberZone(0) ~= data.NPC_ZONE) then
            say('Target the Exchange NPC in the Mog Garden first.');
        else
            options.npc_id = memory():GetEntity():GetServerId(index);
            settings.save();
            say(('Exchange NPC set to %s (%d).'):format(memory():GetEntity():GetName(index), options.npc_id));
        end
    elseif (cmd == 'confirm') then
        app.confirm();
    elseif (cmd == 'cancel') then
        app.cancel();
    elseif (cmd == 'announce') then
        options.announce = (args[3] or 'on'):lower() ~= 'off';
        settings.save();
        say('Announcements ' .. (options.announce and 'on.' or 'off.'));
    elseif (cmd == 'icons') then
        -- 3110 is the first seal.
        icons.diagnose(tonumber(args[3]) or 3110, say);
    elseif (cmd == 'slips') then
        -- What the client holds for each slip, to compare with what was stored.
        scan(true);
        local slips, found = require('slips'), false;
        for container, name in pairs(core.BAG_NAMES) do
            for _, item in ipairs(state.bags[container] or {}) do
                local slip = slips[item.id];
                if (slip) then
                    found = true;
                    local stored = item.extra and core.on_slip(slip, item.extra) or {};
                    say(('Storage slip %02d in %s: %d tracked-set piece(s) stored.'):format(slip.number, name, #stored));
                    for _, id in ipairs(stored) do say('  ' .. app.name(id)); end
                end
            end
        end
        if (not found) then say('No storage slip 7, 8, 9, 10 or 13 in your bags.'); end
    elseif (cmd == 'status') then
        say(app.npc_text());
        for _, n in ipairs(core.needs(data, app.totals(), options.goals)) do
            say(('%s %d/%d'):format(app.name(n.id), n.have, n.need));
        end
    elseif (cmd == 'trade' or cmd == 'track' or cmd == 'untrack') then
        local r = parse_piece(args, 3) or parse_weapon(args, 3);
        if (not r) then
            say(('Use: /sk %s <job> <head|body|hands|legs|feet> <+1|+2|af2>, or /sk %s <weapon> <level>'):format(cmd, cmd));
        elseif (cmd == 'trade') then
            app.prepare(r);
        else
            app.track(r.key, cmd == 'track');
            say(('%s %s.'):format(cmd == 'track' and 'Tracking' or 'No longer tracking', app.result_name(r)));
        end
    else
        say('/sk | slips | icons | status | track|untrack|trade <job> <slot> <+1|+2|af2> or <weapon> <level> | confirm | cancel | npc | announce on|off');
    end
end);

ashita.events.register('packet_in', 'packet_in_cb', function (e)
    -- Zone change: an unconfirmed trade is dropped.
    if (e.id == 0x000A) then state.confirming, state.seen = nil, nil; end
end);

ashita.events.register('d3d_present', 'present_cb', function ()
    if (memory():GetParty():GetMemberIsActive(0) == 0 or memory():GetPlayer():GetMainJob() == 0) then return; end
    check_result();
    if (ui.is_open[1] or next(options.goals) or app.in_range()) then scan(false); end
    ui.render(app);
end);

settings.register('settings', 'sealkeeper_settings', function (s)
    if (s) then
        options = s;
        state.totals, state.bags, state.seen, state.confirming, state.pending = nil, nil, nil, nil, nil;
    end
end);

ashita.events.register('load', 'load_cb', function ()
    say('Loaded. /sk opens the window.');
end);
