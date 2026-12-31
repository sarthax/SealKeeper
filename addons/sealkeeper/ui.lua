-- The window. Draws only; actions go through the app table from sealkeeper.lua.
local imgui = require('imgui');
local core = require('core');
local data = require('data');
local icons = require('icons');

local ui = { is_open = { false }, tier = 1, job = 1, slot = 1, want_tab = nil, mob = nil,
             kind = 'relic', view = 'relic', base = false, weapon = { relic = 1, mythic = 1 } };

local GREEN  = { 0.45, 0.85, 0.45, 1.0 };
local YELLOW = { 0.95, 0.80, 0.30, 1.0 };
local RED    = { 0.95, 0.40, 0.40, 1.0 };
local BLUE   = { 0.45, 0.70, 1.00, 1.0 };
local GREY   = { 0.60, 0.60, 0.60, 1.0 };

local STATUS = {
    done = { GREEN, 'done' }, ready = { BLUE, 'READY' }, stored = { YELLOW, 'stored' },
    partial = { YELLOW, 'partial' }, none = { GREY, '-' },
};

local function wrapped(colour, text)
    imgui.PushTextWrapPos(0);
    imgui.TextColored(colour, text);
    imgui.PopTextWrapPos();
end

-- The item's picture, with what follows on the same line.
local function icon(id) icons.draw(imgui, id, 16); end

local function tier_buttons()
    for i, t in ipairs(data.TIERS) do
        if (i > 1) then imgui.SameLine(); end
        if (imgui.Button(((ui.tier == i) and '* ' or '') .. t.label .. '##sk_tier')) then ui.tier = i; end
    end
end

local function current() return data.recipes[('%s:%s:%d'):format(data.TIERS[ui.tier].key, data.JOBS[ui.job], ui.slot)]; end

local LEVELS = { 75, 80, 85, 90 };

-- One cell: where the step that makes this level of the weapon stands.
local function weapon_cell(app, i, level)
    local totals = app.totals();
    local w, best, tracked = data[ui.view][i], nil, false;
    for _, r in ipairs(w) do
        if (r.level == level) then
            local st = core.status(data, totals, r);
            if (not best or st == 'ready' or st == 'done') then best = st; end
            tracked = tracked or app.goals()[r.key] == true;
        end
    end
    -- the Lv75 relic is bought elsewhere, so it has no step here: only whether it is owned
    if (not best) then
        local first = w[1];
        local owned = core.have(totals, first.base) > 0 or core.done(data, totals, first);
        for _, id in ipairs(first.later) do owned = owned or core.have(totals, id) > 0; end
        best = owned and 'done' or 'none';
    end
    local st = STATUS[best];
    imgui.PushStyleColor(ImGuiCol_Text, st[1]);
    local text = (tracked and '* ' or '') .. st[2];
    if (imgui.Selectable(('%s##sk_%s%d_%d'):format(text, ui.view, i, level))) then
        ui.kind, ui.weapon[ui.view], ui.want_tab = ui.view, i, 'Weapons';
    end
    imgui.PopStyleColor();
end

local function weapon_grid(app)
    wrapped(GREY, 'Click a cell to open that weapon.  * = tracked.');
    if (imgui.BeginTable('sk_wgrid', 5, bit.bor(ImGuiTableFlags_Borders, ImGuiTableFlags_RowBg))) then
        imgui.TableSetupColumn((ui.view == 'mythic') and 'Weapon (job)' or 'Weapon');
        for _, level in ipairs(LEVELS) do imgui.TableSetupColumn('Lv' .. level); end
        imgui.TableHeadersRow();
        for i, w in ipairs(data[ui.view]) do
            imgui.TableNextRow();
            imgui.TableNextColumn();
            icon(w[#w].result);
            imgui.Text((ui.view == 'mythic') and ('%s (%s)'):format(w.name, data.JOBS[i]) or w.name);
            for _, level in ipairs(LEVELS) do
                imgui.TableNextColumn();
                weapon_cell(app, i, level);
            end
        end
        imgui.EndTable();
    end
end

local BASE = { owned = { GREEN, 'owned' }, slip = { GREEN, 'slip %02d' }, none = { GREY, '-' } };

-- Which unupgraded Empyrean pieces are held or stored.
local function base_grid(app)
    wrapped(GREY, 'The Empyrean pieces before +1. Click a cell to open its +1 turn-in.');
    if (imgui.BeginTable('sk_bgrid', 6, bit.bor(ImGuiTableFlags_Borders, ImGuiTableFlags_RowBg))) then
        imgui.TableSetupColumn('Job');
        for _, s in ipairs(data.SLOTS) do imgui.TableSetupColumn(s); end
        imgui.TableHeadersRow();
        for j, job in ipairs(data.JOBS) do
            imgui.TableNextRow();
            imgui.TableNextColumn(); imgui.Text(job .. ' ' .. data.SETS[job]);
            for s = 1, 5 do
                imgui.TableNextColumn();
                local r = data.recipes[('+1:%s:%d'):format(job, s)];
                local state, number = core.base_state(data, app.totals(), r);
                local st = BASE[state];
                icon(r.base);
                imgui.PushStyleColor(ImGuiCol_Text, st[1]);
                if (imgui.Selectable(st[2]:format(number or 0) .. '##sk_base' .. r.key)) then
                    ui.tier, ui.job, ui.slot, ui.want_tab = 1, j, s, 'Piece';
                end
                imgui.PopStyleColor();
            end
        end
        imgui.EndTable();
    end
end

local function armor_grid(app)
    if (imgui.Button((ui.base and '* ' or '') .. 'Empyrean base##sk_base')) then ui.base = true; end
    imgui.SameLine();
    for i, t in ipairs(data.TIERS) do
        if (i > 1) then imgui.SameLine(); end
        if (imgui.Button(((not ui.base and ui.tier == i) and '* ' or '') .. t.label .. '##sk_grid_tier')) then
            ui.tier, ui.base = i, false;
        end
    end
    if (ui.base) then base_grid(app); return; end
    wrapped(GREY, 'Click a cell to open that piece.  * = tracked.');
    if (imgui.BeginTable('sk_grid', 6, bit.bor(ImGuiTableFlags_Borders, ImGuiTableFlags_RowBg))) then
        imgui.TableSetupColumn('Job');
        for _, s in ipairs(data.SLOTS) do imgui.TableSetupColumn(s); end
        imgui.TableHeadersRow();
        for j, job in ipairs(data.JOBS) do
            imgui.TableNextRow();
            imgui.TableNextColumn();
            imgui.Text((data.TIERS[ui.tier].key == 'af2') and job or (job .. ' ' .. data.SETS[job]));
            for s = 1, 5 do
                imgui.TableNextColumn();
                local r = data.recipes[('%s:%s:%d'):format(data.TIERS[ui.tier].key, job, s)];
                local st = STATUS[core.status(data, app.totals(), r)];
                local m = r.materials[1];
                local text = st[2];
                if (st[2] == 'partial' or st[2] == '-') then
                    local n = core.have(app.totals(), m.id);
                    if (n > 0) then text = ('%d/%d'):format(n, m.qty); end
                end
                if (st[2] == 'done') then
                    local _, slip = core.owned(data, app.totals(), r);
                    if (slip) then text = ('slip %02d'):format(slip); end
                end
                if (app.goals()[r.key]) then text = '* ' .. text; end
                icon(r.result);
                imgui.PushStyleColor(ImGuiCol_Text, st[1]);
                if (imgui.Selectable(text .. '##sk_' .. r.key)) then ui.job, ui.slot, ui.want_tab = j, s, 'Piece'; end
                imgui.PopStyleColor();
            end
        end
        imgui.EndTable();
    end
end

local function overview_tab(app)
    if (imgui.CollapsingHeader('Armor##sk_armor')) then armor_grid(app); end
    if (imgui.CollapsingHeader('Weapons##sk_weapons')) then
        for i, v in ipairs({ { 'relic', 'Relic' }, { 'mythic', 'Mythic' } }) do
            if (i > 1) then imgui.SameLine(); end
            if (imgui.Button(((ui.view == v[1]) and '* ' or '') .. v[2] .. '##sk_view')) then ui.view = v[1]; end
        end
        weapon_grid(app);
    end
end

local function link_buttons(app, title, item_id, id)
    if (imgui.SmallButton('BG##' .. id)) then app.wiki(title); end
    imgui.SameLine();
    if (imgui.SmallButton('FFXIclopedia##' .. id)) then app.fandom(title); end
    if (item_id) then
        imgui.SameLine();
        if (imgui.SmallButton('DB##' .. id)) then app.database(item_id); end
    elseif (app.mob_id(title)) then
        imgui.SameLine();
        if (imgui.SmallButton('DB##' .. id)) then app.mob_database(app.mob_id(title)); end
    end
end

local function open_mob(name) ui.mob, ui.want_tab = name, 'Monster'; end

local function monster_line(app, s, id)
    local info = data.NMS[s.name];
    if (imgui.SmallButton(s.name .. '##' .. id)) then open_mob(s.name); end
    imgui.SameLine();
    link_buttons(app, s.name, nil, id .. s.name);
    imgui.SameLine();
    imgui.Text(('%s%s, conflux %d, %s'):format(s.rank and ('rank ' .. s.rank .. ' - ') or '', info.zone, info.conflux, info.pos));
    if (info.note) then imgui.Indent(); wrapped(YELLOW, info.note); imgui.Unindent(); end
end

local function trade_box(app, r)
    local pending = app.pending();
    if (pending) then imgui.TextColored(YELLOW, 'Waiting for the trade result...'); return; end
    local shown = app.confirming();
    if (shown and shown.key == r.key) then
        imgui.TextColored(YELLOW, 'This will trade to the Exchange NPC:');
        for _, item in ipairs(shown.items) do
            icon(item.id);
            imgui.Text(('%s x%d'):format(app.name(item.id), item.count));
        end
        imgui.Text('to receive: ' .. app.result_name(r));
        if (shown.augmented) then wrapped(RED, 'An item in this trade is AUGMENTED. The augments will be lost.'); end
        if (imgui.Button('Confirm trade##sk')) then app.confirm(); end
        imgui.SameLine();
        if (imgui.Button('Cancel##sk')) then app.cancel(); end
        return;
    end
    local plan, why = app.can_trade(r);
    if (plan) then
        if (imgui.Button('Trade...##sk_' .. r.key)) then app.prepare(r); end
    else
        wrapped(GREY, 'Cannot trade: ' .. why);
    end
end

local function piece_tab(app)
    tier_buttons();
    imgui.SetNextItemWidth(90);
    if (imgui.BeginCombo('Job##sk', data.JOBS[ui.job])) then
        for j, job in ipairs(data.JOBS) do
            if (imgui.Selectable(job .. '##sk_job', ui.job == j)) then ui.job = j; end
        end
        imgui.EndCombo();
    end
    for s, name in ipairs(data.SLOTS) do
        imgui.SameLine();
        if (imgui.Button(((ui.slot == s) and '* ' or '') .. name .. '##sk_slot')) then ui.slot = s; end
    end

    local r, totals = current(), app.totals();
    local tracked = { app.goals()[r.key] == true };
    if (imgui.Checkbox('Track this piece (adds it to the Hunt list)##sk', tracked)) then app.track(r.key, tracked[1]); end
    imgui.Separator();

    local done = core.done(data, totals, r);
    icon(r.result);
    imgui.TextColored(done and GREEN or GREY, ('Result: %s%s'):format(app.name(r.result), done and ' (owned)' or ''));
    if (done) then
        local id = core.owned(data, totals, r);
        if (id) then
            wrapped(GREEN, ('Held in: %s'):format(core.where(totals, id)));
        end
    end
    local base = core.have(totals, r.base) > 0;
    icon(r.base);
    imgui.TextColored(base and GREEN or RED, ('Base: %s - %s'):format(app.name(r.base), core.where(totals, r.base)));
    if (not base and not done) then wrapped(GREY, 'Get it from: ' .. r.base_source); end

    for _, m in ipairs(r.materials) do
        local n = core.have(totals, m.id);
        icon(m.id);
        imgui.TextColored(n >= m.qty and GREEN or YELLOW, ('%s  %d/%d'):format(app.name(m.id), n, m.qty));
        imgui.SameLine();
        link_buttons(app, app.name(m.id), m.id, 'sk_m' .. m.id);
        if (n > 0) then wrapped(GREY, 'Held in: ' .. core.where(totals, m.id)); end
        if (m.where) then wrapped(GREY, 'Drops in ' .. m.where); end
        if (m.craft) then
            wrapped(GREY, ('Crafted (Clothcraft 1) from %s - %s'):format(app.name(m.craft.id), core.where(totals, m.craft.id)));
            monster_line(app, { name = m.craft.nm }, 'sk_craft');
        end
        for _, s in ipairs(m.sources) do monster_line(app, s, 'sk_src'); end
    end

    imgui.Separator();
    trade_box(app, r);
end

-- Each tracked turn-in with a button that stops tracking it.
local function tracked_list(app, list, id)
    local totals = app.totals();
    for _, r in ipairs(list) do
        if (imgui.SmallButton('Remove##' .. id .. r.key)) then app.track(r.key, false); end
        imgui.SameLine();
        icon(r.result);
        local done = core.done(data, totals, r);
        imgui.TextColored(done and GREEN or GREY, app.result_name(r) .. (done and ' (owned)' or ''));
    end
end

-- The monsters of each zone. `tag` keeps the buttons of a monster listed twice apart.
local function zone_list(app, zones, tag)
    for _, z in ipairs(zones) do
        imgui.TextColored(BLUE, z.zone);
        for _, entry in ipairs(z.nms) do
            local parts = {};
            for _, d in ipairs(entry.drops) do
                parts[#parts + 1] = ('%s (need %d%s)'):format(app.name(d.id), d.short, d.rank and (', rank ' .. d.rank) or '');
            end
            local id = tag .. entry.name;
            if (imgui.SmallButton(entry.name .. '##sk_hunt' .. tag)) then open_mob(entry.name); end
            imgui.SameLine();
            link_buttons(app, entry.name, nil, 'sk_hunt' .. id);
            imgui.SameLine();
            imgui.TextWrapped(('c%d %s: %s'):format(entry.info.conflux, entry.info.pos, table.concat(parts, '; ')));
            if (entry.info.note) then imgui.Indent(); wrapped(GREY, entry.info.note); imgui.Unindent(); end
        end
    end
end

local SORTS = { { 'zone', 'Zone' }, { 'seal', 'Seal / item' }, { 'job', 'Job' } };

-- Where to hunt: by zone, or by zone within each needed item or each job.
local function hunt_list(app, totals, needs)
    imgui.Text('Sort by');
    for _, s in ipairs(SORTS) do
        imgui.SameLine();
        if (imgui.Button(((app.hunt_sort() == s[1]) and '* ' or '') .. s[2] .. '##sk_sort')) then app.set_hunt_sort(s[1]); end
    end
    local sort = app.hunt_sort();
    if (sort == 'seal') then
        for _, n in ipairs(needs) do
            local zones = core.hunt(data, totals, { n });
            if (#zones > 0) then
                imgui.Separator();
                icon(n.id);
                imgui.TextColored(YELLOW, ('%s  %d/%d'):format(app.name(n.id), n.have, n.need));
                zone_list(app, zones, '_i' .. n.id);
            end
        end
    elseif (sort == 'job') then
        for _, group in ipairs(core.needs_by_job(data, totals, app.goals())) do
            local zones = core.hunt(data, totals, group.needs);
            if (#zones > 0) then
                imgui.Separator();
                imgui.TextColored(YELLOW, group.job);
                zone_list(app, zones, '_j' .. group.job);
            end
        end
    else
        zone_list(app, core.hunt(data, totals, needs), '');
    end
end

local function hunt_tab(app)
    local totals = app.totals();
    local tracked = core.tracked(data, app.goals());
    if (#tracked == 0) then
        wrapped(GREY, 'Nothing tracked. Tick "Track" on the Piece or Weapons tab.');
        return;
    end
    imgui.TextColored(BLUE, 'Tracking');
    tracked_list(app, tracked, 'sk_untrack');
    if (#tracked > 1 and imgui.SmallButton('Remove all##sk_untrack')) then
        for _, r in ipairs(tracked) do app.track(r.key, false); end
    end
    imgui.Separator();
    local needs = core.needs(data, totals, app.goals());
    for _, n in ipairs(needs) do
        icon(n.id);
        imgui.TextColored(n.short == 0 and GREEN or YELLOW, ('%s  %d/%d'):format(app.name(n.id), n.have, n.need));
        if (n.material.where and n.short > 0) then imgui.SameLine(); imgui.TextColored(GREY, n.material.where); end
    end
    local gil = core.gil_needed(data, totals, app.goals());
    if (gil > 0) then imgui.TextColored(totals.gil >= gil and GREEN or YELLOW, ('Gil  %d/%d'):format(totals.gil, gil)); end
    imgui.Separator();
    hunt_list(app, totals, needs);
end

local function weapon_step(app, r)
    local totals = app.totals();
    imgui.Separator();
    local done = core.done(data, totals, r);
    local method = r.key:find(':75a$') and ' (byne bills and silverpieces)' or (r.key:find(':75b$') and ' (alexandrite)' or '');
    icon(r.result);
    imgui.TextColored(done and GREEN or BLUE, app.result_name(r) .. method .. (done and ' - owned' or ''));
    if (done) then return; end

    if (r.base) then
        local got = core.have(totals, r.base) > 0;
        icon(r.base);
        imgui.TextColored(got and GREEN or RED, ('Weapon to trade: %s - %s'):format(app.name(r.base), core.where(totals, r.base)));
        if (not got) then wrapped(GREY, 'Get it from ' .. r.base_source .. '.'); end
    end
    for _, m in ipairs(r.materials) do
        local n = core.have(totals, m.id);
        icon(m.id);
        imgui.TextColored(n >= m.qty and GREEN or YELLOW, ('%s  %d/%d'):format(app.name(m.id), n, m.qty));
        imgui.SameLine();
        link_buttons(app, app.name(m.id), m.id, 'sk_w' .. r.key .. m.id);
        if (n > 0) then wrapped(GREY, 'Held in: ' .. core.where(totals, m.id)); end
        if (m.where) then wrapped(GREY, 'Source: ' .. m.where); end
        if (r.tier == 'mythic' and r.level == 90) then
            imgui.Text('Pandemonium Warden');
            imgui.SameLine();
            link_buttons(app, 'Pandemonium Warden', nil, 'sk_pw' .. r.key);
        end
    end
    imgui.TextColored(totals.gil >= r.gil and GREEN or YELLOW, ('Gil  %d/%d'):format(totals.gil, r.gil));

    local tracked = { app.goals()[r.key] == true };
    if (imgui.Checkbox('Track##sk_t' .. r.key, tracked)) then app.track(r.key, tracked[1]); end
    trade_box(app, r);
end

local function weapons_tab(app)
    for i, kind in ipairs({ 'relic', 'mythic' }) do
        if (i > 1) then imgui.SameLine(); end
        local label = (kind == 'relic') and 'Relic' or 'Mythic';
        if (imgui.Button(((ui.kind == kind) and '* ' or '') .. label .. '##sk_kind')) then ui.kind = kind; end
    end
    local list = data[ui.kind];
    local chosen = list[ui.weapon[ui.kind]];
    local function label(w, i) return (ui.kind == 'mythic') and (w.name .. ' (' .. data.JOBS[i] .. ')') or w.name; end
    imgui.SetNextItemWidth(220);
    if (imgui.BeginCombo('Weapon##sk', label(chosen, ui.weapon[ui.kind]))) then
        for i, w in ipairs(list) do
            if (imgui.Selectable(label(w, i) .. '##sk_weapon', ui.weapon[ui.kind] == i)) then ui.weapon[ui.kind] = i; end
        end
        imgui.EndCombo();
    end
    icon(chosen[#chosen].result);
    link_buttons(app, chosen.name, chosen[#chosen].result, 'sk_weapon_link');
    wrapped(RED, 'The gil amount picks the weapon. Check the list before you confirm.');
    for _, r in ipairs(chosen) do weapon_step(app, r); end

    if (ui.kind == 'mythic') then
        imgui.Separator();
        imgui.TextColored(BLUE, 'Tier IV ZNM trophy for 1 Mog Kupon A-Lum');
        for _, r in ipairs(data.trophies) do
            icon(r.base);
            imgui.Text(('%s: %s - from %s'):format(app.name(r.base), core.where(app.totals(), r.base), r.monster));
            imgui.SameLine();
            link_buttons(app, r.monster, nil, 'sk_znm' .. r.key);
            if (core.have(app.totals(), r.base) > 0) then trade_box(app, r); end
        end
    end
end

-- Count, with the bags on hover.
local function count_cell(app, id, label)
    local totals = app.totals();
    local all, here = core.have(totals, id), core.free(totals, id);
    local text = label or '';
    if (all == 0) then text = text .. '-';
    elseif (here == all) then text = text .. tostring(all);
    else text = text .. ('%d (%d stored)'):format(all, all - here); end
    icon(id);
    imgui.TextColored(all == 0 and GREY or (here == all and GREEN or YELLOW), text);
    if (imgui.IsItemHovered()) then imgui.SetTooltip(app.name(id) .. ': ' .. core.where(totals, id)); end
end

local function grid(id, first, columns, rows, cell)
    if (imgui.BeginTable(id, #columns + 1, bit.bor(ImGuiTableFlags_Borders, ImGuiTableFlags_RowBg))) then
        imgui.TableSetupColumn(first);
        for _, c in ipairs(columns) do imgui.TableSetupColumn(c); end
        imgui.TableHeadersRow();
        for i, row in ipairs(rows) do
            imgui.TableNextRow();
            imgui.TableNextColumn(); imgui.Text(row);
            for k = 1, #columns do imgui.TableNextColumn(); cell(i, k); end
        end
        imgui.EndTable();
    end
end

local ORBS = { 'Vision (head)', 'Ardor (body)', 'Wieldance (hands)', 'Balance (legs)', 'Voyage (feet)' };

local function counts_tab(app)
    wrapped(GREY, 'Totals across inventory, satchel, sack, case, safe, storage, locker and wardrobes. Hover a number to see where it is.');
    imgui.TextColored(BLUE, '+2 items');
    grid('sk_orbs', 'Type', data.KINDS, ORBS, function (s, k) count_cell(app, 3210 + (s - 1) * 4 + k - 1); end);
    imgui.TextColored(BLUE, '+1 seals');
    grid('sk_seals', 'Job', data.SLOTS, data.JOBS, function (j, s)
        count_cell(app, 3110 + (s - 1) * 20 + j - 1);
        if (s == 5) then
            local craft = data.recipes[('+1:%s:5'):format(data.JOBS[j])].materials[1].craft;
            if (core.have(app.totals(), craft.id) > 0) then imgui.SameLine(); count_cell(app, craft.id, '+ing '); end
        end
    end);
    imgui.TextColored(BLUE, 'Relic +2 items');
    for i = 0, 4 do count_cell(app, 3493 + i, app.name(3493 + i) .. ': '); end
    imgui.TextColored(BLUE, 'Weapon exchange items');
    for _, id in ipairs(data.CURRENCIES) do count_cell(app, id, app.name(id) .. ': '); end
    imgui.Text(('Gil: %d'):format(app.totals().gil));
end

local function pop_text(app, info, mob, pop)
    if (pop.pos) then
        local way = app.to_point(info.zone, pop.pos);
        imgui.Text('??? to check' .. (way and (': ' .. way) or ' (enter the zone for distance)'));
    end
    for _, item in ipairs(pop.items) do
        local n = core.have(app.totals(), item.id);
        icon(item.id);
        imgui.TextColored(n > 0 and GREEN or YELLOW, ('Trade to the ???: %s (you have %d)'):format(app.name(item.id), n));
        imgui.SameLine();
        link_buttons(app, app.name(item.id), item.id, 'sk_pop' .. item.id);
        if (#item.from > 0) then
            imgui.Indent();
            for _, name in ipairs(item.from) do
                wrapped(GREY, 'Dropped by ' .. name);
                imgui.SameLine();
                link_buttons(app, name, nil, 'sk_from' .. item.id .. name);
            end
            imgui.Unindent();
        end
    end
    for _, ki in ipairs(pop.keyitems) do
        local got = app.has_key_item(ki.id);
        imgui.TextColored(got and GREEN or YELLOW, ('Key item: %s - %s'):format(ki.name, got and 'you have it' or 'missing'));
        imgui.SameLine();
        link_buttons(app, ki.name, nil, 'sk_ki' .. ki.id);
    end
end

local function monster_tab(app)
    local info = ui.mob and data.NMS[ui.mob];
    if (not info) then wrapped(GREY, 'Click a monster name on the Piece or Hunt tab.'); return; end
    local mob = app.mob(ui.mob);
    imgui.TextColored(BLUE, ui.mob);
    imgui.SameLine();
    link_buttons(app, ui.mob, nil, 'sk_mob');

    local wanted = core.tracked(data, app.goals(), ui.mob);
    if (#wanted > 0) then
        imgui.Separator();
        imgui.TextColored(BLUE, 'Tracked pieces that need this monster');
        tracked_list(app, wanted, 'sk_mobuntrack');
    end

    imgui.Separator();
    imgui.TextColored(GREEN, 'Getting there');
    imgui.Text(('%s, conflux %d, map %s'):format(info.zone, info.conflux, info.pos));
    if (info.note) then wrapped(YELLOW, info.note); end
    local seen = app.find(ui.mob, info.zone);
    if (seen) then imgui.TextColored(seen == 'not visible from here' and GREY or GREEN, 'Monster now: ' .. seen); end
    if (mob and #mob.pops > 0) then
        for _, pop in ipairs(mob.pops) do pop_text(app, info, mob, pop); end
    else
        wrapped(GREY, 'No ??? pop is recorded in the server source; check the map position and the wiki.');
        local way = mob and mob.spawn and app.to_point(info.zone, mob.spawn);
        if (way) then imgui.Text('Recorded spawn point: ' .. way); end
    end

    if (not mob) then return; end
    imgui.Separator();
    imgui.TextColored(GREEN, 'Fighting it');
    imgui.Text(('%s (%s), %s%s'):format(mob.family or '?', mob.kind or '?', mob.job,
        mob.level and (', level ' .. mob.level) or ''));
    local senses = (mob.detects and #mob.detects > 0) and table.concat(mob.detects, ', ') or 'unknown';
    wrapped(GREY, ('%s; senses: %s%s'):format(mob.aggro and 'Aggressive' or 'Not aggressive', senses,
        mob.true_sense and ' (true sense)' or ''));
    if (mob.weak and #mob.weak > 0) then wrapped(GREEN, 'Takes more damage from: ' .. table.concat(mob.weak, ', ')); end
    if (mob.resists and #mob.resists > 0) then wrapped(RED, 'Resists: ' .. table.concat(mob.resists, ', ')); end
    if (#mob.moves > 0) then wrapped(YELLOW, 'TP moves: ' .. table.concat(mob.moves, ', ')); end
    wrapped(GREY, 'From the local server source. Valhalla may differ; the wiki buttons have retail strategy.');
end

local function log_tab(app)
    wrapped(GREY, app.npc_text());
    imgui.Separator();
    for _, line in ipairs(app.log) do imgui.TextWrapped(line); end
end

-- Shown beside the Exchange NPC whenever something can be traded, even with the window closed.
local function quick_panel(app)
    if (ui.is_open[1] or not app.in_range()) then return; end
    local ready = app.ready();
    if (#ready == 0 and not app.pending()) then return; end
    imgui.SetNextWindowPos({ 300, 200 }, ImGuiCond_FirstUseEver);
    if (imgui.Begin('Exchange NPC##sk_quick', nil, ImGuiWindowFlags_AlwaysAutoResize)) then
        local shown = app.confirming();
        if (app.pending()) then
            imgui.TextColored(YELLOW, 'Waiting for the trade result...');
        elseif (shown) then
            trade_box(app, data.recipes[shown.key]);
        else
            for i, r in ipairs(ready) do
                if (i > 8) then break; end
                if (imgui.Button(('Trade for %s##sk_q%s'):format(app.result_name(r), r.key))) then app.prepare(r); end
            end
            if (imgui.SmallButton('Open SealKeeper##sk_q')) then ui.is_open[1] = true; end
        end
    end
    imgui.End();
end

function ui.render(app)
    quick_panel(app);
    if (not ui.is_open[1]) then return; end
    imgui.SetNextWindowSize({ 640, 520 }, ImGuiCond_FirstUseEver);
    if (imgui.Begin('SealKeeper', ui.is_open)) then
        if (imgui.BeginTabBar('sk_tabs')) then
            local want = ui.want_tab;
            ui.want_tab = nil;
            for _, tab in ipairs({ { 'Overview', overview_tab }, { 'Piece', piece_tab }, { 'Weapons', weapons_tab }, { 'Counts', counts_tab }, { 'Hunt', hunt_tab },
                { 'Monster', monster_tab }, { 'Log', log_tab } }) do
                if (imgui.BeginTabItem(tab[1], nil, (want == tab[1]) and ImGuiTabItemFlags_SetSelected or 0)) then
                    tab[2](app);
                    imgui.EndTabItem();
                end
            end
            imgui.EndTabBar();
        end
    end
    imgui.End();
end

return ui;
