-- Bounded normalized geometry plans; math is separate from native Instance updates.
local P=if script then require(script.Parent.EducationPhysics) else require("./EducationPhysics")
local Charts=if script then require(script.Parent.Charts) else require("./Charts")
local G={MAX_LINES=40,MAX_DOTS=4,SAMPLES=40}
local function norm(v) return math.clamp(v,.025,.975) end
local function line(plan,x,y,x2,y2,c)
    if #plan.lines<G.MAX_LINES then table.insert(plan.lines,{x=norm(x),y=norm(y),x2=norm(x2),y2=norm(y2),color=c or "#6BC5FF"}) end
end
local function dot(plan,x,y,c)
    if #plan.dots<G.MAX_DOTS then table.insert(plan.dots,{x=norm(x),y=norm(y),color=c or "#FFCF73"}) end
end
local function formatted(v,unit) return Charts.format(v,unit and " "..unit or "") end
local function graph(g,duration,t,func,lo,hi,window)
    -- Time graph over the complete bounded scenario; latest value is marked on the same axis.
    line(g,.04,.75,.96,.75,"#59758B")
    window=math.min(duration,window or duration); local start=math.clamp(t-window/2,0,duration-window)
    local lastX,lastY
    local function y(v) return .94-.34*math.clamp((v-lo)/math.max(hi-lo,.001),0,1) end
    for i=1,24 do
        local f=(i-1)/23; local x=.04+.92*f; local yy=y(func(start+f*window))
        if lastX then line(g,lastX,lastY,x,yy,"#79D9A2") end
        lastX,lastY=x,yy
    end
    dot(g,.04+.92*(t-start)/window,y(func(t)),"#79D9A2")
    return start,start+window
end
function G.physics(id,p,t)
    local r=assert(P.evaluate(id,p,t)); local s=P.scenarios[id]
    local g={lines={},dots={},readout="",legend=""}; local d=s.duration or 0
    if id=="acceleration" or id=="gravity" or id=="friction" then
        local bound=id=="acceleration" and 60 or id=="gravity" and 50 or 25
        if id=="gravity" then
            line(g,.5,.06,.5,.48,"#59758B"); dot(g,.5,.06+.42*r.x/bound)
        else
            line(g,.04,.28,.96,.28,"#59758B"); dot(g,.5+.44*r.x/bound,.28)
        end
        local lo=id=="acceleration" and -bound or 0
        graph(g,d,r.t,function(x) return P.evaluate(id,p,x).x end,lo,bound)
        g.legend="Top: motion · Bottom: displacement vs time (m, seconds)"
        g.readout="Position/displacement: "..formatted(r.x,"m").."  |  Velocity: "..formatted(r.v,"m/s").."  |  Acceleration: "..formatted(r.a,"m/s²")
    elseif id=="collision" then
        line(g,.04,.28,.96,.28,"#59758B")
        dot(g,.5+r.x1*.065,.28,"#FFCF73"); dot(g,.5+r.x2*.065,.28,"#79D9A2")
        graph(g,d,r.t,function(x) return P.evaluate(id,p,x).x2 end,0,9)
        g.legend="Top: two abstract discs · Bottom: second disc position vs time"
        g.readout="Disc A position "..formatted(r.x1,"unit").." · v₁ "..formatted(r.v1,"unit/s").." | Disc B position "..formatted(r.x2,"unit").." · v₂ "..formatted(r.v2,"unit/s")
    elseif id=="toss" then
        line(g,.05,.31,.95,.31,"#59758B"); line(g,.12,.06,.12,.54,"#59758B")
        dot(g,.12+.112*r.x,.31-.011*r.y)
        graph(g,d,r.t,function(x) return P.evaluate(id,p,x).y end,-20,6)
        g.legend="Top: generic coordinate dot · Bottom: signed vertical displacement vs time"
        g.readout="x "..formatted(r.x,"m").." · y "..formatted(r.y,"m").." · vₓ "..formatted(r.vx,"m/s").." · vᵧ "..formatted(r.vy,"m/s")
    elseif id=="pendulum" then
        local a=math.rad(r.angle); local len=.13+.10*p.length
        line(g,.5,.05,.5+len*math.sin(a),.05+len*math.cos(a)); dot(g,.5+len*math.sin(a),.05+len*math.cos(a))
        local a0,a1=graph(g,d,r.t,function(x) return P.evaluate(id,p,x).angle end,-15,15,2*r.period)
        g.legend="Top: schematic pendulum · Bottom: angle vs time ("..Charts.format(a0).."–"..Charts.format(a1).." s)"
        g.readout="Angle: "..formatted(r.angle,"°").."  |  Period: "..formatted(r.period,"s")
    elseif id=="spring" then
        local endpoint=.62+.25*r.x; local lx,ly=.07,.28
        for i=1,11 do local x=.07+(endpoint-.07)*i/11; local y=i==11 and .28 or .28+(i%2==0 and -.05 or .05)
            line(g,lx,ly,x,y); lx,ly=x,y end
        dot(g,endpoint,.28)
        local a0,a1=graph(g,d,r.t,function(x) return P.evaluate(id,p,x).x end,-1,1,2*r.period)
        g.legend="Top: mass and spring · Bottom: displacement vs time ("..Charts.format(a0).."–"..Charts.format(a1).." s)"
        g.readout="x "..formatted(r.x,"m").." · v "..formatted(r.v,"m/s").." · Period "..formatted(r.period,"s")
    elseif id=="wave" then
        line(g,.04,.5,.96,.5,"#59758B"); local prevX,prevY
        for i=1,G.SAMPLES do local f=(i-1)/(G.SAMPLES-1); local x=.04+.92*f
            local y=.5-.21*p.amplitude*math.sin(P.TAU*(f*4/p.wavelength-p.frequency*r.t))
            if prevX then line(g,prevX,prevY,x,y) end; prevX,prevY=x,y
        end
        g.legend="Spatial wave snapshot: horizontal distance 0–4 m; vertical displacement"
        g.readout="Amplitude "..formatted(p.amplitude,"m").." · f "..formatted(p.frequency,"Hz").." · T "..(r.period and formatted(r.period,"s") or "no finite period").." · wave speed "..formatted(r.speed,"m/s")
    elseif id=="optics" then
        local a=math.rad(p.angle); local len=.45
        line(g,.05,.5,.95,.5,"#59758B"); line(g,.5,.05,.5,.95,"#59758B")
        line(g,.5-len*math.sin(a),.5-len*math.cos(a),.5,.5,"#FFCF73")
        line(g,.5,.5,.5+len*math.sin(a),.5-len*math.cos(a),"#79D9A2")
        if r.refracted then local b=math.rad(r.refracted); line(g,.5,.5,.5+len*math.sin(b),.5+len*math.cos(b),"#6BC5FF") end
        g.legend="Yellow: incident · green: reflected · blue: refracted · grey: normal/interface"
        g.readout="Reflected "..formatted(r.reflected,"°").." · "..(r.total and "Total internal reflection" or "Refracted "..formatted(r.refracted,"°"))
    elseif id=="magnetic" then
        line(g,.35,.5,.65,.5,"#D795D7"); dot(g,.35,.5,"#FF8686"); dot(g,.65,.5,"#6BC5FF")
        for _,a in ipairs({.13,.27}) do
            for _,sign in ipairs({-1,1}) do
                local px,py=.35,.5
                for i=1,8 do local f=i/8; local x=.35+.3*f; local y=.5+sign*a*math.sin(math.pi*f); line(g,px,py,x,y); px,py=x,y end
            end
        end
        line(g,.48,.365,.51,.37,"#79D9A2"); line(g,.48,.375,.51,.37,"#79D9A2")
        line(g,.48,.635,.51,.63,"#79D9A2"); line(g,.48,.625,.51,.63,"#79D9A2")
        g.legend="Red N, blue S; exterior paths N → S; schematic return path inside"
        g.readout="Qualitative field lines only; no measured field strength or vector solver."
    elseif id=="circuit" then
        line(g,.2,.2,.35,.2); line(g,.65,.2,.8,.2); line(g,.8,.2,.8,.8); line(g,.8,.8,.2,.8); line(g,.2,.8,.2,.55)
        line(g,.2,.45,.2,.2); line(g,.14,.45,.26,.45,"#FFCF73"); line(g,.17,.55,.23,.55,"#FFCF73")
        line(g,.65,.15,.65,.25,"#79D9A2"); line(g,.35,.15,.35,.25,"#79D9A2"); line(g,.35,.15,.65,.15,"#79D9A2"); line(g,.35,.25,.65,.25,"#79D9A2")
        g.legend="Schematic source (left) and ideal resistor region (top); closed loop only."
        g.readout="V = "..formatted(p.voltage,"V").." · R = "..formatted(p.resistance,"Ω").." · I = "..formatted(r.current,"A")
    elseif id=="buoyancy" then
        line(g,.04,.5,.96,.5); local center=.5+(p.fraction-.5)*.35
        local x1,x2,y1,y2=.37,.63,center-.175,center+.175
        line(g,x1,y1,x2,y1,"#FFCF73"); line(g,x2,y1,x2,y2,"#FFCF73"); line(g,x2,y2,x1,y2,"#FFCF73"); line(g,x1,y2,x1,y1,"#FFCF73")
        if r.force>0 then line(g,.5,center,.5,math.max(.04,center-.24),"#79D9A2") end
        g.legend="Blue: surface · yellow: abstract block · green: upward buoyant force"
        g.readout="Displaced volume "..formatted(r.displaced,"m³").." · Buoyant force "..formatted(r.force,"N")
    end
    return g
end
return G
