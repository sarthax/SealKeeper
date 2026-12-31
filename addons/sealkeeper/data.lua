-- Turn-in data. Item IDs checked against the DSP item_basic table; monsters, ranks and
-- positions are from taterz's Valhalla forum guide (2016); quantities from the wiki page
-- https://www.valhalla.group/home/doku.php?id=exchange_vendor
local data = {};

-- The Exchange NPC in Mog Garden (zone 280). The server ID is the one the launcher's
-- renamer list labels "(Exchange NPC)". "/sk npc" replaces it with your current target.
data.NPC_ID = 17924366;
data.NPC_ZONE = 280;

data.JOBS = { 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD',
              'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP', 'DNC', 'SCH' };
data.SLOTS = { 'Head', 'Body', 'Hands', 'Legs', 'Feet' };

data.TIERS = {
    { key = '+1',  label = 'Empyrean +1',      qty = { 8, 10, 8, 8, 8 } },
    { key = '+2',  label = 'Empyrean +2',      qty = { 6, 9, 6, 6, 6 } },
    { key = 'af2', label = 'Relic armor +2',   qty = { 25, 25, 25, 25, 25 } },
};

-- Item IDs. j = job number 1..20, s = slot number 1..5.
local AF3_BASE  = { 12008, 12028, 12048, 12068, 12088 };
local AF3_PLUS1 = { 11164, 11184, 11204, 11224, 11244 };
local AF3_PLUS2 = { 11064, 11084, 11104, 11124, 11144 };
local RELIC_PLUS2 = 10650;
local RELIC_PLUS1 = {
    { 15245, 15246, 15247, 15248, 15249, 15250, 15251, 15252, 15253, 15254, 15255, 15256, 15257, 15258, 15259, 11466, 11469, 11472, 11479, 11481 },
    { 14500, 14501, 14502, 14503, 14504, 14505, 14506, 14507, 14508, 14509, 14510, 14511, 14512, 14513, 14514, 11293, 11296, 11299, 11306, 11308 },
    { 14909, 14910, 14911, 14912, 14913, 14914, 14915, 14916, 14917, 14918, 14919, 14920, 14921, 14922, 14923, 15026, 15029, 15032, 15039, 15041 },
    { 15580, 15581, 15582, 15583, 15584, 15585, 15586, 15587, 15588, 15589, 15590, 15591, 15592, 15593, 15594, 16347, 16350, 16353, 16361, 16363 },
    { 15665, 15666, 15667, 15668, 15669, 15670, 15671, 15672, 15673, 15674, 15675, 15676, 15677, 15678, 15679, 11383, 11386, 11389, 11397, 11399 },
};

-- Where the monsters are: zone, nearest conflux, map position, note.
local function nm(zone, conflux, pos, note) return { zone = zone, conflux = conflux, pos = pos, note = note }; end
data.ZONE_IDS = { ['Abyssea-Konschtat'] = 15, ['Abyssea-Tahrongi'] = 45, ['Abyssea-La Theine'] = 132,
    ['Abyssea-Attohwa'] = 215, ['Abyssea-Misareaux'] = 216, ['Abyssea-Vunkerl'] = 217, ['Abyssea-Altepa'] = 218,
    ['Abyssea-Uleguerand'] = 253, ['Abyssea-Grauberg'] = 254 };

local AT, MI, VU, AL, UL, GR = 'Abyssea-Attohwa', 'Abyssea-Misareaux', 'Abyssea-Vunkerl', 'Abyssea-Altepa', 'Abyssea-Uleguerand', 'Abyssea-Grauberg';
local KO, TA, LT = 'Abyssea-Konschtat', 'Abyssea-Tahrongi', 'Abyssea-La Theine';

data.NMS = {
    ['Granite Borer'] = nm(AT, 7, 'K-10'), ['Kampe'] = nm(AT, 2, 'F-10'), ['Gieremund'] = nm(AT, 4, 'F-6'),
    ['Gaizkin'] = nm(AT, 8, 'G-8', 'The guide says this monster does not exist.'), ['Berstuk'] = nm(AT, 1, 'G-9'),
    ['Amun'] = nm(AT, 8, 'H-8'), ['Wherwetrice'] = nm(AT, 8, 'I-8'), ['Whiro'] = nm(AT, 5, 'K-7'),
    ['Blazing Eruca'] = nm(AT, 1, 'J-10'), ['Aggressor Antlion'] = nm(AT, 4, 'E-7'), ['Pallid Percy'] = nm(AT, 3, 'J-7'),
    ['Warbler'] = nm(AT, 4, 'E-7'), ['Nightshade'] = nm(AT, 5, 'K-8'), ['Kharon'] = nm(AT, 4, 'F-7'),
    ['Mielikki'] = nm(AT, 5, 'K-8'), ['Titlacauan'] = nm(AT, 4, 'F-7'), ['Itzpapalotl'] = nm(AT, 7, 'K-10'),
    ['Lusca'] = nm(AT, 2, 'F-9'), ['Ulhuadshi'] = nm(AT, 3, 'J-7'), ['Smok'] = nm(AT, 2, 'E-9'),
    ['Ironclad Cleaver'] = nm(AT, 2, 'G-9'),

    ['Koios'] = nm(AL, 5, 'G-11'), ['Emperador de Altepa'] = nm(AL, 5, 'F-11'), ['Shaula'] = nm(AL, 3, 'H-5'),
    ['Amarok'] = nm(AL, 7, 'E-6'), ['Ironclad Smiter'] = nm(AL, 8, 'D-12'), ['Tablilla'] = nm(AL, 8, 'C-11'),
    ['Vadleany'] = nm(AL, 3, 'H-6'), ['Sharabha'] = nm(AL, 3, 'G-5'), ['Chickcharney'] = nm(AL, 4, 'I-9'),
    ['Bugul Noz'] = nm(AL, 6, 'E-9'), ['Orthrus'] = nm(AL, 7, 'F-6'), ['Bennu'] = nm(AL, 4, 'I-8'),
    ['Hedjedjet'] = nm(AL, 3, 'H-6'), ['Dragua'] = nm(AL, 4, 'G-9'),

    ['Dhorme Khimaira'] = nm(UL, 7, 'F-7'), ['Ironclad Triturator'] = nm(UL, 7, 'H-8'), ['Yaguarogui'] = nm(UL, 4, 'K-11'),
    ['Blanga'] = nm(UL, 8, 'E-9'), ['Veri Selen'] = nm(UL, 6, 'H-5'), ['Audumbla'] = nm(UL, 4, 'J-10'),
    ['Koghatu'] = nm(UL, 7, 'G-8'), ['Upas-Kamuy'] = nm(UL, 7, 'G-5'), ['Chillwing Hwitti'] = nm(UL, 8, 'E-9'),
    ['Empousa'] = nm(UL, 8, 'D-8'), ['Indrik'] = nm(UL, 4, 'J-11'), ['Apademak'] = nm(UL, 7, 'F-6'),
    ['Resheph'] = nm(UL, 5, 'K-7'),

    ['Ningishzida'] = nm(GR, 8, 'I-7'), ['Ika-Roa'] = nm(GR, 4, 'H-10'), ['Gamayun'] = nm(GR, 3, 'I-11'),
    ['Minaruja'] = nm(GR, 2, 'I-10'), ['Teekesselchen'] = nm(GR, 6, 'J-5'), ['Bomblix Flamefinger'] = nm(GR, 2, 'J-11'),
    ['Xibalba'] = nm(GR, 7, 'D-8'), ['Alfard'] = nm(GR, 3, 'I-8'), ['Fuath'] = nm(GR, 5, 'F-6'),
    ['Azdaja'] = nm(GR, 7, 'C-8'), ['Amphitrite'] = nm(GR, 4, 'F-11'),

    ['Manohra'] = nm(MI, 4, 'H-9'), ['Npfundlwa'] = nm(MI, 2, 'J-8'), ['Heqet'] = nm(MI, 1, 'I-6'),
    ['Abyssobugard'] = nm(MI, 8, 'K-11'), ['Minax Bugard'] = nm(MI, 8, 'K-10'), ['Avalerion'] = nm(MI, 1, 'H-8'),
    ['Athamas'] = nm(MI, 1, 'H-7'), ['Ancient Orobon'] = nm(MI, 5, 'F-5'), ['Cep-Kamuy'] = nm(MI, 5, 'F-4'),
    ['Gukumatz'] = nm(MI, 7, 'J-10'), ['Atrociraptor'] = nm(MI, 7, 'I-11'), ['Funereal Apkallu'] = nm(MI, 1, 'H-7'),
    ['Nonno'] = nm(MI, 8, 'C-12 or L-12', 'The guide gives both C-12 and L-12.'), ['Sirrush'] = nm(MI, 7, 'J-11'),
    ['Nehebkau'] = nm(MI, 7, 'I-11'), ['Coastal Colibri'] = nm(MI, 4, 'H-8'), ['Dusk Lizard'] = nm(MI, 7, 'J-11'),
    ['Asanbosam'] = nm(MI, 6, 'G-8'), ['Frigatebird'] = nm(MI, 4, 'H-9'), ['Gasher'] = nm(MI, 5, 'H-6'),
    ['Tuskertrap'] = nm(MI, 5, 'G-4'), ['Flame Skimmer'] = nm(MI, 5, 'G-5'), ['Limestone Hare'] = nm(MI, 2, 'J-8'),
    ['Abyssic Cluster'] = nm(MI, 6, 'F-7'), ['Orapodium'] = nm(MI, 8, 'K-11'), ['Overking Apkallu'] = nm(MI, 2, 'I-7'),
    ['Slasher'] = nm(MI, 5, 'I-6'), ['Sobek'] = nm(MI, 7, 'J-11'), ['Amhuluk'] = nm(MI, 4, 'H-9'),
    ['Ironclad Pulverizer'] = nm(MI, 6, 'F-8'), ['Ironclad Severer'] = nm(MI, 6, 'F-7', 'Reached by touching the Dilapidated Gate at F-7.'),
    ['Cirein-croin'] = nm(MI, 5, 'G-5'),

    ['Speltercap'] = nm(VU, 8, 'E-7'), ['Aestutaur'] = nm(VU, 4, 'G-9'), ['Coccinelle'] = nm(VU, 5, 'I-11'),
    ['Gruesome Gargouille'] = nm(VU, 4, 'F-10'), ['Jasconius'] = nm(VU, 3, 'I-7'), ['Peapuk'] = nm(VU, 6, 'H-13'),
    ['Russet Rarab'] = nm(VU, 6, 'F-12'), ['Shewriwhile'] = nm(VU, 7, 'D-11'), ['Slaughterous Smilodon'] = nm(VU, 4, 'H-8'),
    ['Sedna'] = nm(VU, 3, 'K-6'),

    ['Fistule'] = nm(KO, 6, 'G-3', 'Has to be hit with an area spell; Licorice nearby is an easy choice.'),
    ['Eccentric Eve'] = nm(KO, 4, 'I-7'), ['Turul'] = nm(KO, 5, 'H-7', 'Aggroes only from the front.'),
    ['Kukulkan'] = nm(KO, 5, 'H-5'),

    ['Tefenet'] = nm(TA, 6, 'G-6'), ['Glavoid'] = nm(TA, 6, 'I-5'), ['Lacovie'] = nm(TA, 5, 'F-5'),
    ['Myrmecoleon'] = nm(TA, 2, 'F/G-10'), ['Usurper'] = nm(TA, 7, 'J-7'), ['Yearner'] = nm(TA, 8, 'J-7'),
    ['Iratham'] = nm(TA, 7, 'H-8'),

    ['Ruminator'] = nm(LT, 8, 'J-9'), ['Briareus'] = nm(LT, 4, 'G-6'), ['Ovni'] = nm(LT, 7, 'K-5'),
    ['Karkinos'] = nm(LT, 4, 'H-7'), ['Carabosse'] = nm(LT, 4, 'H-7'), ['Hadhayosh'] = nm(LT, 8, 'K-7'),
};

-- +1 seals: Head, Body, Hands, Legs monsters. The number is the guide's rank (1 = best drop).
local SEALS = {
    WAR = { '3 Granite Borer,2 Kampe,1 Gieremund', '1 Koios,3 Dhorme Khimaira,2 Ningishzida', 'Tablilla,Veri Selen,Ika-Roa', '2 Manohra,3 Npfundlwa,1 Heqet' },
    MNK = { '3 Gaizkin,2 Berstuk,1 Amun', '2 Emperador de Altepa,3 Ironclad Triturator,1 Gamayun', '2 Vadleany,1 Audumbla', '2 Minax Bugard,3 Avalerion,1 Athamas' },
    WHM = { '2 Granite Borer,1 Wherwetrice,2 Whiro', '1 Shaula,2 Yaguarogui,3 Ningishzida', '3 Tablilla,1 Koghatu,2 Minaruja', '1 Cep-Kamuy,3 Npfundlwa,2 Gukumatz' },
    BLM = { '3 Blazing Eruca,2 Wherwetrice,1 Aggressor Antlion', 'Amarok', '2 Sharabha,1 Koghatu,3 Teekesselchen', '2 Funereal Apkallu,3 Nonno,1 Gukumatz' },
    RDM = { '1 Pallid Percy,2 Wherwetrice,3 Warbler', '2 Emperador de Altepa,1 Yaguarogui,3 Bomblix Flamefinger', '1 Chickcharney,2 Koghatu,3 Xibalba', '2 Sirrush,3 Nehebkau,1 Gukumatz' },
    THF = { '3 Pallid Percy,1 Berstuk,2 Gieremund', '2 Shaula,3 Blanga,1 Gamayun', '2 Chickcharney,1 Audumbla,3 Ika-Roa', '2 Manohra,1 Nehebkau,3 Athamas' },
    PLD = { '2 Pallid Percy,3 Nightshade,1 Amun', '1 Amarok,2 Blanga', '1 Chickcharney,2 Upas-Kamuy', '2 Minax Bugard,1 Nehebkau,3 Asanbosam' },
    DRK = { '2 Blazing Eruca,1 Kampe,2 Whiro', '1 Ironclad Smiter,2 Dhorme Khimaira', '1 Sharabha,3 Veri Selen,2 Minaruja', '2 Cep-Kamuy,3 Nonno,1 Heqet' },
    BST = { '2 Kharon,1 Mielikki,3 Warbler', '1 Koios,2 Ironclad Triturator', '1 Bugul Noz,2 Chillwing Hwitti,3 Xibalba', '1 Sirrush,3 Tuskertrap,2 Flame Skimmer' },
    BRD = { '3 Gaizkin,2 Nightshade,1 Aggressor Antlion', '3 Emperador de Altepa,2 Blanga,1 Gamayun', '2 Vadleany,2 Upas-Kamuy,1 Teekesselchen', '1 Funereal Apkallu,2 Avalerion,3 Asanbosam,3 Abyssic Cluster' },
    RNG = { '1 Kharon,2 Nightshade,3 Warbler', '1 Shaula,2 Blanga', '1 Bugul Noz,2 Upas-Kamuy,2 Xibalba', '1 Sirrush,2 Tuskertrap,3 Asanbosam,3 Abyssic Cluster' },
    SAM = { '1 Pallid Percy,2 Kampe,3 Whiro', '2 Ironclad Smiter,1 Ningishzida', '1 Chickcharney,3 Veri Selen,2 Minaruja', '2 Cep-Kamuy,1 Nehebkau,3 Heqet' },
    NIN = { '3 Blazing Eruca,1 Berstuk,2 Amun', '2 Ironclad Smiter,1 Yaguarogui', '1 Sharabha,2 Audumbla', '2 Minax Bugard,3 Nonno,1 Athamas' },
    DRG = { '3 Gaizkin,2 Kampe,1 Gieremund', 'Shaula', '1 Vadleany,2 Veri Selen,2 Ika-Roa', '2 Manohra,1 Avalerion,3 Heqet' },
    SMN = { '2 Kharon,1 Mielikki,3 Aggressor Antlion', '1 Koios,2 Yaguarogui,3 Gamayun', '1 Bugul Noz,3 Chillwing Hwitti,2 Teekesselchen', '1 Funereal Apkallu,2 Tuskertrap,2 Flame Skimmer' },
    BLU = { '1 Kharon,2 Nightshade,3 Whiro', '2 Emperador de Altepa,3 Dhorme Khimaira,1 Ningishzida', '1 Bugul Noz,3 Upas-Kamuy,2 Minaruja', '1 Cep-Kamuy,2 Tuskertrap,3 Asanbosam,3 Abyssic Cluster' },
    COR = { '3 Granite Borer,2 Mielikki,1 Amun', '1 Amarok,2 Bomblix Flamefinger', '2 Tablilla,1 Chillwing Hwitti', '1 Minax Bugard,3 Npfundlwa,2 Flame Skimmer' },
    PUP = { '3 Blazing Eruca,2 Mielikki,1 Aggressor Antlion', '1 Koios,2 Ironclad Triturator,2 Bomblix Flamefinger', '1 Sharabha,3 Chillwing Hwitti,2 Teekesselchen', '1 Funereal Apkallu,3 Nonno,2 Flame Skimmer' },
    DNC = { '3 Granite Borer,1 Berstuk,2 Gieremund', '1 Amarok,2 Ironclad Triturator', '2 Tablilla,1 Audumbla,2 Ika-Roa', '1 Manohra,3 Npfundlwa,2 Athamas' },
    SCH = { '2 Gaizkin,1 Wherwetrice,3 Warbler', '1 Ironclad Smiter,2 Dhorme Khimaira,2 Bomblix Flamefinger', '2 Vadleany,1 Koghatu,3 Xibalba', '1 Sirrush,3 Avalerion,2 Gukumatz' },
};

-- +1 feet seals are a Clothcraft (skill 1) synth of one item from the listed monster.
-- Ingredient: item ID from db.valhalla.group recipes; monster from the forum guide.
local FEET = {
    WAR = { 3085, 'Abyssobugard' }, MNK = { 3089, 'Ancient Orobon' }, WHM = { 3091, 'Atrociraptor' },
    BLM = { 3107, 'Speltercap' }, RDM = { 3092, 'Coastal Colibri' }, THF = { 3086, 'Dusk Lizard' },
    PLD = { 3088, 'Frigatebird' }, DRK = { 3093, 'Gasher' }, BST = { 3097, 'Limestone Hare' },
    BRD = { 3095, 'Orapodium' }, RNG = { 3087, 'Overking Apkallu' }, SAM = { 3094, 'Slasher' },
    NIN = { 3098, 'Aestutaur' }, DRG = { 3105, 'Coccinelle' }, SMN = { 3099, 'Gruesome Gargouille' },
    BLU = { 3100, 'Jasconius' }, COR = { 3104, 'Peapuk' }, PUP = { 3109, 'Russet Rarab' },
    DNC = { 3101, 'Shewriwhile' }, SCH = { 3103, 'Slaughterous Smilodon' },
};

-- The Empyrean set of each job, shortened the way the game shortens its item names.
data.SETS = {
    WAR = 'Rvg.', MNK = 'Tantra', WHM = 'Orison', BLM = 'Goetia', RDM = 'Estq.', THF = 'Raid.', PLD = 'Creed',
    DRK = 'Bale', BST = 'Ferine', BRD = "Aoidos'", RNG = 'Sylvan', SAM = 'Unkai', NIN = 'Iga', DRG = 'Lncr.',
    SMN = "Caller's", BLU = 'Mavi', COR = 'Nvrch.', PUP = 'Cirque', DNC = 'Charis', SCH = 'Svnt.',
};

-- +2 materials: per slot, Stone / Coin / Jewel / Card, with the jobs that use each.
data.KINDS = { 'Stone', 'Coin', 'Jewel', 'Card' };
local PLUS2 = {
    { -- Head (Vision)
        { 'WAR WHM THF BRD RNG', '2 Titlacauan,1 Itzpapalotl,2 Fistule,2 Eccentric Eve' },
        { 'BLM DRK BST NIN SMN', '2 Lusca,1 Ulhuadshi,3 Turul,3 Kukulkan' },
        { 'MNK RDM SAM COR PUP', '2 Titlacauan,1 Ulhuadshi,3 Turul,3 Kukulkan' },
        { 'PLD DRG BLU DNC SCH', '1 Lusca,2 Itzpapalotl,2 Fistule,2 Eccentric Eve' },
    },
    { -- Body (Ardor)
        { 'WAR PLD BRD NIN BLU', '1 Orthrus,2 Empousa,3 Indrik,4 Lusca,4 Smok,4 Itzpapalotl,4 Sobek,4 Alfard' },
        { 'THF DRK RNG SMN COR', '1 Bennu,3 Apademak,2 Indrik,3 Itzpapalotl,3 Sedna,3 Amhuluk,3 Ironclad Pulverizer,2 Fuath' },
        { 'BLM DNC PUP RDM SAM', '4 Orthrus,1 Hedjedjet,2 Apademak,4 Titlacauan,4 Amhuluk,4 Ironclad Severer,3 Fuath' },
        { 'BST DRG MNK SCH WHM', '4 Bennu,1 Hedjedjet,3 Empousa,4 Lusca,4 Titlacauan,4 Sedna,4 Sobek,2 Alfard' },
    },
    { -- Hands (Wieldance)
        { 'WAR RDM THF BST SCH', '1 Resheph,2 Smok,2 Ulhuadshi,3 Cirein-croin,2 Azdaja' },
        { 'WHM DRK RNG BLU DNC', '1 Dragua,3 Ulhuadshi,3 Ironclad Pulverizer,2 Azdaja' },
        { 'MNK BLM BRD SAM SMN', '2 Resheph,2 Ironclad Cleaver,2 Ironclad Severer,1 Amphitrite' },
        { 'PLD NIN DRG COR PUP', '1 Dragua,3 Ironclad Cleaver,2 Cirein-croin,3 Amphitrite' },
    },
    { -- Legs (Balance)
        { 'BLM BLU NIN PUP WAR', '1 Sobek,2 Cirein-croin,4 Tefenet,4 Glavoid,3 Lacovie,4 Myrmecoleon' },
        { 'BRD DRK PLD RDM THF', '1 Amhuluk,3 Usurper,3 Yearner,2 Tefenet,2 Myrmecoleon' },
        { 'BST MNK RNG SAM SCH', '1 Amhuluk,5 Cirein-croin,4 Usurper,4 Yearner,2 Lacovie,3 Iratham' },
        { 'COR DNC DRG SMN WHM', '1 Sobek,3 Glavoid,2 Iratham' },
    },
    { -- Feet (Voyage)
        { 'DNC PLD RDM SMN WAR', '2 Ruminator,3 Briareus,1 Ovni' },
        { 'BLU COR DRK MNK SCH', '2 Karkinos,2 Carabosse,2 Hadhayosh,1 Sedna' },
        { 'BRD PUP SAM THF WHM', 'Karkinos,Briareus,Hadhayosh,Sedna' },
        { 'BLM BST DRG NIN RNG', '2 Ruminator,3 Carabosse,1 Ovni' },
    },
};

local FORGOTTEN = {
    { 3493, 'Dynamis-Tavnazia' }, { 3494, 'Dynamis-Tavnazia' },
    { 3495, 'Dynamis-Valkurm (very rare in Dynamis-San d\'Oria and Dynamis-Qufim)' },
    { 3496, 'Dynamis-Qufim' }, { 3497, 'Dynamis-Buburimu' },
};

local function sources(text)
    local out = {};
    for part in text:gmatch('[^,]+') do
        local rank, name = part:match('^(%d+) (.+)$');
        out[#out + 1] = { name = name or part, rank = tonumber(rank) };
    end
    table.sort(out, function (a, b)
        if ((a.rank or 9) ~= (b.rank or 9)) then return (a.rank or 9) < (b.rank or 9); end
        return a.name < b.name;
    end);
    return out;
end

local function base_source(j, s)
    if (s >= 4) then
        return ('%s BCNM, Sealion\'s Den'):format(s == 4 and 'Arch-Ultima' or 'Arch-Omega');
    end
    local group = (j <= 6) and 1 or ((j <= 11) and 2 or 3);
    local zones = {
        { 'Abyssea-Attohwa', 'Abyssea-Misareaux', 'Abyssea-Vunkerl' },
        { 'Abyssea-Altepa', 'Abyssea-Uleguerand', 'Abyssea-Grauberg' },
        { 'Abyssea-Altepa', 'Abyssea-Uleguerand', 'Abyssea-Grauberg' },
    };
    if (s == 2) then return 'Dominion Tactician, ' .. zones[2][group] .. ' (1500 Dominion Notes)'; end
    local who = (s == 3 and group == 3) and 'Atma Infusionist, ' or 'Cruor Prospector, ';
    return who .. zones[s == 1 and 1 or 3][group] .. ' (5000 Cruor)';
end

-- Every turn-in, keyed "tier:JOB:slot". A recipe is one base item plus materials for one result.
-- To add another of the NPC's exchanges, add recipes of this shape.
data.recipes, data.list = {}, {};

local function add(r)
    r.key = r.key or ('%s:%s:%d'):format(r.tier, r.job, r.slot);
    data.recipes[r.key] = r;
    data.list[#data.list + 1] = r;
end

for j, job in ipairs(data.JOBS) do
    for s = 1, 5 do
        local p1, m = AF3_PLUS1[s] + j - 1, nil;
        if (s < 5) then
            m = { id = 3110 + (s - 1) * 20 + j - 1, sources = sources(SEALS[job][s]) };
        else
            m = { id = 3190 + j - 1, sources = {}, craft = { id = FEET[job][1], nm = FEET[job][2] } };
        end
        m.qty = data.TIERS[1].qty[s];
        add({ tier = '+1', job = job, slot = s, base = AF3_BASE[s] + j - 1, result = p1,
              base_source = base_source(j, s), materials = { m } });

        local mat;
        for k, group in ipairs(PLUS2[s]) do
            if ((' ' .. group[1] .. ' '):find(' ' .. job .. ' ', 1, true)) then
                mat = { id = 3210 + (s - 1) * 4 + k - 1, sources = sources(group[2]) };
            end
        end
        mat.qty = data.TIERS[2].qty[s];
        add({ tier = '+2', job = job, slot = s, base = p1, result = AF3_PLUS2[s] + j - 1,
              base_source = 'the +1 turn-in', materials = { mat } });

        add({ tier = 'af2', job = job, slot = s, base = RELIC_PLUS1[s][j], result = RELIC_PLUS2 + (s - 1) * 20 + j - 1,
              base_source = 'Sagheera, Port Jeuno (I-8)',
              materials = { { id = FORGOTTEN[s][1], qty = data.TIERS[3].qty[s], sources = {}, where = FORGOTTEN[s][2] } } });
    end
end

require('weapons')(data, add);

return data;
