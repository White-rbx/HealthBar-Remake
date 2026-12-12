-- Analytic classroom models, never external game-world physics. All units are illustrative SI.
local P={}
local G=9.81
local TAU=2*math.pi
local function parameter(label,unit,default,min,max,step) return {label=label,unit=unit,default=default,min=min,max=max,step=step} end
P.order={"acceleration","gravity","friction","collision","toss","pendulum","spring","wave","optics","magnetic","circuit","buoyancy"}
P.scenarios={
 acceleration={title="Constant acceleration",duration=6,formula="x = v₀t + ½at²; v = v₀ + at",description="A dot moves on a straight classroom axis. Acceleration stays constant; negative values indicate the opposite direction.",
    params={velocity=parameter("Initial velocity","m/s",1,-3,3,.5),acceleration=parameter("Acceleration","m/s²",.5,-2,2,.25)},order={"velocity","acceleration"}},
 gravity={title="Gravity and vertical displacement",duration=3,formula="s = ½gt²; v = gt",description="An isolated dot starts at rest in an ideal uniform field. Air resistance and ground contact are omitted; this is a displacement illustration only.",
    params={gravity=parameter("Classroom field g","m/s²",G,0,10,.5)},order={"gravity"}},
 friction={title="Friction on a line",duration=6,formula="a = −μg; v = max(0,v₀ − μgt)",description="A generic sliding block slows under constant kinetic friction and stays stopped. No reacceleration or engineering design.",
    params={velocity=parameter("Initial speed","m/s",2,0,4,.5),friction=parameter("Coefficient μ","",.2,0,.8,.1)},order={"velocity","friction"}},
 collision={title="Equal-mass elastic collision",duration=6,formula="Identical masses exchange velocities in an ideal head-on contact",description="Two abstract colored discs exchange motion in a frictionless one-dimensional classroom animation at t = 2 s. No impact force, material, or damage model.",
    params={speed=parameter("Diagram speed","unit/s",1,0,2,.25)},order={"speed"}},
 toss={title="Combined horizontal and vertical motion",duration=2,formula="x = ut; y = vt − ½gt²",description="A small abstract dot illustrates independent coordinate components for a short time. No destination, impact, range, targeting, or real launch design is computed.",
    params={horizontal=parameter("Horizontal component","m/s",1,0,3,.5),vertical=parameter("Upward component","m/s",2,0,3,.5),gravity=parameter("Classroom field g","m/s²",G,0,10,.5)},order={"horizontal","vertical","gravity"}},
 pendulum={title="Small-angle pendulum",duration=30,formula="θ ≈ θ₀cos(√(g/L)t); T = 2π√(L/g)",description="Ideal point mass, massless rigid support, small-angle approximation (at most 15°), no friction.",
    params={length=parameter("Length L","m",1,.25,3,.25),angle=parameter("Initial angle","°",10,-15,15,1)},order={"length","angle"}},
 spring={title="Damped spring oscillator",duration=30,formula="ω = √(k/m − d²); x = A exp(−dt)cos(ωt)",description="Ideal linear spring, underdamped analytic classroom model. Initial velocity is −dA; d is a decay rate, not a measured material property.",
    params={mass=parameter("Mass m","kg",1,.5,2,.25),stiffness=parameter("Spring constant k","N/m",4,1,10,.5),
      amplitude=parameter("Amplitude A","m",.5,0,1,.1),damping=parameter("Decay rate d","s⁻¹",.1,0,.5,.05)},order={"mass","stiffness","amplitude","damping"}},
 wave={title="Sinusoidal traveling wave",duration=30,formula="y = A sin(2π(x/λ − ft)); T = 1/f",description="Ideal one-dimensional sinusoid. Frequency zero gives a static spatial pattern, with no finite oscillation period.",
    params={amplitude=parameter("Amplitude A","m",1,0,2,.25),frequency=parameter("Frequency f","Hz",1,0,3,.25),
      wavelength=parameter("Wavelength λ","m",2,.5,4,.5)},order={"amplitude","frequency","wavelength"}},
 optics={title="Reflection and refraction",static=true,formula="θᵣ = θᵢ; n₁sinθᵢ = n₂sinθₜ",description="Ideal planar interface between two transparent media. Angles are measured from the normal; total internal reflection shown when refraction is undefined. Diagram only.",
    params={angle=parameter("Incident angle","°",30,0,70,5),n1=parameter("Refractive index n₁","",1,1,2,.1),n2=parameter("Refractive index n₂","",1.5,1,2,.1)},order={"angle","n1","n2"}},
 magnetic={title="Qualitative magnetic field",static=true,formula="Field lines are schematic, not numerical solutions",description="Illustrative closed loops around a bar magnet. Outside the magnet arrows conventionally point north to south. No field-strength or electromagnet construction model.",params={},order={}},
 circuit={title="Ideal low-voltage circuit diagram",static=true,formula="I = V/R",description="Abstract direct-current circuit with a single ideal resistor, positive resistance and a tiny fictional voltage. No wiring or construction instructions.",
    params={voltage=parameter("Illustrative voltage","V",2,0,3,.25),resistance=parameter("Resistance","Ω",20,10,100,5)},order={"voltage","resistance"}},
 buoyancy={title="Displaced fluid and buoyancy",static=true,formula="Fᵦ = ρgVdisplaced",description="Still uniform ideal fluid; submerged fraction is an illustrative independent parameter. Calculates upward buoyant force, not equilibrium stability or engineering performance.",
    params={density=parameter("Illustrative fluid density","kg/m³",1000,700,1200,50),volume=parameter("Abstract volume","m³",.004,.001,.01,.001),
      fraction=parameter("Submerged fraction","",.5,0,1,.1)},order={"density","volume","fraction"}},
}
function P.finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
function P.params(scenario,raw)
    local s=P.scenarios[scenario]; if not s or type(raw)~="table" or getmetatable(raw)~=nil then return nil,"PHYSICS_PARAMETERS" end
    local p={}
    for k,v in pairs(raw) do
        local q=s.params[k]; if not q or not P.finite(v) or v<q.min or v>q.max then return nil,"PHYSICS_PARAMETER_RANGE" end
    end
    for k,q in pairs(s.params) do p[k]=raw[k]==nil and q.default or raw[k] end
    return p
end
-- Input has already been schema/controller validated; public callers also get range checking.
function P.evaluate(scenario,raw,t)
    local p,err=P.params(scenario,raw); if not p then return nil,err end
    if not P.finite(t) then return nil,"SIMULATION_TIME" end
    local s=P.scenarios[scenario]; t=math.clamp(t,0,s.duration or 0)
    local r={t=t}
    if scenario=="acceleration" then r.x=p.velocity*t+.5*p.acceleration*t*t; r.v=p.velocity+p.acceleration*t; r.a=p.acceleration
    elseif scenario=="gravity" then r.x=.5*p.gravity*t*t; r.v=p.gravity*t; r.a=p.gravity
    elseif scenario=="friction" then
        local a=p.friction*G; local moving=a==0 and t or math.min(t,p.velocity/a)
        r.x=p.velocity*moving-.5*a*moving*moving; r.v=math.max(0,p.velocity-a*t); r.a=r.v>0 and -a or 0
    elseif scenario=="collision" then
        r.x1=-2*p.speed+p.speed*math.min(t,2); r.x2=.5+p.speed*math.max(0,t-2)
        r.v1=t<2 and p.speed or 0; r.v2=t<2 and 0 or p.speed
    elseif scenario=="toss" then r.x=p.horizontal*t; r.y=p.vertical*t-.5*p.gravity*t*t; r.vx=p.horizontal; r.vy=p.vertical-p.gravity*t
    elseif scenario=="pendulum" then
        local omega=math.sqrt(G/p.length); r.angle=p.angle*math.cos(omega*t); r.period=TAU/omega; r.omega=omega
    elseif scenario=="spring" then
        local omega=math.sqrt(p.stiffness/p.mass-p.damping^2); local e=p.amplitude*math.exp(-p.damping*t)
        r.x=e*math.cos(omega*t); r.v=e*(-p.damping*math.cos(omega*t)-omega*math.sin(omega*t)); r.period=TAU/omega
    elseif scenario=="wave" then r.y=p.amplitude*math.sin(-TAU*p.frequency*t); r.period=p.frequency>0 and 1/p.frequency or nil; r.speed=p.wavelength*p.frequency
    elseif scenario=="optics" then
        local z=p.n1*math.sin(math.rad(p.angle))/p.n2; r.reflected=p.angle; r.total=z>1
        if not r.total then r.refracted=math.deg(math.asin(math.clamp(z,-1,1))) end
    elseif scenario=="circuit" then r.current=p.voltage/p.resistance
    elseif scenario=="buoyancy" then r.displaced=p.volume*p.fraction; r.force=p.density*G*r.displaced
    end
    return r
end
P.G=G
P.TAU=TAU
return P
