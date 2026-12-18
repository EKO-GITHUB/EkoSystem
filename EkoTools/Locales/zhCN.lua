if GetLocale() ~= "zhCN" then return end
local _, T = ...
local L = T.L

L.travel = "旅行"
L.paths = "飞行路线"
L.hint = "将鼠标悬停在目的地上可查看预计飞行时间。飞行时，进度条会显示剩余时间和速度。完成飞行后，估算将更准确。"
L.placement = "飞行进度条位置"
L.move = "移动进度条"
L.moveHint = "拖动示例可调整本账号的进度条位置。右键点击可重置位置。"
L.sample = "拖动以移动 · 右键点击以重置"
L.estimate = "预计飞行时间 · %s"
L.unknown = "飞行时间未知"
L.remaining = "约剩 %s，共 %s"
L.elapsed = "已用时 %s"
L.speed = "%d 码/秒"
L.conflict = "%s 也会显示飞行时间。在这里关闭“%s”即可避免重复计时。"
L.credit = "飞行时间数据由 InFlight 提供。"
