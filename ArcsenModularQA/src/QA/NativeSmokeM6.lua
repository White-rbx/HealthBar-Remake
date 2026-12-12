-- Optional native smoke in an authorized local PlayerGui host; compiled only.
-- A deterministic descriptor demonstration; does not fabricate real patient or live provider data.
return function(Arcsen,host)
    local app,why=Arcsen.mount(host,{settings={Personality="Instructor"}})
    assert(app,why)
    local ok,result=pcall(function()
        assert(app:open()); assert(app:newChat())
        local text=[==[Deterministic educational fixture.
```arcsen-ui
{"version":1,"nodes":[{"id":"m","kind":"medical-simulation","scenario":"sample-a"},{"id":"a","kind":"anatomy","topic":"heart"},{"id":"p","kind":"physics-simulation","scenario":"pendulum"},{"id":"q","kind":"knowledge-check","mode":"numeric","question":"What is 1 + 1?","answer":2,"tolerance":0,"explanation":"One plus one equals two."}]}
```]==]
        assert(app:appendLocalMessage(app.state.activeId,"assistant",text))
        local record=app.state:active().messages[1]
        assert(record.visuals and record.visuals.nodes==4)
        assert(app.view.renderer.educationActive==0)
        local bundle=assert(app:exportState()); assert(bundle.version==3)
        return "Fixture mounted. Owner UAT: open each component, play/pause/step, change parameters, verify persistent notice, rotate schematic 3D, check answer, scroll, switch chats and close. Actual Android performance and visuals are not inferred."
    end)
    app:destroy()
    assert(ok,result); return result
end
