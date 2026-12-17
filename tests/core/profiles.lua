return function(eq, P, ctx)
    eq(P.new({ version = 42 }), nil)

    local db = P.new()
    for i, layer in ipairs(P.order) do
        local value = i % 2 == 0
        local undo = P.set(db, ctx, "sample", layer, "enabled", value)
        assert(undo)
        local result, source = P.resolve(db, ctx, "sample", "enabled", true)
        eq(result, value)
        eq(source, layer)
    end
    for i = #P.order, 1, -1 do
        local _, source = P.resolve(db, ctx, "sample", "enabled", true)
        eq(source, P.order[i])
        P.set(db, ctx, "sample", P.order[i], "enabled", nil)
    end
    return db
end
