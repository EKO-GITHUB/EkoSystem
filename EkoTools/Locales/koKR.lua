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

L.dialogue = "대화"
L.services = "NPC 서비스 자동 열기"
L.servicesHint = "선택지가 하나뿐이면 상점, 은행, 상급자 또는 비행 지도를 엽니다. Shift를 누르고 있으면 건너뜁니다. 자동 수리와 자동 판매 설정은 그대로 적용됩니다."
L.serviceKeywords = "대화 상인 은행원 직업 전문가 비행 조련사"
L.serviceConflict = "%s에서도 대화를 선택합니다. 중복 선택을 막으려면 여기에서 %s 기능을 끄세요."

L.warnings = "경고"
L.breath = "숨 부족 경고"
L.breathHint = "물속에서 숨 막대가 25%까지 줄면 소리를 내고 막대 옆에 경고를 깜박입니다. 물 밖으로 나오면 멈춥니다."
L.breathAlert = "숨 부족"
L.breathKeywords = "물속 수중 익사 잠수 수영 호흡"
L.breathConflict = "%s에서도 숨 부족을 경고할 수 있습니다. 경고가 겹치지 않게 하려면 여기에서 %s 기능을 끄세요."
