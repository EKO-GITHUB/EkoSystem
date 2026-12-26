"""Compare selected Blizzard API definitions and UI behavior against reviewed snapshots.

The remote archives are read as data only. No UI source is executed or extracted.
"""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import sys
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BASELINE = ROOT / "tools" / "api-baseline.json"
SYSTEMS = {
    "Unit": "UnitName UnitGUID UnitClass UnitOnTaxi UnitPosition UnitFactionGroup "
            "UnitNameFromGUID UnitIsDeadOrGhost UnitLevel UnitIsFriend UnitIsVisible",
    "UnitAura": "GetAuraCasterGUID",
    "UnitConstants": "UnitAuraUpdateInfo",
    "PartyInfo": "IsGUIDInGroup",
    "PlayerLocation": "GUIDIsPlayer",
    "ClassColor": "GetClassColor",
    "ColorUtil": "WrapTextInColor",
    "Connection": "GetRealmName",
    "PlayerScript": "GetMoney IsInGuild IsPlayerMoving GetPlayerFacing "
                    "ResurrectGetOfferer ResurrectHasSickness AcceptResurrect DeclineResurrect CheckInteractDistance",
    "ChatInfo": "RegisterAddonMessagePrefix SendAddonMessage SendChatMessage PerformEmote InChatMessagingLockdown",
    "ChatConstants": "RegisterAddonMessagePrefixResult SendAddonMessageResult RestrictedForMacroChatMessages",
    "SocialRestrictions": "CanSendChat",
    "Expansion": "IsTrialAccount IsVeteranTrialAccount",
    "SystemTime": "GetServerTime GetTime",
    "Locale": "GetLocale",
    # Uncapped quick sales use After between individually checked UseContainerItem calls.
    "UITimer": "After NewTimer",
    # Breath value, maximum, drain rate and pause state for the low breath warning.
    "MirrorTimer": "GetMirrorTimerInfo GetMirrorTimerProgress",
    "Sound": "PlaySound",
    "FrameScript": "issecretvalue issecrettable",
    "GameCursor": "GetCursorInfo ClearCursor ResetCursor",
    "RestrictedActions": "InCombatLockdown IsAddOnRestrictionActive",
    "RestrictedActionsConstants": "AddOnRestrictionType",
    "Instance": "IsInInstance",
    "ActionBarFrame": "ShouldShowKeyring",
    "Container": "ContainerIDToInventoryID GetBagName GetContainerNumSlots GetContainerNumFreeSlots GetContainerItemInfo GetContainerItemID "
                 "GetContainerItemQuestInfo GetContainerItemPurchaseInfo ItemPurchaseInfo "
                 "GetBagSlotFlag SetBagSlotFlag GetBackpackSellJunkDisabled "
                 "SortBags PickupContainerItem UseContainerItem ContainerItemInfo ItemQuestInfo IsBattlePayItem",
    "Cursor": "GetCursorItem",
    "BagConstants": "BagSlotFlags",
    "BagIndexConstants": "BagIndex",
    # Junk marks and badges require ContainerItemInfo.hasNoValue and GetItemInfo sellPrice.
    # Full-bag deletion compares ContainerItemInfo.stackCount times GetItemInfo sellPrice
    # and submits the confirmed slot GUID via DeleteItem. Watch both systems together.
    # Restocking reads the stack size, quality and reagent flag from GetItemInfo and
    # matches GetItemFamily with the family of a special bag.
    "Item": "GetItemInfo GetItemFamily GetItemIconByID GetItemInfoInstant GetItemCount DoesItemExist GetItemGUID CanBeRefunded DeleteItem IsCosmeticItem",
    "ItemConstants": "ItemClass ItemContainerSubclass ItemQuiverSubclass BankType",
    "Bank": "CanViewBank CanUseBank FetchBankLockedReason FetchNumPurchasedBankTabs "
            "FetchPurchasedBankTabData ShouldUsePlayerBagsInBank BankTabData",
    "ItemConstants_Mainline": "InventoryConstants",
    "SimpleRegionAPI": "SetVertexColor GetScale SetScale GetAlpha SetAlpha",
    "SimpleTextureBaseAPI": "GetAtlas SetTexture SetDesaturated SetTexCoord SetColorTexture",
    "SimpleEditBoxAPI": "SetAutoFocus SetTextInsets SetMaxLetters SetFontObject ClearFocus GetFont SetFont SetShadowOffset GetTextColor SetTextColor GetShadowOffset "
                        "SetMultiLine SetFocus HighlightText SetCursorPosition SetText GetText SetJustifyV",
    "SimpleScrollFrameAPI": "SetScrollChild SetVerticalScroll",
    "SimpleFontStringAPI": "GetFont GetStringHeight GetLineHeight GetUnboundedStringWidth SetFont SetFontHeight SetShadowOffset GetTextColor SetTextColor GetShadowOffset SetWordWrap SetNonSpaceWrap GetText IsTruncated",
    "SimpleScriptRegionResizingAPI": "SetSize SetHeight SetPoint SetAllPoints ClearAllPoints GetNumPoints GetPoint",
    "Font": "GetFonts GetFontInfo",
    "SimpleFontAPI": "GetFont",
    "Input": "GetCursorPosition GetMouseFoci IsMouseButtonDown IsShiftKeyDown IsModifierKeyDown",
    "KeyBindings": "GetSearchTagsForAction",
    "UIMacros": "RunMacroText",
    "SimpleObjectAPI": "GetParent",
    "SimpleFrameAPI": "IsClampedToScreen SetClampedToScreen SetMovable StartMoving StopMovingOrSizing GetScale SetScale GetEffectiveScale RegisterForDrag SetFrameLevel GetFrameLevel GetChildren "
                      "IsToplevel SetToplevel CreateLine GetFrameStrata SetFrameStrata "
                      "CreateTexture CreateFontString SetAttribute GetRegions GetAlpha SetAlpha GetID SetID IsShown SetShown IsVisible",
    "SimpleLineAPI": "SetThickness SetStartPoint SetEndPoint",
    "SimpleFrameScriptObjectAPI": "IsForbidden",
    "SimpleSliderAPI": "SetOrientation SetMinMaxValues SetValueStep SetObeyStepOnDrag SetThumbTexture "
                       "GetValue SetValue SetEnabled IsEnabled",
    "SimpleButtonAPI": "Click RegisterForClicks IsEnabled SetEnabled SetMotionScriptsWhileDisabled GetNormalTexture GetPushedTexture GetHighlightTexture GetDisabledTexture",
    "SimpleScriptRegionAPI": "GetBottom GetRight GetLeft GetTop GetHeight GetWidth GetCenter IsRectValid IsMouseEnabled EnableMouseWheel "
                             "IsProtected IsAnchoringRestricted HookScript Show Hide IsShown IsVisible EnableMouse SetMouseClickEnabled IsMouseMotionFocus IsMouseOver SetScript",
    "PlayerInteractionManager": "IsInteractingWithNpcOfType",
    "GossipInfo": "GetOptions GetNumAvailableQuests GetNumActiveQuests ForceGossip SelectOption "
                  "SelectOptionByIndex GossipOptionUIInfo GossipOptionStatus",
    "GossipConstants": "GossipOptionRecFlags",
    # Counts, links, affordability, extended costs, GetMerchantItemMaxStack and
    # the purchase globals lack generated declarations. Watch their native callers below.
    "MerchantFrame": "GetBuybackItemID GetItemInfo MerchantItemInfo IsMerchantItemRefundable",
    "CurrencyInfo": "GetCurrencyContainerInfo CurrencyDisplayInfo GetBackpackCurrencyInfo BackpackCurrencyInfo",
    "TooltipInfo": "GetMerchantItem GetMerchantCostItem GetMinimapMouseover GetHyperlink GetItemByID",
    "InputInterfaceStyle": "GetCurrentStyle",
    "InputConstants": "InputDeviceInterfaceType",
    "PlayerInteractionManagerConstants": "PlayerInteractionType",
    "ClassTalents": "GetActiveConfigID GetLastSelectedSavedConfigID",
    "SpecializationInfo": "GetSpecialization GetSpecializationInfo GetActiveSpecGroup GetCombatConfigIDForSpecGroup",
    "SharedTraits": "GetConfigInfo GenerateImportString GetConfigIDByTreeID GetNodeInfo TraitNodeInfo",
    "LegacyConstants": "LegacyConsts",
    "TaxiMap": "GetAllTaxiNodes TaxiNodeInfo FlightPathState GetTaxiNodesForMap MapTaxiNodeInfo FlightPathFaction",
    "Map": "GetMapWorldSize GetWorldPosFromMapPos GetBestMapForUnit GetPlayerMapPosition GetMapInfo GetMapInfoAtPosition GetMapChildrenInfo GetFallbackWorldMapID "
           "GetAreaInfo UiMapDetails GetMapLinksForMap MapLinkInfo GetMapArtID GetMapArtLayers UiMapLayerInfo GetMapLevels",
    "MapConstants": "UIMapType",
    # Yards shown by the minimap and the hybrid minimap's fixed north.
    "Minimap": "GetViewRadius IsRotateMinimapIgnored",
    # Localized instance names for Forever entrance markers, by Map.db2 ID.
    "ZoneScript": "GetRealZoneText",
    # Localized profession names for Forever trainer markers, by skill line.
    "TradeSkillUI": "GetTradeSkillDisplayName",
    # Resolves an unexpected skill line to its profession for the trainer filter.
    "SkillInfo": "GetSkillLineInfoByID SkillLineAttributes",
    # Known marks at merchants. GetMerchantItem and IsCosmeticItem are under TooltipInfo
    # and Item. The toy, pet and heirloom lookups lack generated declarations.
    "MountJournal": "GetMountFromItem GetMountInfoByID",
    "SpellBook": "IsSpellKnown GetNumSpellBookSkillLines GetSpellBookSkillLineInfo GetSpellBookItemInfo "
                 "SpellBookItemInfo SpellBookSkillLineInfo",
    # Known ranks, their printed text and click bindings for spell rank upgrades.
    "SpellBookConstants": "SpellBookItemType SpellBookSpellBank",
    "Spell": "GetSpellName GetSpellSubtext GetSpellIDForSpellIdentifier PickupSpell RequestLoadSpellData IsSpellDataCached",
    "ClickBindings": "GetProfileInfo SetProfileByInfo",
    "ClickBindingsConstants": "ClickBindingInfo ClickBindingType",
    "GamepadUI": "GetFirstGamepadActionStorageSlotIndex IsValidGamepadActionStorageSlotIndex",
    "TransmogItems": "PlayerHasTransmogByItemInfo",
    "TooltipInfoShared": "TooltipDataLineType",
    "MapExploration": "GetExploredAreaIDsAtPosition GetExploredMapTextures UiMapExplorationInfo",
    "QuestLog": "IsQuestFlaggedCompleted",
    "AreaPoiInfo": "GetAreaPOIForMap GetAreaPOIInfo AreaPOIInfo",
    "EncounterJournal": "GetDungeonEntrancesForMap DungeonEntranceMapInfo",
    "CVar": "GetCVarBool GetCVarInfo SetTempCVar RemoveTempCVar "
            "RequiresValidAndPublicCVar RequiresNonReadOnlyCVar RequiresNonSecureCVar",
    "EventUtils": "IsEventValid",
    # EkoMinimaps swaps the mask, zooms out and reveals hidden controls.
    "MinimapFrameAPI": "GetZoom SetZoom SetMaskTexture",
    "Calendar": "GetNumPendingInvites",
    "SimpleAnimGroupAPI": "IsPlaying",
    "AddOns": "DoesAddOnExist IsAddOnLoaded GetAddOnMetadata",
    "Build": "GetBuildInfo",
}
FRAME_FILES = [
    # EkoSocial's multilingual preview inherits the SystemFont_Med1 family.
    "Blizzard_Fonts_Shared/Shared/Fonts.xml",
    # Trade slot and money getters are legacy globals. Watch their native callers
    # along with the aura, cast, roster and nameplate consumers for EkoSocial.
    "Blizzard_UIPanels_Game/Mainline/TradeFrame.lua",
    "Blizzard_AuraContainer/Blizzard_AuraContainerSources.lua",
    "Blizzard_AuraContainer/Blizzard_CustomAuraButton.lua",
    "Blizzard_AuraContainer/Blizzard_ManagedAuraContainer.lua",
    "Blizzard_ChatFrameBase/Shared/CastSequenceManager.lua",
    "Blizzard_NamePlates/Blizzard_NamePlates.lua",
    "Blizzard_UnitFrame/Mainline/TargetFrame.lua",
    "Blizzard_UnitFrame/Camelot/TargetFrame.lua",
    "Blizzard_UnitPopupShared/UnitPopupSharedUtils.lua",
    # Localized book names on GET_ITEM_INFO_RECEIVED. The tutorial logic
    # below already watches IsQuestFlaggedCompleted and QUEST_TURNED_IN.
    "Blizzard_EncounterJournal/Mainline/Blizzard_LootJournalItems.lua",
    # GetProfessions and GetProfessionInfo lack generated declarations. These
    # Forever callers show the slot order, the skill line and its parent.
    "Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua",
    "Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.lua",
    "Blizzard_UIPanels_Game/Camelot/SkillsFrame.lua",
    # Native map transitions, canvas transforms, movement fade and guide data.
    "Blizzard_WorldMap/Blizzard_WorldMap.lua",
    "Blizzard_WorldMap/Blizzard_WorldMap.xml",
    "Blizzard_WorldMap/Camelot/Blizzard_WorldMap.lua",
    "Blizzard_WorldMap/Blizzard_WorldMapTemplates.lua",
    # NAVBAR_X_OFFSET reserves space for the Forever filter. On Retail
    # ResetButton sits left of the filter and its optional active count.
    "Blizzard_WorldMap/Camelot/Blizzard_WorldMapConstants.lua",
    "Blizzard_WorldMap/Mainline/Blizzard_WorldMapConstants.lua",
    "Blizzard_WorldMap/Camelot/Blizzard_WorldMapTemplates.lua",
    "Blizzard_WorldMap/Mainline/Blizzard_WorldMapTemplates.lua",
    "Blizzard_WorldMap/Blizzard_WorldMapTemplates.xml",
    "Blizzard_WorldMap/Camelot/Blizzard_WorldMapTemplates.xml",
    "Blizzard_WorldMap/Mainline/Blizzard_WorldMapTemplates.xml",
    "Blizzard_WorldMap/QuestLogOwnerMixin.lua",
    "Blizzard_FrameXML/Mainline/NavigationBar.xml",
    "Blizzard_FrameXML/Mainline/NavigationBar.lua",
    "Blizzard_HelpPlate/Blizzard_HelpPlate.xml",
    "Blizzard_HelpPlate/Blizzard_HelpPlate.lua",
    "Blizzard_UIPanels_Game/Mainline/QuestMapFrame.xml",
    "Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua",
    # Quest counter, recycled zone header state and native scrollbar parts.
    "Blizzard_UIPanels_Game/Camelot/QuestMapFrameUtils.lua",
    "Blizzard_UIPanels_Game/Mainline/QuestMapFrameUtils.lua",
    "Blizzard_SharedXML/ListTemplates.lua",
    "Blizzard_SharedXML/ListTemplates.xml",
    "Blizzard_SharedXML/Mainline/ScrollDefine.lua",
    "Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.lua",
    "Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.xml",
    "Blizzard_Minimap/Mainline/Minimap.lua",
    # Native yards-to-pixels math, and the blip tooltip that Minimap_OnUpdate
    # reopens on every hovered frame.
    "Blizzard_HybridMinimap/Blizzard_HybridMinimap.lua",
    "Blizzard_SharedXMLGame/Tooltip/TooltipDataHandler.lua",
    # Saved bank tiles show native item and caged pet tooltips. The rules pick
    # the pet tooltip and read the compare key while filling an item tooltip.
    "Blizzard_FrameXML/BattlePetTooltip.lua",
    "Blizzard_GameTooltip/Mainline/GameTooltip.lua",
    "Blizzard_SharedXMLGame/Tooltip/TooltipDataRules.lua",
    "Blizzard_SharedXMLGame/Tooltip/TooltipUtil.lua",
    # World map and bank anchoring, drawer transitions and outer quest tabs.
    "Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua",
    "Blizzard_UIPanels_Game/Camelot/QuestMapFrameOverrides.lua",
    "Blizzard_UIPanels_Game/Mainline/QuestMapFrameOverrides.lua",
    "Blizzard_MapCanvas/Blizzard_MapCanvas.lua",
    "Blizzard_MapCanvas/Blizzard_MapCanvas.xml",
    "Blizzard_MapCanvasSecureUtil/Blizzard_MapCanvasSecureUtil.lua",
    "Blizzard_SharedMapDataProviders/GroupMembersDataProvider.lua",
    "Blizzard_MapCanvas/MapCanvas_DataProviderBase.lua",
    "Blizzard_SharedMapDataProviders/MapExplorationDataProvider.lua",
    "Blizzard_SharedMapDataProviders/MapExplorationDataProvider.xml",
    # Forever uses the full Legacy list for shading. Both clients use achievement globals without generated signatures.
    # The objective tracker also consumes the asset and criterion ID results.
    "Blizzard_LegacySystem/Blizzard_LegacyChallengeButton.lua",
    "Blizzard_LegacySystem/Blizzard_LegacyChallenges.lua",
    "Blizzard_ObjectiveTracker/Blizzard_AchievementObjectiveTracker.lua",
    "Blizzard_MapCanvas/MapCanvas_PinFrameLevelsManager.lua",
    "Blizzard_MapCanvas/MapCanvas_ScrollContainerMixin.lua",
    "Blizzard_SharedXML/Vector2D.lua",
    "Blizzard_FrameXMLBase/PlayerMovementFrameFader.lua",
    "Blizzard_FrameXMLUtil/Mainline/MapUtil.lua",
    "Blizzard_SharedMapDataProviders/WaypointLocationDataProvider.lua",
    "Blizzard_SharedMapDataProviders/ZoneLabelDataProvider.lua",
    # Native level range beside a zone name, and its difficulty colors. Both
    # callers read QuestDifficultyColors, which has no generated declaration.
    "Blizzard_SharedMapDataProviders/AreaLabelDataProvider.lua",
    "Blizzard_FrameXMLUtil/Mainline/DifficultyUtil.lua",
    "Blizzard_SharedMapDataProviders/MapLinkDataProvider.lua",
    "Blizzard_SharedMapDataProviders/SharedMapPoiTemplates.lua",
    "Blizzard_SharedMapDataProviders/FlightPointDataProvider.lua",
    "Blizzard_SharedMapDataProviders/DungeonEntranceDataProvider.lua",
    "Blizzard_SharedMapDataProviders/AreaPOIDataProvider.lua",
    # Native stack capture, error dispatch, dates and selectable reports.
    # debugstack, date and xpcall have no generated signatures. Neither has
    # issecurevariable, and no native Lua file calls it.
    "Blizzard_SharedXMLBase/FunctionUtil.lua",
    "Blizzard_ScriptErrors/Blizzard_ScriptErrors.lua",
    "Blizzard_ScriptErrorsFrame/Blizzard_ScriptErrorsFrame.lua",
    "Blizzard_ScriptErrorsFrame/Blizzard_ScriptErrorsFrame.xml",
    # GetCurrentKeyBoardFocus and GetBinding lack generated declarations.
    "Blizzard_Game/Mainline/EventImplementation.lua",
    "Blizzard_Game/Camelot/EventImplementation.lua",
    # The legacy taxi globals, GetTaxiMapID, TakeTaxiNode and
    # TaxiRequestEarlyLanding have native callers but no generated signatures.
    "Blizzard_UIPanels_Game/Shared/TaxiFrame.lua",
    "Blizzard_UIPanels_Game/Shared/TaxiFrame.xml",
    "Blizzard_FlightMap/Blizzard_FlightMap.lua",
    "Blizzard_FlightMap/FM_FlightPathDataProvider.lua",
    # Native UI reload flags and stopwatch state saved on PLAYER_LOGOUT.
    "Blizzard_Gamepad/Core.lua",
    "Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua",
    # The native breath bar, its Edit Mode container and the RAID_WARNING sound ID.
    "Blizzard_MirrorTimer/Mainline/MirrorTimer.lua",
    "Blizzard_MirrorTimer/Mainline/MirrorTimer.xml",
    "Blizzard_SharedXML/Mainline/SoundKitConstants.lua",
    # GetActionInfo and PlaceAction lack generated declarations. These callers show
    # the drop on a button, the assisted combat subtype, the gamepad storage slots,
    # the fourth GetCursorInfo result and the profile the open window saves.
    "Blizzard_ActionBar/Shared/ActionButton.lua",
    "Blizzard_ActionBar/Mainline/AssistedCombatManager.lua",
    "Blizzard_GamepadActionBars/ActionBindingUtil.lua",
    "Blizzard_ClickBindingUI/Blizzard_ClickBindingUI.lua",
    # ShowAllSpellRanks filters the spellbook window, not the entries it reads.
    "Blizzard_PlayerSpells/SpellBook/Blizzard_SpellBookFrame.lua",
    # UnitPosition movement sampling and its fourth result (world map ID).
    "Blizzard_BoostTutorial/Blizzard_TutorialLogic.lua",
    "Blizzard_PTRFeedback/Blizzard_PTRFeedback.lua",
    "Blizzard_ActionBar/Shared/VehicleLeaveButton.lua",
    "Blizzard_Game/Shared/EventImplementation.lua",
    "Blizzard_LegacySystem/Blizzard_LegacySystemConstants.lua",
    "Blizzard_LegacySystem/Blizzard_LegacySystemUtil.lua",
    # Native confirmation, GUID deletion, and StaticPopup_IsAnyDialogShown.
    "Blizzard_StaticPopup/StaticPopup.lua",
    "Blizzard_StaticPopup_Game/GameDialogDefs.lua",
    "Blizzard_StaticPopup_Game/Mainline/GameDialogDefs.lua",
    "Blizzard_SettingsDefinitions_Frame/Keybindings.lua",
    "Blizzard_Settings_Shared/Blizzard_Keybindings.lua",
    "Blizzard_SharedXML/BindingUtil.lua",
    # Directed built-in emote tokens and the native PerformEmote caller.
    "Blizzard_ChatFrameBase/Mainline/ChatEmoteConstants.lua",
    "Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua",
    "Blizzard_ChatFrameBase/Shared/ChatFrameSetup.lua",
    "Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua",
    "Blizzard_ChatFrameBase/Shared/SlashCommandsRegistry.lua",
    # Native bag bar identities and hover scripts for the two separate pools.
    "Blizzard_MainMenuBarBagButtons/Camelot/MainMenuBarBagButtons.xml",
    "Blizzard_MainMenuBarBagButtons/Mainline/MainMenuBarBagButtonTemplates.xml",
    "Blizzard_MainMenuBarBagButtons/Camelot/MainMenuBarBagButtons.lua",
    "Blizzard_MainMenuBarBagButtons/Shared/MainMenuBarBagButtons.lua",
    # The bag shortcut presses those buttons through a secure macro. Watch the
    # native bag commands, /click, the click timing and the override callers.
    # GetBindingKey, GetBindingAction and the overrides lack generated signatures.
    "Blizzard_FrameXML/Bindings_Camelot.xml",
    "Blizzard_FrameXML/Bindings_Standard.xml",
    "Blizzard_FrameXML/SecureTemplates.lua",
    "Blizzard_FrameXML/SecureTemplates.xml",
    "Blizzard_ChatFrameBase/Shared/SlashCommands.lua",
    "Blizzard_RestrictedAddOnEnvironment/RestrictedFrames.lua",
    "Blizzard_GamepadSharedUtility/InputBindingStack/InputBindingManager.lua",
    "Blizzard_FrameXMLUtil/ItemUtil.lua",
    "Blizzard_FrameXMLUtil/Camelot/NameUtil.lua",
    "Blizzard_FrameXMLUtil/NameUtil.lua",
    "Blizzard_GamepadSmartNavigation/SmartNavigation.lua",
    # GetCursorInfo has no generated return signature. This caller reads
    # all three item results (kind, ID and link) in both clients.
    "Blizzard_ArtifactUI/Blizzard_ArtifactPerks.lua",
    "Blizzard_SharedXML/Mainline/InputUtil.lua",
    # Its drop rules on Retail show which items the reagent and special bags accept.
    "Blizzard_ItemButton/Mainline/ItemButtonTemplate.lua",
    "Blizzard_ItemButton/Shared/ItemButtonTemplate.lua",
    "Blizzard_ItemButton/Shared/ItemButtonTemplate.xml",
    # Saved bank tiles use the static bag quality palette without an item lookup.
    "Blizzard_Colors/Mainline/ColorConstants.lua",
    "Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua",
    "Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.lua",
    "Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml",
    "Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates.xml",
    "Blizzard_UIPanelTemplates/Shared/UIPanelTemplatesShared.lua",
    # Travel menu dismissal uses GLOBAL_MOUSE_DOWN, GetMouseFoci and the
    # UISpecialFrames handling in UIParentPanelManager on both clients.
    "Blizzard_Menu/DropdownButton.lua",
    "Blizzard_Menu/Mainline/MenuTemplates.xml",
    "Blizzard_Menu/MenuTemplates.lua",
    "Blizzard_Menu/Menu.lua",
    "Blizzard_AddOnList/AddonList.lua",
    # PanelResizeButton mouse-down/up and IconSelectorPopup's GLOBAL_MOUSE_UP.
    "Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml",
    "Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua",
    # Forever overrides the close and maximize/restore button sizes and offsets.
    "Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua",
    "Blizzard_Minimap/Mainline/Minimap.xml",
    "Blizzard_Minimap/Camelot/Minimap.lua",
    # The hybrid minimap has its own mask. The addon menu has no call to
    # remove an entry, so watch registeredAddons and its click arguments.
    "Blizzard_HybridMinimap/Blizzard_HybridMinimap.xml",
    "Blizzard_Minimap/Mainline/AddonCompartment.lua",
    # Controls that hide until hover, their mouse targets and their alerts.
    "Blizzard_Minimap/Camelot/Diel.lua",
    "Blizzard_Minimap/Camelot/AddonCompartment.xml",
    "Blizzard_Minimap/Mainline/AddonCompartment.xml",
    "Blizzard_Minimap/Camelot/MinimapTrackingButton.xml",
    "Blizzard_Minimap/Mainline/MinimapTrackingButton.xml",
    "Blizzard_Minimap/Camelot/MinimapZoneTextButton.xml",
    "Blizzard_Minimap/Mainline/MinimapZoneTextButton.xml",
    "Blizzard_Minimap/Mainline/GameTime.lua",
    "Blizzard_TimeManager/Camelot/Blizzard_TimeManagerOverrides.lua",
    "Blizzard_TimeManager/Mainline/Blizzard_TimeManager.xml",
    "Blizzard_SharedXMLBase/ButtonStateBehavior.lua",
    "Blizzard_MoneyFrame/Mainline/MoneyFrame.lua",
    "Blizzard_MoneyFrame/Mainline/MoneyFrame.xml",
    "Blizzard_MoneyFrame/Shared/MoneyFrame.lua",
    "Blizzard_ObjectAPI/Mainline/ItemLocation.lua",
    "Blizzard_SharedXML/FormattingUtil.lua",
    # SpellIsTargeting has no generated signature. The item buttons call it and
    # define the GetBagID, bagID and OnClick fields that reports check for taint.
    "Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua",
    "Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml",
    # Watched backpack currencies, native pooled buttons and tooltip ownership.
    "Blizzard_TokenUI/Camelot/Blizzard_TokenUI.lua",
    "Blizzard_TokenUI/Camelot/Blizzard_TokenUI.xml",
    "Blizzard_TokenUI/Mainline/Blizzard_TokenUI.lua",
    "Blizzard_TokenUI/Mainline/Blizzard_TokenUI.xml",
    # Live bank pages, pool reset and the guild UI loaded on demand.
    # GetCurrentGuildBankTab and GetGuildBankTabInfo lack generated signatures.
    "Blizzard_SharedXML/PortraitFrame.lua",
    "Blizzard_SharedXML/SecureUIPanelTemplates.lua",
    "Blizzard_SharedXML/SecureUIPanelTemplates.xml",
    "Blizzard_SharedXMLBase/Pools.lua",
    "Blizzard_UIPanels_Game/Blizzard_UIPanels_Game.toc",
    "Blizzard_UIPanels_Game/Camelot/BankFrame.lua",
    "Blizzard_UIPanels_Game/Camelot/BankFrame.xml",
    "Blizzard_UIPanels_Game/Mainline/BankFrame.xml",
    "Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua",
    "Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.xml",
    # The bank anchor is assigned after OnShow and can change on other panel opens.
    "Blizzard_UIPanels_Game/BankFrameRegistration.lua",
    "Blizzard_GuildBankUI/Blizzard_GuildBankUI.toc",
    "Blizzard_GuildBankUI/Blizzard_GuildBankUI_Bootstrap.lua",
    "Blizzard_GuildBankUI/Mainline/Blizzard_GuildBankUI.lua",
    "Blizzard_GuildBankUI/Mainline/Blizzard_GuildBankUI.xml",
    # Watch the native personal and guild button handlers and the whole
    # declaration file until the three legacy repair globals are documented.
    "Blizzard_APIDocumentationGenerated/MerchantFrameDocumentation.lua",
    "Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua",
    "Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml",
    # Known marks: PlayerHasToy, the pet species in result 13 of GetPetInfoByItemID
    # and the count from GetNumCollectedInfo. MerchantFrame.lua covers heirlooms.
    "Blizzard_Collections/Mainline/Blizzard_ToyBox.lua",
    "Blizzard_UIPanels_Game/Mainline/DressUpFrames.lua",
    "Blizzard_PetBattleUI/Shared/Blizzard_PetBattleUI.lua",
    # Native split callback order, currency containers, gamepad transitions
    # and consumers of the merchant cursor and its original offer index. The split
    # amount shows that BuyMerchantItem counts items, in multiples of the bundle.
    "Blizzard_FrameXML/Mainline/StackSplitFrame.lua",
    "Blizzard_FrameXML/Mainline/StackSplitFrame.xml",
    "Blizzard_FrameXMLUtil/CurrencyContainer.lua",
    "Blizzard_SharedXML/InputUtil.lua",
    "Blizzard_ActionBar/WoWLabs/ActionButtonOverrides.lua",
    "Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua",
    "Blizzard_UIPanels_Game/Mainline/PaperDollFrame.lua",
    "Blizzard_UIPanels_Game/Shared/PlayerInteractionFrameManager.lua",
    # Native single-option handling, orderIndex selection and custom dialogue.
    "Blizzard_UIPanels_Game/Mainline/CustomGossipFrameBase.lua",
    "Blizzard_UIPanels_Game/Mainline/GossipFrame.lua",
    "Blizzard_UIPanels_Game/Shared/GossipFrameShared.lua",
    "Blizzard_ProjectConstants/Blizzard_ProjectConstants.toc",
    "Blizzard_ProjectConstants/Camelot/ProjectConstants.lua",
    "Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua",
    "Blizzard_PlayerSpells/ClassTalents/Blizzard_ClassTalentsFrame.lua",
]
# Diagnostics reports name these open windows. Watch each frame's opening tag
# instead of the whole file, and check that each label still has a native use.
WINDOWS = ("ContainerFrameCombinedBags ContainerFrameContainer MerchantFrame BankFrame GuildBankFrame MailFrame TradeFrame "
           "AuctionHouseFrame WorldMapFrame FlightMapFrame TaxiFrame CharacterFrame ProfessionsFrame ProfessionsBookFrame "
           "PlayerSpellsFrame QuestFrame").split()
# EkoMerchants looks for "Already known" and for a pending item in tooltips. No native
# file uses ERR_COSMETIC_KNOWN, so that one is optional and cannot be watched.
LABELS = ("HUD_EDIT_MODE_BAGS_LABEL MERCHANT BANK GUILD_BANK INBOX TRADE BUTTON_LAG_AUCTIONHOUSE WORLD_MAP FLIGHT_MAP "
          "CHARACTER_BUTTON TRADE_SKILLS PLAYERSPELLS_BUTTON QUESTS_LABEL BACKPACK_TOOLTIP KEYRING "
          "ITEM_SPELL_KNOWN RETRIEVING_ITEM_INFO").split()


def fingerprint(text):
    return hashlib.sha256(text.replace("\r\n", "\n").encode()).hexdigest()[:20]


def inspect(archive):
    paths = {p.split("/Interface/AddOns/", 1)[1]: p for p in archive.namelist()
             if "/Interface/AddOns/" in p}
    facts = {}
    events = {}
    tags = {}
    for path, full_name in paths.items():
        if path.endswith((".lua", ".xml")) and not path.startswith("Blizzard_APIDocumentation"):
            source = archive.read(full_name).decode("utf-8-sig", "replace")
            if path.endswith(".xml"):
                for tag, name in re.findall(r'(<\w+ name="(\w+)"[^>]*>)', source):
                    if name in WINDOWS:
                        tags.setdefault(name, []).append(path + tag)
                used = re.findall(r'(?:text|value)="([A-Z_]+)"', source)
            else:
                used = re.findall(r'(?<![\w."])([A-Z_]+)(?=[,;)\s])', source)
            for name in set(used).intersection(LABELS):
                facts["label." + name] = fingerprint(name)
        if path in FRAME_FILES:
            facts[path] = fingerprint(archive.read(full_name).decode("utf-8-sig"))
        if not path.startswith("Blizzard_APIDocumentationGenerated/") or not path.endswith("Documentation.lua"):
            continue
        system = Path(path).name.removesuffix("Documentation.lua")
        text = archive.read(full_name).decode("utf-8-sig").replace("\r\n", "\n")
        namespace = re.search(r'Namespace = "([^"]+)"', text)
        for block in re.findall(r"^\t\t\{\n(.*?)^\t\t\},", text, re.M | re.S):
            event = re.search(r'LiteralName = "([^"]+)"', block)
            if event:
                events[event[1]] = fingerprint(block)
            # UnitLevel names both a function and an event. Keep the two watches independent.
            if not event and system in SYSTEMS:
                name = re.search(r'Name = "([^"]+)"', block)
                if name and name[1] in SYSTEMS[system].split():
                    facts[system + "." + name[1]] = fingerprint((namespace[1] if namespace else "") + block)
    for name, found in tags.items():
        facts["window." + name] = fingerprint("\n".join(sorted(found)))
    required = {family + "." + name for family, members in SYSTEMS.items() for name in members.split()}
    required.update(FRAME_FILES)
    required.update("window." + name for name in WINDOWS)
    required.update("label." + name for name in LABELS)
    for path in ROOT.glob("Eko*/*.lua"):
        for event in re.findall(r'"([A-Z]+_[A-Z_]+)"', path.read_text(encoding="utf-8")):
            # Tooltip anchors, map pin levels and purchase dialogs are FrameXML constants.
            if event in ("PIN_FRAME_LEVEL_FLIGHT_POINT", "PIN_FRAME_LEVEL_WAYPOINT_LOCATION"):
                continue
            if event in LABELS:
                continue
            if event.startswith(("ANCHOR_", "CONFIRM_PURCHASE_")) or event == "CONFIRM_HIGH_COST_ITEM":
                continue
            key = "event." + event
            required.add(key)
            if event in events:
                facts[key] = events[event]
    missing = required.difference(facts)
    if missing:
        raise ValueError("Missing or unreadable definitions: " + ", ".join(sorted(missing)))
    return facts


def snapshot(branch, directory=None):
    if directory:
        source = directory / (branch + ".zip")
    else:
        url = "https://codeload.github.com/Gethe/wow-ui-source/zip/refs/heads/" + branch
        with urllib.request.urlopen(url, timeout=60) as response:
            source = io.BytesIO(response.read())
    with zipfile.ZipFile(source) as archive:
        return inspect(archive)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshots", type=Path, help="Local directory with live.zip and forever.zip")
    parser.add_argument("--write-baseline", action="store_true", help="Explicitly accept reviewed definitions")
    args = parser.parse_args()
    observed = {}
    for branch in ("live", "forever"):
        try:
            observed[branch] = snapshot(branch, args.snapshots)
        except (ValueError, OSError, zipfile.BadZipFile) as exc:
            print(f"{branch}: verification incomplete: {exc}", file=sys.stderr)
    if len(observed) != 2:
        return 2
    if args.write_baseline:
        BASELINE.write_text(json.dumps(observed, indent=2, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
        return 0
    expected = json.loads(BASELINE.read_text(encoding="utf-8"))
    changed = False
    for branch, current in observed.items():
        previous = expected[branch]
        differences = sorted(k for k in set(previous) | set(current) if previous.get(k) != current.get(k))
        print(f"{branch}: checked {len(current)} entries, {len(differences)} require review")
        for key in differences:
            changed = True
            print("  " + key)
    return int(changed)


if __name__ == "__main__":
    sys.exit(main())
