-- Appendix A: exact owner-supplied direct Roblox Image Asset IDs (strings).
local Registry={}
Registry.order={}
Registry.order.Mascot={"Idle","Alt Idle","Working","Preview","Thinking","Happy","Sad","When Click","When Hold"}
Registry.Mascot={
    ["Idle"]={fps=0,loop=false,frames={"84964528579252"}},
    ["Alt Idle"]={fps=3,loop=true,frames={"108930815310112","119225443874200","84964528579252"}},
    ["Working"]={fps=3,loop=true,frames={"88351231382864","91777812161878","138104961834844"}},
    ["Preview"]={fps=3,loop=true,frames={"102608777339802","110889167136376","139848457956103"}},
    ["Thinking"]={fps=3,loop=true,frames={"132067659456992","132726738068777","122449391315147"}},
    ["Happy"]={fps=3,loop=true,frames={"105004269259047","122956715225036","140363041324609","122956715225036"}},
    ["Sad"]={fps=3,loop=true,frames={"115691743499473","91502220991794","97821976331358"}},
    ["When Click"]={fps=10,loop=false,frames={"73548893117219","116396152896757","110299853572278","84487617575628","87989075787832","115220131022954","130692768937144","122731201338157","132968604182556","132387525929273"}},
    ["When Hold"]={fps=10,loop=true,frames={"139050064532917","139934644641398","124244884633938","81232823079065","87056506519415","116481371211853","94431225074990","99987480522673","115111696356845","106638151192407"}},
}
Registry.order.Pet={"Idle","Alt Idle","Working","Preview","Thinking","Happy","Sad"}
Registry.Pet={
    ["Idle"]={fps=0,loop=false,frames={"139885275801258"}},
    ["Alt Idle"]={fps=3,loop=true,frames={"123644253061043","132481478627936","139885275801258"}},
    ["Working"]={fps=3,loop=true,frames={"108189248375326","107454653344285","102969341726870","107454653344285"}},
    ["Preview"]={fps=3,loop=true,frames={"124924157554276","74351685085567","86502406457234"}},
    ["Thinking"]={fps=3,loop=true,frames={"76460098389692","103924262206095","110936884074593"}},
    ["Happy"]={fps=3,loop=true,frames={"98593983632087","133500685055909","86802429161868"}},
    ["Sad"]={fps=3,loop=true,frames={"85427103484993","126401541743746","139782036750026"}},
}
Registry.boop={id="127152747046965",cooldown=.2,filename="Arcsen-WhenClick_Boop"}
Registry.holdFilename="Arcsen-WhenHold-TapOnScreen"
for _,char in ipairs({"Mascot","Pet"}) do
    for _,action in pairs(Registry[char]) do table.freeze(action.frames); table.freeze(action) end
    table.freeze(Registry[char]); table.freeze(Registry.order[char])
end
table.freeze(Registry.order); table.freeze(Registry.boop)
return table.freeze(Registry)
