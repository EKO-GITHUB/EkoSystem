return function(button)
    for _, child in ipairs(button.children) do
        if child.kind == "Frame" and child.point and child.point[1] == "TOPRIGHT" then return child end
    end
end
