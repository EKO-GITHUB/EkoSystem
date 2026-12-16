if GetLocale() ~= "zhTW" then return end
local _, B = ...
local L = B.L

L.combined = "EKO 背包介面"
L.backpack = "背包"
L.bag = "背包 %d"
L.reagents = "材料"
L.hint = "背包編號只變更顯示順序。整理會移動物品。滑鼠停留在設定上可查看詳細資訊。"
L.sort = "開啟時整理"
L.count = "顯示剩餘空間"
L.sortNow = "整理"
L.free = "空格 %d / %d"
L.busy = "整理已暫停。請關閉其他互動視窗並放下游標上的物品。"
L.unsupported = "無法整合背包，已保留暴雪設定。"
L.conflict = "已載入 %s。若功能重複，可在此關閉「%s」。"
