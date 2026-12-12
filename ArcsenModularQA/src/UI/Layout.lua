-- Logical dimensions; native view supplies actual scaled measurements.
local Layout = {}
function Layout.window(width, height)
    local narrow = width < 640 or height > width
    return {narrow = narrow, width = narrow and 0.96 or 0.8,
        height = narrow and 0.90 or 0.8, sidebar = narrow and 1 or 0.30}
end
function Layout.composer(height, measured, keyboard, autoResize)
    height = math.max(1, height)
    keyboard = math.clamp(keyboard or 0, 0, math.max(0, height-46))
    local remaining = math.max(1, height-keyboard)
    local maxHeight = math.max(1, math.min(180, math.floor(remaining * 0.30)))
    local minHeight = math.min(50, math.max(1, remaining-20))
    local composer = autoResize and math.clamp(measured+12, minHeight, math.max(minHeight, maxHeight)) or minHeight
    return {composer = composer, scroll = math.max(0, remaining-composer), keyboard = keyboard,
        panel = math.max(0, math.min(336, remaining-composer-8))}
end
return Layout
