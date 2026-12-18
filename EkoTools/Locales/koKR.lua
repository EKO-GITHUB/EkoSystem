if GetLocale() ~= "koKR" then return end
local _, T = ...
local L = T.L

L.travel = "이동"
L.paths = "비행 경로"
L.hint = "목적지에 마우스를 올리면 예상 시간이 표시됩니다. 비행 중에는 막대에 남은 시간과 속도가 표시되며, 비행을 완료하면 예상 시간이 더 정확해집니다."
L.placement = "비행 막대 위치"
L.move = "막대 이동"
L.moveHint = "미리 보기를 끌어 계정 전체에 적용할 위치를 정하세요. 우클릭하면 위치가 초기화됩니다."
L.sample = "끌어서 이동 · 우클릭으로 초기화"
L.estimate = "예상 비행 시간 · %s"
L.unknown = "비행 시간 알 수 없음"
L.remaining = "약 %s 남음 (총 %s)"
L.elapsed = "%s 경과"
L.speed = "%d야드/초"
L.conflict = "%s에서도 비행 시간을 표시합니다. 타이머가 겹치면 여기에서 %s 기능을 끄세요."
L.credit = "비행 시간 데이터 제공 · InFlight"
