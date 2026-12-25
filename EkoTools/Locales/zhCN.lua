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

L.automation = "自动化"
L.services = "自动打开NPC服务"
L.servicesHint = "商店、银行、训练师或飞行地图是唯一选项时自动打开。按住Shift可跳过。自动修理和自动出售垃圾物品的设置仍然有效。"
L.serviceKeywords = "交谈 商人 商贩 银行职员 飞行管理员"
L.serviceConflict = "%s也会自动选择对话。请在此关闭“%s”以免重复选择。"

L.ranks = "自动升级法术等级"
L.ranksHint = "非战斗状态下，将法术按钮和点击施法绑定换成你已学会的最高等级。要保留较低等级，请使用宏。"
L.ranksMoved = "已换成最高等级：%s。"
L.rankKeywords = "动作条 按钮 点击施法 训练师 新等级"
L.ranksConflict = "%s也会升级法术等级。请在此关闭“%s”，只使用其中一个。"

L.warnings = "警告"
L.breath = "呼吸不足警告"
L.breathHint = "在水下呼吸条降至25%时播放声音，并在呼吸条旁闪烁警告。浮出水面后停止。"
L.breathAlert = "呼吸不足"
L.breathKeywords = "水下 溺水 潜水 游泳 换气"
L.breathConflict = "%s也可以发出呼吸不足警告。请在此关闭“%s”以免重复警告。"
