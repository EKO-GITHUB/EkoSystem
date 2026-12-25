if GetLocale() ~= "zhTW" then return end
local _, T = ...
local L = T.L

L.travel = "旅行"
L.paths = "飛行路線"
L.hint = "將滑鼠移到目的地上可查看預估飛行時間。飛行時，進度條會顯示剩餘時間和速度。完成飛行後，估算會更準確。"
L.placement = "飛行進度條位置"
L.move = "移動進度條"
L.moveHint = "拖曳範例可調整此帳號的進度條位置。按右鍵可重設位置。"
L.sample = "拖曳以移動 · 按右鍵重設"
L.estimate = "預估飛行時間 · %s"
L.unknown = "飛行時間未知"
L.remaining = "約剩 %s，共 %s"
L.elapsed = "已經過 %s"
L.speed = "%d 碼/秒"
L.conflict = "%s 也會顯示飛行時間。在這裡關閉「%s」即可避免重複計時。"
L.credit = "飛行時間資料由 InFlight 提供。"

L.automation = "自動化"
L.services = "自動開啟 NPC 服務"
L.servicesHint = "商店、銀行、訓練師或飛行地圖是唯一選項時自動開啟。按住 Shift 可略過。自動修理和自動販售垃圾物品的設定仍然有效。"
L.serviceKeywords = "交談 商人 商販 銀行員 飛行管理員"
L.serviceConflict = "%s 也會自動選擇對話。請在此關閉「%s」以免重複選擇。"

L.ranks = "自動升級法術等級"
L.ranksHint = "非戰鬥狀態下，將法術按鈕和點擊施法綁定換成你已學會的最高等級。要保留較低等級，請使用巨集。"
L.ranksMoved = "已換成最高等級：%s。"
L.rankKeywords = "快捷列 按鈕 點擊施法 訓練師 新等級"
L.ranksConflict = "%s 也會升級法術等級。請在此關閉「%s」，只使用其中一個。"

L.warnings = "警告"
L.breath = "呼吸不足警告"
L.breathHint = "在水下呼吸條降至 25% 時播放音效，並在呼吸條旁閃爍警告。浮出水面後停止。"
L.breathAlert = "呼吸不足"
L.breathKeywords = "水下 溺水 潛水 游泳 換氣"
L.breathConflict = "%s 也可以發出呼吸不足警告。請在此關閉「%s」以免重複警告。"
