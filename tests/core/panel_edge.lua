return function(panel, eq)
    local strips = 0
    for _, child in ipairs(panel.children) do
        local anchor, _, _, x, y = child:GetPoint()
        if child.kind == "Texture" and anchor == "TOPLEFT" and x == 0 and y == 0
            and child:GetHeight() <= 2 and child:GetWidth() > 100 then
            strips = strips+1
        end
    end
    eq(strips, 0)
end
