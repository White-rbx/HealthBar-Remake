-- Existing 71 source-verified Lucide asset references (runtime loadability unverified).
local Icons={}
local ids={
    ["activity"]="137527339160230",
    ["alert-circle"]="74115333842618",
    ["alert-triangle"]="112102474509324",
    ["alarm-clock"]="118636480109240",
    ["badge-check"]="76305757263548",
    ["bell"]="84691420588185",
    ["book-open"]="84762150530577",
    ["bot"]="70979486241131",
    ["brain"]="116902501990569",
    ["brush"]="113475652218451",
    ["bug"]="75649814233484",
    ["calculator"]="107281102048400",
    ["calendar"]="126460151885084",
    ["camera"]="114084146151777",
    ["code"]="75851496262862",
    ["command"]="90385430770591",
    ["compass"]="73836660434977",
    ["copy"]="116378866141355",
    ["cpu"]="105237370909681",
    ["database"]="99154172590159",
    ["file-text"]="92774566080911",
    ["file-sliders"]="133181135528313",
    ["filter"]="100930784445785",
    ["fingerprint"]="109514257830136",
    ["folder"]="77937190465422",
    ["gamepad"]="81482768981191",
    ["gamepad-2"]="99293705721130",
    ["globe"]="125685532120024",
    ["heart"]="88525382655929",
    ["history"]="70375455140492",
    ["home"]="109841253338329",
    ["image"]="114022611279795",
    ["info"]="120620848266512",
    ["joystick"]="75024649968329",
    ["key"]="83474888140571",
    ["layout-dashboard"]="70433574792490",
    ["layout-grid"]="89644754139307",
    ["lightbulb"]="98419938500979",
    ["line-chart"]="115214641333880",
    ["link"]="86131768436965",
    ["list"]="101699539545687",
    ["list-checks"]="133109875194066",
    ["loader"]="132295854994374",
    ["lock"]="119765975153029",
    ["log-in"]="82241120685313",
    ["log-out"]="140299936053191",
    ["message-square-text"]="128095657789286",
    ["messages-square"]="112345482432498",
    ["minus"]="95070996149109",
    ["monitor"]="70520152532392",
    ["moon"]="98353636264918",
    ["music"]="132132095360900",
    ["palette"]="127369887384101",
    ["paperclip"]="101144735754292",
    ["pause"]="79610666871575",
    ["pencil"]="113132794872298",
    ["play"]="76386816441302",
    ["plus"]="101123124881873",
    ["power"]="89331085993646",
    ["refresh-cw"]="106497040962250",
    ["save"]="122894934359450",
    ["search"]="72296609649861",
    ["shield-check"]="71867984579031",
    ["timer"]="120164083411828",
    ["toggle-left"]="105639191695402",
    ["toggle-right"]="129483325318573",
    ["trash-2"]="126010725826757",
    ["trophy"]="113055182645565",
    ["upload"]="118488857289315",
    ["user"]="114567720540659",
    ["users"]="85332511060401",
}
-- Requested 16 additions. No fabricated Roblox IDs: native text fallbacks until a trusted host supplies approved assets.
local added={["graduation-cap"]="◇",["heart-pulse"]="♥",["stethoscope"]="⚕",dna="⌬",atom="⚛",
    ["flask-conical"]="⚗",["audio-lines"]="≋",waveform="∿",video="▣",["volume-2"]="♪",
    ["paw-print"]="●",sparkles="✦",box="□",boxes="▦",["shield-alert"]="!",ellipsis="…"}
local function validId(id)
    return type(id)=="string" and #id>=1 and #id<=20 and id:match("^[1-9]%d*$")~=nil
end
function Icons.new(approvedImages,approvedIcons)
    local images,overrides={},{}
    if type(approvedImages)=="table" then
        local n=0
        for id,allowed in pairs(approvedImages) do if allowed==true and validId(id) and n<128 then images[id]=true; n+=1 end end
    end
    if type(approvedIcons)=="table" then
        for name,id in pairs(approvedIcons) do if (ids[name] or added[name]) and images[id] then overrides[name]=id end end
    end
    return {images=images,overrides=overrides}
end
function Icons.resolve(name,assets)
    if type(name)~="string" or not (ids[name] or added[name]) then return nil end
    local id=(assets and assets.overrides and assets.overrides[name]) or ids[name]
    return {name=name,image=id and "rbxassetid://"..id or nil,fallback=added[name] or "◇"}
end
function Icons.image(id,assets)
    if validId(id) and assets and assets.images and assets.images[id] then return "rbxassetid://"..id end
    return nil
end
function Icons.names()
    local names={}; for n in pairs(ids) do table.insert(names,n) end; for n in pairs(added) do table.insert(names,n) end
    table.sort(names); return names
end
return Icons
