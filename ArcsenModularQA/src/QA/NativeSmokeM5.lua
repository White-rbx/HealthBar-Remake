-- Optional native smoke in an authorized Roblox host. Compiled only by CLI.
-- No actual timing, asset moderation, Android/touch, or audio acceptance is inferred.
return function(Arcsen,host,Registry)
    assert(Registry,"Pass the sibling source AnimationRegistry module value.")
    local app,err=Arcsen.mount(host,{settings={MascotEnabled=true,PetEnabled=true,MascotAnimation=false,PetAnimation=false}})
    assert(app,err)
    local ok,result=pcall(function()
        assert(app:open())
        local c=app.view.characters
        local mascotStatus="Suppressed: insufficient Welcome space; resize/surface UAT required."
        if c.mascot and c.mascot.visible then
            assert(c.mascot.image.Image=="rbxassetid://"..Registry.Mascot.Idle.frames[1])
            assert(c.mascot.image.ScaleType==Enum.ScaleType.Fit)
            mascotStatus="Direct Image property assigned; IsLoaded at inspection="..tostring(c.mascot.image.IsLoaded)
        end
        assert(app:newChat())
        assert(app:appendLocalMessage(app.state.activeId,"assistant","Synthetic local native smoke message"))
        assert(c.pet and c.petMeta and c.petMeta.message.role=="assistant")
        assert(c.pet.image.Image=="rbxassetid://"..Registry.Pet.Idle.frames[1])
        assert(c.pet.image.ScaleType==Enum.ScaleType.Fit)
        local petStatus="Direct Image property assigned; IsLoaded at inspection="..tostring(c.pet.image.IsLoaded)
        assert(app:setSetting("PetEnabled",false)); assert(not c.pet.visible)
        assert(app:setSetting("PetEnabled",true)); assert(c.pet.visible)
        assert(app:close()); assert(not c.pet.visible)
        return {mascot=mascotStatus,pet=petStatus,note="Separate owner visual, touch, scrolling, keyboard and audio authorization UAT required."}
    end)
    app:destroy()
    assert(ok,result)
    return result
end
