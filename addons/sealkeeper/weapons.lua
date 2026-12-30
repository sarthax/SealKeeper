-- Relic and mythic weapon exchanges, from the Valhalla wiki page exchange_vendor.
-- Item IDs from the local server source. The gil amount picks the weapon.
return function (data, add)
    local ALEXANDRITE, KINDRED_SEAL, KINDRED_CREST, HIGH_CREST = 2488, 1127, 2955, 2956;
    local BYNE_100, SILVERPIECE, KUPON_LUM = 1456, 1453, 2736;

    local function mat(id, qty, where) return { id = id, qty = qty, sources = {}, where = where }; end

    -- name, then item IDs at Lv75, 80, 85, 90. The order gives the gil: 50000 + n.
    local RELIC = {
        { 'Excalibur', 18276, 18277, 18639, 18653 }, { 'Aegis', 15070, 16195, 16196, 16197 },
        { 'Spharai', 18264, 18265, 18637, 18651 }, { 'Mandau', 18270, 18271, 18638, 18652 },
        { 'Ragnarok', 18282, 18283, 18640, 18654 }, { 'Guttler', 18288, 18289, 18641, 18655 },
        { 'Bravura', 18294, 18295, 18642, 18656 }, { 'Apocalypse', 18306, 18307, 18644, 18658 },
        { 'Gungnir', 18300, 18301, 18643, 18657 }, { 'Kikoku', 18312, 18313, 18645, 18659 },
        { 'Amanomurakumo', 18318, 18319, 18646, 18660 }, { 'Mjollnir', 18324, 18325, 18647, 18661 },
        { 'Claustrum', 18330, 18331, 18648, 18662 }, { 'Annihilator', 18336, 18337, 18649, 18663 },
        { 'Yoichinoyumi', 18348, 18349, 18650, 18664 }, { 'Gjallarhorn', 18342, 18577, 18578, 18579 },
    };

    -- In job order (WAR..SCH). Gil: 250000 + n for Lv75, 100000 + n for the upgrades.
    -- ids: Lv75, Lv80, Lv85, Lv90, blank Lv75 (the one without a weapon skill on the local server).
    local MYTHIC = {
        { 'Conqueror', 18991, 19060, 19080, 19612, 18971 }, { 'Glanzfaust', 18992, 19061, 19081, 19613, 18972 },
        { 'Yagrush', 18993, 19062, 19082, 19614, 18973 }, { 'Laevateinn', 18994, 19063, 19083, 19615, 18974 },
        { 'Murgleis', 18995, 19064, 19084, 19616, 18975 }, { 'Vajra', 18996, 19065, 19085, 19617, 18976 },
        { 'Burtgang', 18997, 19066, 19086, 19618, 18977 }, { 'Liberator', 18998, 19067, 19087, 19619, 18978 },
        { 'Aymur', 18999, 19068, 19088, 19620, 18979 }, { 'Carnwenhan', 19000, 19069, 19089, 19621, 18980 },
        { 'Gastraphetes', 19001, 19070, 19090, 19622, 18981 }, { 'Kogarasumaru', 19002, 19071, 19091, 19623, 18982 },
        { 'Nagi', 19003, 19072, 19092, 19624, 18983 }, { 'Ryunohige', 19004, 19073, 19093, 19625, 18984 },
        { 'Nirvana', 19005, 19074, 19094, 19626, 18985 }, { 'Tizona', 19006, 19075, 19095, 19627, 18986 },
        { 'Death Penalty', 19007, 19076, 19096, 19628, 18987 }, { 'Kenkonken', 19008, 19077, 19097, 19629, 18988 },
        { 'Terpsichore', 18989, 19078, 19098, 19630, 18969 }, { 'Tupsimati', 18990, 19079, 19099, 19631, 18970 },
    };

    data.relic, data.mythic, data.trophies = {}, {}, {};
    data.CURRENCIES = { ALEXANDRITE, BYNE_100, SILVERPIECE, KINDRED_SEAL, KINDRED_CREST, HIGH_CREST, KUPON_LUM };

    local function weapon(kind, list, name, level, suffix, r)
        r.tier, r.weapon, r.level = kind, name, level;
        r.key = ('%s:%s:%s'):format(kind, name:lower():gsub(' ', ''), suffix or level);
        list[#list + 1] = r;
        add(r);
    end

    for i, w in ipairs(RELIC) do
        local name, gil = w[1], 50000 + i - 1;
        local qty = (name == 'Aegis') and 25 or 50;
        local steps, list = { { 80, ALEXANDRITE }, { 85, KINDRED_SEAL }, { 90, HIGH_CREST } }, { name = name };
        data.relic[i] = list;
        for k, step in ipairs(steps) do
            local later = {};
            for n = k + 2, 5 do later[#later + 1] = w[n]; end
            weapon('relic', list, name, step[1], nil, { base = w[k + 1], result = w[k + 2], gil = gil, later = later,
                materials = { mat(step[2], qty) },
                base_source = (k == 1) and 'the relic vendor in Celennia Memorial Library, or the relic quest' or 'the previous step' });
        end
    end

    for i, w in ipairs(MYTHIC) do
        local name, list = w[1], { name = w[1] };
        data.mythic[i] = list;
        local upgrade, later = 100000 + i - 1, { w[3], w[4], w[5] };
        weapon('mythic', list, name, 75, '75a', { result = w[2], gil = 250000 + i - 1, later = later,
            materials = { mat(BYNE_100, 25), mat(SILVERPIECE, 25) } });
        weapon('mythic', list, name, 75, '75b', { result = w[2], gil = 250000 + i - 1, later = later,
            materials = { mat(ALEXANDRITE, 50) } });
        weapon('mythic', list, name, 80, nil, { base = w[2], result = w[3], gil = upgrade, later = { w[4], w[5] },
            materials = { mat(KINDRED_CREST, 50) }, base_source = 'the Lv75 step' });
        weapon('mythic', list, name, 85, nil, { base = w[3], result = w[4], gil = upgrade, later = { w[5] },
            materials = { mat(KUPON_LUM, 3, 'from this NPC, one for each Tier IV ZNM trophy') }, base_source = 'the Lv80 step' });
        weapon('mythic', list, name, 90, nil, { base = w[4], result = w[5], gil = upgrade, later = {},
            materials = { mat(w[6], 1, 'blank Lv75: Challenge: Pandemonium Warden (@leaf) drops Mog Kupon W-EMI; trade that to the Bestiary NPC') },
            base_source = 'the Lv85 step' });
    end

    for i, t in ipairs({ { 2629, 'Tyger' }, { 2619, 'Sarameya' }, { 2609, 'Tinnin' } }) do
        local r = { tier = 'trophy', base = t[1], result = KUPON_LUM, materials = {}, repeatable = true,
                    monster = t[2], key = 'trophy:' .. t[2]:lower(), base_source = 'its Tier IV ZNM' };
        data.trophies[i] = r;
        add(r);
    end
end;
