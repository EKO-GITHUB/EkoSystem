local _, M = ...
local floor, ceil = math.floor, math.ceil

-- A world spans 64 x 64 tiles of 16 x 16 terrain cells. World X points
-- north and world Y points west, both measured from the map's center.
local function corner(id, n)
    local point = M.read(CreateVector2D, n, n)
    if not M.table(point) then return end
    local world, pos = M.read(C_Map.GetWorldPosFromMapPos, id, point)
    if not M.number(world) or not M.table(pos) then return end
    local x, y = M.read(pos.GetXY, pos)
    if type(x) == "number" and type(y) == "number" and math.abs(x) < 40000 and math.abs(y) < 40000 then
        return world, 512-y*0.03, 512-x*0.03
    end
end

-- Primary IDs win over alternate subareas shared by two images. For
-- disjoint discoveries with the same primary ID, use the closer center.
local function assign(grid, art, cells)
    local choices = {}
    for i, area in ipairs(art) do
        for rank, id in ipairs(area.ids) do
            local list = choices[id]
            if not list or rank == 1 and not list.primary then
                list = { primary = rank == 1 }
                choices[id] = list
            end
            if rank == 1 or not list.primary then list[#list+1] = i end
        end
    end
    for id, choicesForID in pairs(choices) do
        if cells[id] then
            for _, run in ipairs(cells[id]) do
                local y, x = floor(run/1048576), floor(run/1024)%1024
                if y+1 > grid.top and y < grid.bottom then
                    local endX = math.min(x+run%1024, ceil(grid.right)-1)
                    for column = math.max(x, floor(grid.left)), endX do
                        local row = grid.rows[y] or {}
                        grid.rows[y] = row
                        local index = choicesForID[1]
                        if #choicesForID > 1 then
                            local px = (column+0.5-grid.left)*grid.w
                            local py = (y+0.5-grid.top)*grid.h
                            local best = math.huge
                            for _, i in ipairs(choicesForID) do
                                local d = (art[i].cx-px)^2+(art[i].cy-py)^2
                                if d < best then index, best = i, d end
                            end
                        end
                        row[column] = index
                    end
                end
            end
        end
    end
end

-- Coalesce horizontal runs, then combine vertically matching spans.
-- Sample the outline on a fixed lattice so neighboring cells share dots.
local function geometry(grid, art)
    local pitch = 11*art.width/1002
    local function edge(i, j, x, y, length, vertical)
        if i == j or j and i > j then return end
        if j then grid.neighbors[j][i] = true end
        local start = vertical and y or x
        local first = (ceil(start/pitch-0.5)+0.5)*pitch
        for p = first, start+length, pitch do
            if p < start+length then
                grid.dots[#grid.dots+1] = { i, j, vertical and x or p, vertical and p or y }
            end
        end
    end
    local previous, empty = {}, {}
    for i in ipairs(art) do grid.neighbors[i] = {} end
    for y = floor(grid.top), ceil(grid.bottom)-1 do
        local row, spans = grid.rows[y], {}
        if row then
            local above, below = grid.rows[y-1] or empty, grid.rows[y+1] or empty
            local top = math.max(0, (y-grid.top)*grid.h)
            local bottom = math.min(art.height, (y+1-grid.top)*grid.h)
            for x, i in pairs(row) do
                local left = math.max(0, (x-grid.left)*grid.w)
                local right = math.min(art.width, (x+1-grid.left)*grid.w)
                edge(i, above[x], left, top, right-left)
                edge(i, below[x], left, bottom, right-left)
                edge(i, row[x-1], left, top, bottom-top, true)
                edge(i, row[x+1], right, top, bottom-top, true)
                if row[x-1] ~= i then
                    local stop = x+1
                    while row[stop] == i do stop = stop+1 end
                    local rect = previous[x]
                    if not rect or rect.stop ~= stop or rect.i ~= i then
                        local limit = math.min(art.width, (stop-grid.left)*grid.w)
                        rect = { i=i, stop=stop, x=left, y=top, w=limit-left }
                        grid.rects[#grid.rects+1] = rect
                        grid.covered[i] = true
                    end
                    rect.h = bottom-rect.y
                    spans[x] = rect
                end
            end
        end
        previous = spans
    end
end

-- Reuse the projection through discoveries and zoom changes. No world
-- conversion, edge generation or texture reads are needed on a cursor tick.
local last
function M.cellMap(id, art)
    if not C_Map.GetWorldPosFromMapPos then return end
    local world, left, top = corner(id, 0)
    local other, right, bottom = corner(id, 1)
    if not world or other ~= world or right <= left or bottom <= top then return end
    if last and last.art == art and last.world == world and last.left == left and last.top == top
        and last.right == right and last.bottom == bottom then return last end
    local cells = M.terrainCells(world)
    if not cells then return end
    local grid = { art=art, world=world, left=left, top=top, right=right, bottom=bottom,
        w=art.width/(right-left), h=art.height/(bottom-top),
        rows={}, covered={}, neighbors={}, rects={}, dots={} }
    assign(grid, art, cells)
    if not next(grid.rows) then return end
    geometry(grid, art)
    last = grid
    return grid
end

function M.cellAt(grid, p)
    local row = grid.rows[floor(grid.top+p.y*(grid.bottom-grid.top))]
    if row then return row[floor(grid.left+p.x*(grid.right-grid.left))] end
end
