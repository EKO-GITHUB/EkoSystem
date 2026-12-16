if GetLocale() ~= "zhCN" then return end
local _, B = ...
local L = B.L

L.combined = "EKO 背包界面"
L.backpack = "行囊"
L.bag = "背包 %d"
L.reagents = "材料"
L.hint = "背包编号只改变显示顺序。整理会移动物品。将鼠标悬停在设置上可查看详情。"
L.sort = "打开时整理"
L.count = "显示空位"
L.sortNow = "整理"
L.free = "空位 %d / %d"
L.busy = "整理已暂停。请关闭其他交互窗口并清空鼠标上的物品。"
L.unsupported = "无法整合背包，已保留暴雪设置。"
L.conflict = "已加载 %s。如功能重复，可在这里关闭“%s”。"
