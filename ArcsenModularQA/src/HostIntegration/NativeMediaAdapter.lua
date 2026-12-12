-- Optional owned Roblox Sound/VideoFrame implementation. The host must approve assets and native playback.
local N={}
function N.create(v,p)
    if v.options.nativeMediaAuthorized~=true then return nil end
    return {kind="host",authorized=true,open=function(request,cb)
        local R=v.renderer;local scope=R:scope(nil);local video=request.kind=="Video"
        local U=v.env.UDim2
        local obj
        local ok,err=pcall(function()
            if video then obj=R:make(scope,"VideoFrame","OwnedVideoPreview",p.root,{Size=U.new(1,-8,0,160),BackgroundTransparency=0,
                Video="rbxassetid://"..request.id,Volume=.5,Looped=false,Playing=false})
            else obj=R:make(scope,"Sound","OwnedAudio",p.root,{SoundId="rbxassetid://"..request.id,Volume=.5,PlaybackSpeed=1,Looped=false,PlayOnRemove=false})end
        end)
        if not ok then scope:destroy();error("MEDIA_UNAVAILABLE",0)end
        local ready,active,job,dead=false,false,nil,false
        local function halt()active=false;if job then job();job=nil end end
        local function poll()
            if dead or not active then return end
            local ok,t=pcall(function()return obj.TimePosition end);if ok then cb.time(t)end
            if not video then local good,n=pcall(function()return obj.PlaybackLoudness end);if good and type(n)=="number" and n==n then cb.samples({kind="amplitude",values={math.clamp(n/1000,0,1)}})end end
            if active and v.env.after then job=v.env.after(.2,poll)end
        end
        local function loaded()
            if dead or ready then return end
            if obj.IsLoaded==true and type(obj.TimeLength)=="number" and obj.TimeLength>0 then ready=true;cb.ready(obj.TimeLength)end
        end
        scope:connect(obj:GetPropertyChangedSignal("IsLoaded"),loaded)
        if obj.Loaded then scope:connect(obj.Loaded,loaded)end
        if obj.Ended then scope:connect(obj.Ended,function()halt();cb.ended()end)end
        loaded()
        return {dispose=function()if dead then return end;dead=true;halt();pcall(function()if video then obj:Pause()else obj:Stop()end end);scope:destroy()end,
            control=function(op,x)
                if dead or not ready then return false end
                local success=pcall(function()
                    if op=="play"then obj:Play();if not active then active=true;poll()end
                    elseif op=="pause"then obj:Pause();halt()
                    elseif op=="stop"then if video then obj:Pause();obj.TimePosition=0 else obj:Stop()end;halt()
                    elseif op=="seek"then obj.TimePosition=x
                    elseif op=="volume"then obj.Volume=x
                    elseif op=="speed"and not video then obj.PlaybackSpeed=x else error("UNSUPPORTED")end
                end)
                return success
            end}
    end}
end
return N
