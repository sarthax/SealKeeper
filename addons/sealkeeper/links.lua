-- Web pages, as in ValSynth. Nothing is fetched by the addon: a click opens your browser.
local links = {};

local function encode(s)
    return (s:gsub('[^%w%-%._ ]', function (c) return ('%%%02X'):format(c:byte()) end):gsub(' ', '+'));
end

-- BG-Wiki pages live at /ffxi/<Title_with_underscores>, e.g. /ffxi/Goetia_Seal:_Hn.
function links.bgwiki(title)
    return 'https://www.bg-wiki.com/ffxi/' .. (title:gsub(' ', '_'):gsub('[^%w%-%._:]', function (c) return ('%%%02X'):format(c:byte()) end));
end
function links.fandom(title) return 'https://ffxiclopedia.fandom.com/wiki/Special:Search?go=Go&search=' .. encode(title); end
function links.item(id) return 'https://db.valhalla.group/item_display.php?id=' .. id; end
function links.mob(id) return 'https://db.valhalla.group/mob_display.php?id=' .. id; end

return links;
