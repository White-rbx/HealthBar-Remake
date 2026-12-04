do
    local api=loc.API
    local version=ver.sion:match("^%s*(.-)%s*$")
    assert(version=="UIs 7.3.52-rc.1.2.1")
    local issue={code="UNSUPPORTED_FIELD",path="$.layout.children[1].extra",reason="Unknown field"}
    local saved=api.ChatPreferences
    api.ChatPreferences={ErrorDetail="Developer"}
    local detail=api.NativeDiagnosticText("Schema Validation",1,"interactive-panel",issue)
    assert(detail:find(issue.path,1,true) and detail:find(issue.code,1,true))
    api.ChatPreferences.ErrorDetail="Simple"
    local simple=api.NativeDiagnosticText("Schema Validation",1,"interactive-panel",issue)
    assert(simple:find("Check the component fields",1,true) and not simple:find(issue.path,1,true))
    api.ChatPreferences=saved
    print("PASS RC.1 retains both detailed and Simple Native error rendering")

    local request="Make an interactive native 3D wireframe mountain with orbit camera controls, zoom, and Reset View. Keep the mountain stationary."
    local inferred=assert(api.GetSceneIntent(request))
    local restored=api.CopySceneIntent({graph=true,motion=false,arbitrary="ignored"},inferred)
    assert(restored.orbitCamera and restored.syntheticTerrain and restored.stationary and restored.resetView and not restored.motion)
    assert(restored.arbitrary==nil)
    local constrained=api.CopySceneIntent({orbitCamera=false,stationary=false},inferred)
    assert(not constrained.orbitCamera and not constrained.stationary)
    print("PASS older Retry records recover missing scene flags from inferred intent and preserve explicit values")
end
