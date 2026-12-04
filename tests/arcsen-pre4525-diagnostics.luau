do
    local trace=loc.API.GenerationTrace
    local raw='{\n "ข้อความ": "SECRET-TOKEN",\n "ไทย": [23 24]\n}'
    local before=raw:find("24",1,true)
    trace.set(true)
    local issue=trace.json(raw)
    assert(issue.code=="EXPECTED_COMMA" and issue.line==3 and issue.column==13 and issue.byte==before,trace.format(issue))
    assert(not trace.format(issue):find("SECRET",1,true) and not issue.excerpt:find("ไทย",1,true) and issue.excerpt:find("^",1,true))
    print("PASS JSON inspector distinguishes byte offsets from Unicode columns and masks all values")
    assert(trace.json('{"x":[1}}').code=="INVALID_DELIMITER")
    assert(trace.json('{"a":1,}').code=="TRAILING_COMMA")
    assert(trace.json('{"a":1e}').code=="INVALID_NUMBER")
    assert(trace.json('{"a":"\\q"}').code=="INVALID_ESCAPE")
    assert(trace.json('{"a":[]}')==nil)
    print("PASS JSON inspector gives precise supported errors and leaves valid input alone")
    local _,_,_,marker=loc.API.ExtractChatUIMarker('[[ARCSEN_UI:{"a":[1}]]')
    assert(marker and marker.code=="INVALID_DELIMITER" and marker.byte==8)
    trace.set(false)
    assert(not trace.json('{"a": [1}').excerpt)
    print("PASS production marker extraction supplies structured syntax detail without default excerpts")
end
