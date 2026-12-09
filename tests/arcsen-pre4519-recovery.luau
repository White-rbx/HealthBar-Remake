do
    local api=loc.API
    local recovery,trace,policy=api.UIRecovery,api.GenerationTrace,api.RenderPolicy
    local function check(label,result) verify(label,result) end
    check("automatic recovery is disabled by default and only accepts 1–5",
        policy.recoveryLimit(nil)==0 and policy.recoveryLimit(6)==0 and policy.recoveryLimit(2.3)==0
        and policy.recoveryLimit(5)==5)
    local malformed=trace.issue("Marker extraction","MISMATCHED_BRACKETS","$.layout","A complete layout",nil)
    local pathIssue=trace.issue("Descriptor validation","CONTROL_BIND","$.layout.bind","A local numeric ref",nil)
    local calls,statuses=0,{}
    local function status(text) statuses[#statuses+1]=text end
    local function send(diagnostic)
        calls+=1
        assert(diagnostic:find("Expected:",1,true) and not diagnostic:find("private",1,true))
        return true,"candidate",{finishReason="STOP"}
    end
    local function current() return true end
    local function bad() return nil,"Descriptor validation failed",pathIssue end
    local result=recovery.run({RecoveryLimit=0},"Malformed descriptor",malformed,send,current,status,bad)
    check("Disabled does not issue a provider request",not result and calls==0)
    result=recovery.run({RecoveryLimit=5},"Malformed descriptor",malformed,send,current,status,bad)
    check("repeat of the same diagnostic halts even with unused attempts",not result and calls==2
        and statuses[#statuses]:find("Recovery Failed",1,true))
    calls=0
    result=recovery.run({RecoveryLimit=1},"Malformed descriptor",malformed,send,current,status,bad)
    check("a changing failure cannot exceed the selected attempt cap",not result and calls==1)
    local unsafe=trace.issue("Output contract","NATIVE_EXEC_DISABLED","$","declarative only",nil)
    calls=0
    result=recovery.run({RecoveryLimit=5},"Scripts blocked",unsafe,send,current,status,bad)
    check("permission and executable failures never trigger correction",not result and calls==0)
    result=recovery.run({RecoveryLimit=3},"Malformed descriptor",malformed,send,function() return false end,status,bad)
    check("cancellation before admission sends nothing",not result and calls==0)
    local alive=true
    result=recovery.run({RecoveryLimit=3},"Malformed descriptor",malformed,function(diagnostic)
        alive=false
        return send(diagnostic)
    end,function() return alive end,status,function() error("cancelled candidate must not validate") end)
    check("cancellation while the transport is running discards late data",not result and calls==1)
    calls=0
    result=recovery.run({RecoveryLimit=5},"Malformed descriptor",malformed,send,current,status,function()
        return {value="validated"}
    end)
    check("recovery stops after the first validated descriptor",result.value=="validated" and calls==1
        and statuses[#statuses]=="Recovery Successful")
    local originalPrefs=api.ChatPreferences
    api.ChatPreferences={NewAIResponse=true,Rendering=policy.normalize()}
    api.ChatUIMode="Allow"
    local data,body
    for raw,doc in pairs(nativeExamples) do
        if doc.title=="Responsive dashboard" then data,body=doc,raw end
    end
    local info={finishReason="STOP"}
    local wire="[[ARCSEN_NATIVE]]"..body.."[[/ARCSEN_NATIVE]]"
    local decode=s.HttpService.JSONDecode
    s.HttpService.JSONDecode=function(_,raw) return assert(nativeExamples[raw] or promptExamples[raw]) end
    local original,protected=api.ProtectNativeResponse("Keep this explanation.\n[[ARCSEN_NATIVE]]{]\n[[/ARCSEN_NATIVE]]\nKeep this tail.",info)
    local meta={NativeIntent="composition",NativeResponseEnabled=true,ChatUIMode="Allow",RecoveryLimit=2}
    local validate=recovery.prepare(original,protected,meta)
    local fixed=validate(wire,info)
    check("production Native recovery keeps preceding and following prose and inserts one block",
        fixed and #fixed.protected==2 and api.RestoreNativeResponse(fixed.prose,fixed.protected):find("Keep this explanation.",1,true)
        and api.RestoreNativeResponse(fixed.prose,fixed.protected):find("Keep this tail.",1,true)
        and fixed.protected[1].text==wire)
    check("multiple native candidates are left for manual repair",not recovery.prepare(original,{protected[1],protected[1]},meta))
    check("the replacement envelope rejects prose, extra action markers and multiple blocks",
        not recovery.envelope("new prose "..wire,true) and not recovery.envelope(wire..wire,true)
        and not recovery.envelope(wire.."\n[[ARCSEN_LUA_SCRIPT]]",true))
    check("unreadable scientific data leaves correction to manual Retry",
        not recovery.prepare(original,protected,{NativeIntent="science",NativeResponseEnabled=true,ChatUIMode="Allow"}))
    local sceneRaw
    for raw,doc in pairs(promptExamples) do if doc.title=="Cube" then sceneRaw=raw end end
    local sceneMeta={SceneIntent={},ExpectsChatUI=true,ChatUIMode="Allow",NativeResponseEnabled=true}
    local repairScene=recovery.prepare("Original scene explanation.\n[[ARCSEN_UI:{]",nil,sceneMeta)
    local corrected=repairScene("[[ARCSEN_UI:"..sceneRaw.."]]",info)
    check("production scene recovery preserves original prose and returns a validated scene",corrected and corrected.spec.scene3d
        and corrected.prose:find("Original scene explanation.",1,true) and not corrected.prose:find("ARCSEN_UI",1,true))
    api.ChatUIMode="Don't"
    check("revoked UI permission rejects new recovery",not recovery.prepare("old prose",nil,sceneMeta))
    api.ChatUIMode="Allow"
    s.HttpService.JSONDecode=decode
    api.ChatPreferences=originalPrefs
end
