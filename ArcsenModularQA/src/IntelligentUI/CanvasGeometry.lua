-- Shared bounded 2D geometry; normalized coordinate space with native Frame primitives.
local Geometry={}
function Geometry.line(x,y,x2,y2,width,height)
    local ax,ay,bx,by=x*width,y*height,x2*width,y2*height
    return (ax+bx)/2,(ay+by)/2,math.sqrt((bx-ax)^2+(by-ay)^2),math.deg(math.atan2(by-ay,bx-ax))
end
function Geometry.polygon(points,rotation,width,height)
    local pts={}; local cx,cy=0,0
    for _,p in ipairs(points) do cx+=p[1]*width; cy+=p[2]*height end
    cx/= #points; cy/= #points
    local a=math.rad(rotation or 0)
    for _,p in ipairs(points) do
        local x,y=p[1]*width-cx,p[2]*height-cy
        table.insert(pts,{(cx+x*math.cos(a)-y*math.sin(a))/width,(cy+x*math.sin(a)+y*math.cos(a))/height})
    end
    local result={}; local n=24
    for row=0,n-1 do
        local y=(row+.5)/n; local xs={}
        for i,p in ipairs(pts) do
            local q=pts[i%#pts+1]
            if (p[2]<=y and y<q[2]) or (q[2]<=y and y<p[2]) then
                table.insert(xs,p[1]+(y-p[2])*(q[1]-p[1])/(q[2]-p[2]))
            end
        end
        table.sort(xs)
        for i=1,#xs-1,2 do
            local x1,x2=math.clamp(xs[i],0,1),math.clamp(xs[i+1],0,1)
            if x2>x1 then table.insert(result,{x=x1,y=row/n,w=x2-x1,h=1/n}) end
        end
    end
    return result
end
return Geometry
