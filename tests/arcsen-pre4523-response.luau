do
    local view=loc.API.ResponseView
    local raw="### Before\n~~~text\n[[ARCSEN_LUA_SCRIPT]]\nhttps://example.org/file.png\n~~~\n"
        .. "`[[ARCSEN_MESSAGE_BREAK]]`\n> [[ARCSEN_IMAGE:x]]\n[[ARCSEN_MESSAGE_BREAK]]\nAfter"
    local mask=view.mask(raw)
    assert(#mask==#raw and not mask:find("LUA_SCRIPT",1,true) and not mask:find("example.org",1,true))
    local boundary=assert(mask:find("[[ARCSEN_MESSAGE_BREAK]]",1,true))
    assert(raw:sub(boundary,boundary+23)=="[[ARCSEN_MESSAGE_BREAK]]")
    local temporary,restore=view.mask(raw,true)
    assert(restore(temporary)==raw)
    print("PASS response marker masking keeps byte offsets and original source")
    local bubbles=loc.API.ParseAssistantMessages(raw)
    assert(#bubbles==2 and bubbles[1].text:find("[[ARCSEN_LUA_SCRIPT]]",1,true))
    assert(#bubbles[1].imageSources==0 and bubbles[2].text=="After")
    print("PASS production legacy parsing preserves literal markers and URL examples")
    local projection=view.project("### Header\n$x^2$\n```text\n# raw\n```",{SpeakerType="ai"})
    assert(projection.markdown and projection.math and projection.parts[1].data.kind=="heading")
    assert(projection.parts[#projection.parts].data.text=="# raw")
    local plain=view.project("### Header",{SpeakerType="user"})
    assert(not plain.markdown and plain.parts[1].text=="### Header")
    print("PASS one response projection preserves order, math and literal user prose")
end

do
    local api=loc.API
    local raw='{"title":"Test","root":{"class":"Frame","children":[]}}'
    local decoder=s.HttpService.JSONDecode
    s.HttpService.JSONDecode=function(_,source)
        assert(source==raw)
        return {title="Test",root={class="Frame",children={}}}
    end
    assert(api.ExtractChatUIPlainJSON("```json\n"..raw.."\n```")==nil)
    assert(api.ExtractChatUIPlainJSON(raw)==raw)
    s.HttpService.JSONDecode=decoder
    print("PASS fenced JSON stays a preview while permitted whole bare objects retain compatibility")
end
