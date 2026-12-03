local localization = {
  mod_name = {
    en = "Realms Loadout",
    ["zh-cn"] = "领域服务器配装",
    ["zh-tw"] = "領域伺服器配裝",
    ru = "Снаряжение Realms"
  },
  realms_tab_prefix = {
    en = "Realms ",
    ["zh-cn"] = "领域",
    ["zh-tw"] = "領域",
    ru = "Realms "
  },
  command_open_view = {
    en = "Open Realms Loadout",
    ["zh-cn"] = "打开领域服务器配装",
    ["zh-tw"] = "開啟領域伺服器配裝",
    ru = "Открыть снаряжение Realms"
  },
  open_view_bind = {
    en = "Open Realms Loadout",
    ["zh-cn"] = "打开领域服务器配装",
    ["zh-tw"] = "開啟領域伺服器配裝",
    ru = "Открыть снаряжение Realms"
  },
  open_view_bind_description = {
    en = "Opens the local Realms Loadout view with this keybind. The chat commands realms_loadout / rl also work, and no other keys are modified.",
    ["zh-cn"] = "使用该按键打开本地领域服务器配装界面；聊天命令 realms_loadout / rl 仍可打开。不会修改其他按键。",
    ["zh-tw"] = "使用此按鍵開啟本地領域伺服器配裝介面；聊天指令 realms_loadout / rl 仍可使用。不會修改其他按鍵。",
    ru = "Открывает локальный интерфейс снаряжения Realms этой клавишей. Также работают чат-команды realms_loadout и rl. Другие клавиши не изменяются."
  },
  loadout_default_name = {
    en = "Realms Loadout",
    ["zh-cn"] = "领域配装",
    ["zh-tw"] = "領域配裝",
    ru = "Снаряжение Realms"
  },
  inventory_local_initialization_failed = {
    en = "RL local inventory initialization failed. Check the console log for the file or initialization error. Your saved loadouts have not been reset.",
    ["zh-cn"] = "RL 本地库存初始化失败，请查看日志中的文件或初始化错误。未重置已保存的配装。",
    ["zh-tw"] = "RL 本機庫存初始化失敗，請查看記錄中的檔案或初始化錯誤。未重設已儲存的配裝。",
    ru = "Ошибка инициализации локального инвентаря RL. Подробности в журнале. Сохранённые комплекты не сброшены."
  },
  loadout_preset_name = {
    en = "Official Loadout",
    ["zh-cn"] = "官方配装",
    ["zh-tw"] = "官方配裝",
    ru = "Официальный комплект"
  },
  use_local_cosmetic_catalog = {
    en = "Unlock All Local Cosmetics",
    ["zh-cn"] = "解锁全部本地装饰品",
    ["zh-tw"] = "解鎖全部本機裝飾品",
    ru = "Открыть всю косметику для локальных комплектов"
  },
  use_local_cosmetic_catalog_description = {
    en = "Choose character cosmetics, weapon skins and trinkets from the full local catalog in RL. Turn off to show cosmetics owned when this character first imported its RL loadout.",
    ["zh-cn"] = "在领域配装中从本地全量目录选择角色外观、武器皮肤和挂件。关闭后仅显示该角色首次导入时已拥有的外观。",
    ["zh-tw"] = "在領域配裝中從完整的本機目錄選擇角色外觀、武器造型與吊飾。關閉後僅顯示該角色首次匯入時已擁有的外觀。",
    ru = "Выбирать облики персонажа, раскраски и брелоки оружия из полного локального каталога RL. Отключите, чтобы показывать только косметику, доступную персонажу при первом импорте."
  },
  allow_all_archetype_cosmetics = {
    en = "Allow All Career Cosmetics",
    ["zh-cn"] = "允许全部职业装饰品",
    ["zh-tw"] = "允許全部職業裝飾品",
    ru = "Разрешить косметику всех классов"
  },
  allow_all_archetype_cosmetics_description = {
    en = "Include cosmetics from other careers of the same breed in the local catalog.",
    ["zh-cn"] = "允许装备同体型的全部职业装饰品。人类与欧格林装饰品仍不互通。",
    ["zh-tw"] = "允許裝備同體型的全部職業裝飾品。人類與歐格林裝飾品仍不互通。",
    ru = "Показывать в локальном каталоге косметику других классов того же телосложения."
  },
  allow_all_archetype_weapons = {
    en = "Remove Weapon Career Restrictions",
    ["zh-cn"] = "解除武器职业限制",
    ["zh-tw"] = "解除武器職業限制",
    ru = "Убрать классовые ограничения оружия"
  },
  allow_all_archetype_weapons_description = {
    en = "Show weapons from all human careers in the Realm Forge list and in the local weapon selector. Human and Ogryn weapons remain separated.",
    ["zh-cn"] = "在领域锻造列表和本地武器选择列表中显示全部人类职业武器。人类与欧格林武器仍不互通。",
    ["zh-tw"] = "在領域鍛造清單與本地武器選擇清單中顯示所有人類職業武器。人類與歐格林武器仍不互通。",
    ru = "Показывать оружие всех человеческих классов в кузнице Realms и в локальном выборе оружия. Оружие людей и огринов остаётся раздельным."
  },
  allow_same_type_weapons = {
    en = "Allow Two Melee or Two Ranged Weapons",
    ["zh-cn"] = "允许装备双近战／双远程",
    ["zh-tw"] = "允許裝備雙近戰／雙遠程",
    ru = "Разрешить два оружия одного типа"
  },
  allow_same_type_weapons_description = {
    en = "Select melee or ranged weapons for either weapon slot in the RL equipment page. Only affects RL local loadouts.",
    ["zh-cn"] = "在 RL 装备页面中，两个武器槽都可以选择近战或远程武器。仅影响 RL 本地配装。",
    ["zh-tw"] = "在 RL 裝備頁面中，兩個武器欄位都可以選擇近戰或遠程武器。僅影響 RL 本地配裝。",
    ru = "Выбирать оружие ближнего или дальнего боя для любого из двух слотов на странице RL. Только для локальных комплектов RL."
  },
  allow_uncapped_weapon_stats = {
    en = "Remove Weapon/Attachment Stat Restrictions",
    ["zh-cn"] = "解除武器/附件属性限制",
    ["zh-tw"] = "解除武器/附件屬性限制",
    ru = "Убрать ограничения характеристик оружия/устройств"
  },
  allow_uncapped_weapon_stats_description = {
    en = "When enabled, Realm Forge weapon stats cap at 100%, and weapon perk and blessing slots cap at 99. Realm Forge attachment perk slots also cap at 99, and max-value health and toughness attachment templates are added.",
    ["zh-cn"] = "开启时，领域锻造武器属性上限为100%，武器专长与祝福槽位上限为99；领域锻造附件专长槽位上限也为99，并新增满值生命值与韧性附件模板。",
    ["zh-tw"] = "開啟時，領域鍛造武器屬性上限為 100%，武器專長與祝福欄位上限為 99；領域鍛造附件專長欄位上限亦為 99，並新增滿值生命值與韌性附件範本。",
    ru = "В кузнице Realms характеристики оружия ограничены 100%, а слоты перков и благословений — 99. Слоты перков устройств также ограничены 99, и добавляются максимальные шаблоны здоровья и стойкости."
  },
  sync_official_talents = {
    en = "Sync Official Talents",
    ["zh-cn"] = "同步官方天赋",
    ["zh-tw"] = "同步官方天賦",
    ru = "Синхр. офиц. талантов"
  },
  weapon_forge_view_display_name = {
    en = "Realm Forge",
    ["zh-cn"] = "领域锻造",
    ["zh-tw"] = "領域鍛造",
    ru = "Кузница Realms"
  },
  forge_not_implemented = {
    en = "Forge is not implemented yet.",
    ["zh-cn"] = "领域锻造暂未开放",
    ["zh-tw"] = "領域鍛造暫未開放",
    ru = "Кузница пока недоступна."
  },
  forge_obtain_button = {
    en = "Acquire",
    ["zh-cn"] = "获取",
    ["zh-tw"] = "獲取",
    ru = "Получить"
  },
  forge_obtain_not_implemented = {
    en = "Acquiring forge weapons is not implemented yet.",
    ["zh-cn"] = "领域锻造武器获取功能暂未开放",
    ["zh-tw"] = "領域鍛造武器獲取功能暫未開放",
    ru = "Получение оружия в кузнице пока недоступно."
  },
  forge_obtain_success = {
    en = "Weapon acquired.",
    ["zh-cn"] = "已获取武器",
    ["zh-tw"] = "已取得武器",
    ru = "Оружие получено."
  },
  forge_obtain_error = {
    en = "Failed to acquire weapon.",
    ["zh-cn"] = "获取武器失败",
    ["zh-tw"] = "取得武器失敗",
    ru = "Не удалось получить оружие."
  },
  forge_attachment_tab = {
    en = "Attachments",
    ["zh-cn"] = "附件",
    ["zh-tw"] = "附件",
    ru = "Устройства"
  },
  forge_attachment_wound = {
    en = "Wounds",
    ["zh-cn"] = "伤口",
    ["zh-tw"] = "傷口",
    ru = "Раны"
  },
  forge_attachment_stamina = {
    en = "Stamina",
    ["zh-cn"] = "体力",
    ["zh-tw"] = "體力",
    ru = "Выносливость"
  },
  forge_attachment_health = {
    en = "Health",
    ["zh-cn"] = "生命值",
    ["zh-tw"] = "生命值",
    ru = "Здоровье"
  },
  forge_attachment_toughness = {
    en = "Toughness",
    ["zh-cn"] = "韧性",
    ["zh-tw"] = "韌性",
    ru = "Стойкость"
  },
  forge_attachment_wound_effect = {
    en = "Fixed +1",
    ["zh-cn"] = "固定 +1",
    ["zh-tw"] = "固定 +1",
    ru = "Фикс. +1"
  },
  forge_attachment_stamina_effect = {
    en = "Default +3",
    ["zh-cn"] = "默认 +3",
    ["zh-tw"] = "預設 +3",
    ru = "По умолчанию +3"
  },
  forge_attachment_health_effect = {
    en = "Default +21%%",
    ["zh-cn"] = "默认 +21%%",
    ["zh-tw"] = "預設 +21%%",
    ru = "По умолчанию +21%%"
  },
  forge_attachment_toughness_effect = {
    en = "Default +17%%",
    ["zh-cn"] = "默认 +17%%",
    ["zh-tw"] = "預設 +17%%",
    ru = "По умолчанию +17%%"
  },
  forge_attachment_health_uncapped_effect = {
    en = "Default +25%%",
    ["zh-cn"] = "默认 +25%%",
    ["zh-tw"] = "預設 +25%%",
    ru = "По умолчанию +25%%"
  },
  forge_attachment_toughness_uncapped_effect = {
    en = "Default +20%%",
    ["zh-cn"] = "默认 +20%%",
    ["zh-tw"] = "預設 +20%%",
    ru = "По умолчанию +20%%"
  },
  forge_attachment_obtain_success = {
    en = "Attachment acquired.",
    ["zh-cn"] = "已获取附件",
    ["zh-tw"] = "已取得附件",
    ru = "Устройство получено."
  },
  forge_attachment_obtain_error = {
    en = "Failed to acquire attachment.",
    ["zh-cn"] = "获取附件失败",
    ["zh-tw"] = "取得附件失敗",
    ru = "Не удалось получить устройство."
  },
  forge_perk_grid_title = {
    en = "Perks",
    ["zh-cn"] = "武器专长",
    ["zh-tw"] = "武器專長",
    ru = "Перки"
  },
  forge_perk_slot_empty = {
    en = "Empty slot",
    ["zh-cn"] = "空槽位",
    ["zh-tw"] = "空欄位",
    ru = "Пустой слот"
  },
  forge_perk_rarity_label = {
    en = "Rarity: ",
    ["zh-cn"] = "稀有度: ",
    ["zh-tw"] = "稀有度: ",
    ru = "Редкость: "
  },
  forge_perk_slots_full = {
    en = "Perk slots are full.",
    ["zh-cn"] = "专长槽位已满",
    ["zh-tw"] = "專長欄位已滿",
    ru = "Слоты перков заполнены."
  },
  forge_trait_slots_full = {
    en = "Blessing slots are full.",
    ["zh-cn"] = "祝福槽位已满",
    ["zh-tw"] = "祝福欄位已滿",
    ru = "Слоты благословений заполнены."
  },
  no_matching_talents = {
    en = "No matching talents",
    ["zh-cn"] = "没有对应天赋",
    ["zh-tw"] = "沒有對應天賦",
    ru = "Нет подходящих талантов"
  },
  error_no_player = {
    en = "No local player is available.",
    ["zh-cn"] = "本地玩家不可用。",
    ["zh-tw"] = "本地玩家不可用。",
    ru = "Локальный игрок недоступен."
  }
}


localization.workspace_equipment = { ["en"] = "Equipment", ["zh-cn"] = "装备", ["zh-tw"] = "裝備" }
localization.workspace_cosmetics = { ["en"] = "Cosmetics", ["zh-cn"] = "外观", ["zh-tw"] = "外觀" }
localization.workspace_forge = { ["en"] = "Forge", ["zh-cn"] = "锻造", ["zh-tw"] = "鍛造" }
localization.workspace_shrine = { ["en"] = "Shrine", ["zh-cn"] = "神龛", ["zh-tw"] = "神龕" }
localization.shrine_title = { ["en"] = "Pray to Hadron", ["zh-cn"] = "祈求海德昂", ["zh-tw"] = "祈求海德昂" }
localization.shrine_description = { ["en"] = "Edit Realms-local weapons or curios. Back or selecting another item discards unsaved changes.", ["zh-cn"] = "修改 RL 本地武器或附件。返回或选择其他物品将放弃未保存的修改。", ["zh-tw"] = "修改 RL 本地武器或附件。返回或選擇其他物品將放棄未儲存的修改。" }
localization.shrine_save_button = { ["en"] = "Save weapon", ["zh-cn"] = "保存武器", ["zh-tw"] = "儲存武器" }
localization.shrine_save_attachment_button = { ["en"] = "Save curio", ["zh-cn"] = "保存附件", ["zh-tw"] = "儲存附件" }
localization.shrine_save_success = { ["en"] = "Local weapon saved.", ["zh-cn"] = "本地武器已保存。", ["zh-tw"] = "本地武器已儲存。" }
localization.shrine_save_submitted = { ["en"] = "Local weapon saved; equipped loadout submitted to Realms.", ["zh-cn"] = "本地武器已保存；已向 Realms 提交当前配装。", ["zh-tw"] = "本地武器已儲存；已向 Realms 提交目前配裝。" }
localization.shrine_save_local_only = { ["en"] = "Local weapon saved. Current Realms rules do not allow applying loadout changes now.", ["zh-cn"] = "本地武器已保存；当前 Realms 规则不允许立即应用配装变更。", ["zh-tw"] = "本地武器已儲存；目前 Realms 規則不允許立即套用配裝變更。" }
localization.shrine_save_error = { ["en"] = "Failed to save the local weapon.", ["zh-cn"] = "保存本地武器失败。", ["zh-tw"] = "儲存本地武器失敗。" }
localization.shrine_attachment_save_success = { ["en"] = "Local curio saved.", ["zh-cn"] = "本地附件已保存。", ["zh-tw"] = "本地附件已儲存。" }
localization.shrine_attachment_save_submitted = { ["en"] = "Local curio saved; equipped loadout submitted to Realms.", ["zh-cn"] = "本地附件已保存；已向 Realms 提交当前配装。", ["zh-tw"] = "本地附件已儲存；已向 Realms 提交目前配裝。" }
localization.shrine_attachment_save_local_only = { ["en"] = "Local curio saved. Current Realms rules do not allow applying loadout changes now.", ["zh-cn"] = "本地附件已保存；当前 Realms 规则不允许立即应用配装变更。", ["zh-tw"] = "本地附件已儲存；目前 Realms 規則不允許立即套用配裝變更。" }
localization.shrine_attachment_save_error = { ["en"] = "Failed to save the local curio.", ["zh-cn"] = "保存本地附件失败。", ["zh-tw"] = "儲存本地附件失敗。" }
localization.workspace_close_native = { ["en"] = "Close the original inventory before opening the custom workspace.", ["zh-cn"] = "请先关闭原版装备界面，再打开自定义配装窗口。", ["zh-tw"] = "請先關閉原版裝備介面，再開啟自訂配裝視窗。" }
localization.workspace_close = { ["en"] = "Close", ["zh-cn"] = "关闭", ["zh-tw"] = "關閉" }
localization.workspace_command = { ["en"] = "Open the shared workspace: Equipment.", ["zh-cn"] = "打开统一配装窗口：配装。", ["zh-tw"] = "開啟統一配裝視窗：配裝。" }
localization.open_workspace_bind = { ["en"] = "Open Equipment (optional shortcut)", ["zh-cn"] = "打开配装（可选按键）", ["zh-tw"] = "開啟配裝（選用快捷鍵）" }
localization.open_workspace_bind_desc = { ["en"] = "Type /rl in chat to open this mod’s equipment window; no key binding is required. You can also assign an optional shortcut in this mod’s DMF settings.", ["zh-cn"] = "聊天输入 /rl 打开本 mod 的配装窗口，无需绑定按键；也可在本 mod 的 DMF 设置中绑定快捷键。", ["zh-tw"] = "聊天輸入 /rl 開啟本 mod 的配裝視窗，無需綁定按鍵；也可在本 mod 的 DMF 設定中綁定快捷鍵。" }
localization.open_view_bind = { ["en"] = "Open Equipment (optional shortcut)", ["zh-cn"] = "打开配装（可选按键）", ["zh-tw"] = "開啟配裝（選用快捷鍵）" }
localization.open_view_bind_description = { ["en"] = "Type /rl in chat to open this mod’s equipment window; no key binding is required. You can also assign an optional shortcut in this mod’s DMF settings.", ["zh-cn"] = "聊天输入 /rl 打开本 mod 的配装窗口，无需绑定按键；也可在本 mod 的 DMF 设置中绑定快捷键。", ["zh-tw"] = "聊天輸入 /rl 開啟本 mod 的配裝視窗，無需綁定按鍵；也可在本 mod 的 DMF 設定中綁定快捷鍵。" }
localization.mod_description = { en = "Equipment, cosmetics and weapon customization for Realms. Open with /rl or an optional DMF shortcut.", ["zh-cn"] = "Realms 装备、外观及武器自定义。聊天输入 /rl 打开，也可在 DMF 绑定快捷键。", ["zh-tw"] = "Realms 裝備、外觀及武器自訂。聊天輸入 /rl 開啟，也可在 DMF 綁定快捷鍵。" }

localization.workspace_unavailable = { en = "The requested page is unavailable. Finish the current operation or check this mod’s settings.", ["zh-cn"] = "当前页面不可用，请完成正在进行的操作或检查本 mod 的设置。", ["zh-tw"] = "目前頁面無法使用，請完成正在進行的操作或檢查本 mod 的設定。" }

local talents = get_mod("realms_loadout"):io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/localization")
for key, value in pairs(talents) do if localization[key] == nil then localization[key] = value end end
localization.mod_name = { en = "Realms Loadout", ["zh-cn"] = "Realms 配装与天赋", ["zh-tw"] = "Realms 配裝與天賦" }
localization.mod_description = { en = "Local loadouts, forge, talent points and Scum stimms. Open /rl and select Talents. Optional DMF shortcuts; the original I-key inventory stays separate.", ["zh-cn"] = "统一管理本地配装、锻造、天赋点和渣滓兴奋剂。输入 /rl 打开后选择天赋标签；也可绑定快捷键。与原版 I 键配装独立保存。", ["zh-tw"] = "統一管理本地配裝、鍛造、天賦點和渣滓興奮劑。輸入 /rl 開啟後選擇天賦標籤；也可綁定快捷鍵。與原版 I 鍵配裝獨立儲存。" }
localization.stimm_points = { en = "Scum stimm points", ["zh-cn"] = "渣滓兴奋剂点数", ["zh-tw"] = "渣滓興奮劑點數" }
localization.stimm_points_desc = { en = "Set 0-103 points directly; default 30. All Stimm Lab nodes together cost 103 points. Sets the budget for your RL presets. When hosting, it also sets the initial room budget for Scum players, which you can adjust per player. Stimm branches can be combined, with native costs and prerequisites.", ["zh-cn"] = "直接设置 0–103 点，默认 30。点满兴奋剂树全部节点共需 103 点。编辑自己 RL 预设时使用此额度。作为房主时，这也是渣滓的初始额度，可逐人调整本局生效点数。允许兴奋剂分支多选，仍消耗原版点数并遵循前置。", ["zh-tw"] = "直接設定 0–103 點，預設 30。點滿興奮劑樹全部節點共需 103 點。編輯自己 RL 預設時使用此額度。作為房主時，這也是渣滓的初始額度，可逐人調整本局生效點數。允許興奮劑分支多選，仍消耗原版點數並遵循前置。" }
localization.rl_stimm_controls = { en = "Stimms", ["zh-cn"] = "兴奋剂点数", ["zh-tw"] = "興奮劑點數" }
return localization
