return {
	mod_name = { en = "Loadout Vault" },
	mod_description = {
		en = "Saves a copy of an operative's whole loadout - weapons, curios, cosmetics and talent points - so "
			.. "you can put any of it back later. Backups live in the game's own save data, so they survive "
			.. "restarts, and you can restore one from the vault window or straight from the mod options.",
	},

	-- Window
	vault_title = { en = "Loadout Vault" },
	vault_subtitle = {
		en = "This screen contains your backups for the currently selected operative. Reapplying will update "
			.. "the currently selected loadout to match the backup.",
	},
	vault_empty = {
		en = "No backups yet. Press Back Up to save this operative's current loadout.",
	},
	vault_page = { en = "Page %d of %d" },
	vault_prev = { en = "Previous" },
	vault_next = { en = "Next" },
	vault_new = { en = "Back Up" },
	vault_apply = { en = "Reapply" },
	vault_delete = { en = "Delete" },
	vault_rename = { en = "Rename" },
	vault_export = { en = "Export Code" },
	vault_import = { en = "Import Code" },
	vault_close = { en = "Close" },
	-- What each button under the list does, shown in a box over the button row while the mouse is on it.
	vault_new_tip = { en = "Stores an operative's current loadout (gear and talents) as a new backup." },
	vault_apply_tip = {
		en = "Applies the selected backup to the operative's currently selected loadout.",
	},
	vault_delete_tip = { en = "Removes the selected backup." },
	vault_rename_tip = { en = "Renames the selected backup." },
	vault_export_tip = {
		en = "Generates the selected backup as a code that can then be shared and imported.",
	},
	vault_import_tip = { en = "Import a generated backup code that will be added to your backup list." },
	vault_close_tip = { en = "Closes the window." },
	vault_nothing_selected = { en = "Nothing selected." },
	vault_stored_at = { en = "Stored %s" },
	vault_stored_unknown = { en = "Stored earlier" },
	vault_class = { en = "Operative class: %s" },
	vault_counts = { en = "Items: %d - Talent points: %d" },
	vault_unknown_item = { en = "Unknown Item" },
	-- The classes with two trees (the broker's talents and its Stimm Lab) get a button over the tree that
	-- names the one a press would show instead.
	tree_talents = { en = "Talents" },
	tree_stimm_lab = { en = "Stimm Lab" },
	tree_switch_to = { en = "Switch to %s" },

	-- The role each gear row on the right stands for.
	slot_role_melee = { en = "Melee" },
	slot_role_ranged = { en = "Ranged" },
	slot_role_curio_1 = { en = "Curio 1" },
	slot_role_curio_2 = { en = "Curio 2" },
	slot_role_curio_3 = { en = "Curio 3" },

	group_weapons = { en = "Weapons" },
	group_curios = { en = "Curios" },

	-- Options. A label that names an option, a button or a section is written in title case, the way the
	-- game writes its own ("Open the Vault"); a sentence - a tooltip, a message, a popup body - is not.
	open_vault = { en = "Open the Vault" },
	open_vault_description = {
		en = "The key that opens and closes the Loadout Vault window. You can change it here whenever you like.",
	},

	-- A group's own title is localized from its setting_id, so this has to match the id in the option file.
	backups = { en = "Backups" },
	hotkey_backup = { en = "Backup Loadout" },
	hotkey_backup_description = {
		en = "Saves a copy of everything this operative is wearing and every talent point spent, and adds it "
			.. "to the top of the vault list, without opening the vault window.",
	},
	hotkey_restore = { en = "Reapply Loadout" },
	hotkey_restore_description = {
		en = "Puts the newest backup back on this operative without opening the vault window.",
	},
	hotkey_delete_all = { en = "Delete All Key" },
	hotkey_delete_all_description = {
		en = "The key that deletes every backup this operative has, after a confirmation.",
	},
	max_backups = { en = "Backups Kept per Operative" },
	max_backups_description = {
		en = "How many backups to keep. Once the list is full, saving a new one drops the oldest.",
	},

	behaviour = { en = "What a Backup Covers" },
	include_talents = { en = "Store Talent Points" },
	include_talents_description = {
		en = "Saves the operative's spent talent points along with their gear. A backup with no talent points "
			.. "never touches your tree when you reapply it.",
	},
	include_cosmetics = { en = "Store Cosmetics" },
	include_cosmetics_description = {
		en = "Saves your head, body, accessory, portrait, insignia, title and emote choices, along with your "
			.. "weapons and curios.",
	},
	restore_talents = { en = "Put Talent Points Back" },
	restore_talents_description = {
		en = "Puts the saved talent points back. If the talent tree has changed since the backup was made, "
			.. "your points are left alone and a message will tell you.",
	},
	confirm_apply = { en = "Ask Before Reapplying" },
	confirm_apply_description = {
		en = "Asks for confirmation before a backup replaces the operative's current loadout.",
	},
	show_notifications = { en = "Show Messages" },
	show_notifications_description = {
		en = "Sends a message for each save, each reapply and anything that could not be put back.",
	},
	debug_logging = { en = "Write a Debug Log" },
	debug_logging_description = {
		en = "Writes what the mod does to the game log. Handy when reporting a problem.",
	},

	-- Confirmation
	popup_apply_title = { en = "Reapply this backup?" },
	popup_apply_text = {
		en = "This operative's current gear and talent points will be replaced with the ones saved in \"%s\".",
	},
	popup_delete_title = { en = "Delete this backup?" },
	popup_delete_text = { en = "\"%s\" will be removed from the vault. This can't be undone." },
	popup_delete_all_title = { en = "Delete every backup?" },
	popup_delete_all_text = {
		en = "All %d backups for this operative will be removed. This can't be undone.",
	},
	popup_rename_title = { en = "Rename this backup" },
	popup_rename_text = {
		en = "This backup is called \"%s\". Type a new name for it below.",
	},
	popup_rename = { en = "Rename" },
	popup_rename_confirm_title = { en = "Apply this name?" },
	popup_rename_confirm_text = { en = "\"%s\" will be renamed to \"%s\"." },
	popup_import_title = { en = "Import a loadout code" },
	popup_import_text = {
		en = "Paste a code into the field below, then press Import. The loadout it holds is added to the "
			.. "vault as a new backup - nothing about your current loadout changes until you reapply it. A "
			.. "code only works for the class it was made for: the gear it names and the talent tree it used "
			.. "only exist for that class, so a code from another class will not work.",
	},
	popup_import = { en = "Import" },
	popup_confirm = { en = "Confirm" },
	popup_cancel = { en = "Cancel" },

	-- Notifications
	notify_saved = { en = "Loadout backed up as \"%s\"." },
	notify_deleted = { en = "Backup \"%s\" deleted." },
	notify_deleted_all = { en = "All %d backups were deleted." },
	notify_nothing_to_delete = { en = "There are no backups to delete." },
	notify_applied = { en = "Loadout reapplied from \"%s\"." },
	notify_missing = { en = "%d item(s) are no longer owned, so those slots were left untouched." },
	-- One per action: a message shared by two of them can only name one.
	notify_no_character = { en = "No operative is loaded, so there is nothing to save." },
	notify_no_character_reapply = { en = "No operative is loaded, so there is nothing to reapply." },
	notify_no_save = { en = "The game's save data isn't ready yet. Try again in a moment." },
	notify_no_backups = { en = "There are no backups to reapply yet." },
	notify_not_allowed = { en = "You can only change loadouts in the Mourningstar, the training grounds or the menus." },
	notify_failed = { en = "The loadout couldn't be reapplied." },
	notify_talents_skipped = {
		en = "The talent tree has changed since this backup was made, so your talent points were left alone.",
	},
	notify_rename_empty = { en = "Type a new name for the backup first." },
	notify_rename_unavailable = {
		en = "This build can't show the Rename prompt, so the backup keeps its name.",
	},
	notify_renamed = { en = "Backup renamed to \"%s\"." },

	-- Codes
	code_default_name = { en = "Imported Loadout" },
	notify_exported = {
		en = "The code for \"%s\" is on your clipboard (%d characters). Paste it anywhere you want to keep it "
			.. "or send it from.",
	},
	notify_exported_file = {
		en = "The clipboard wasn't available, so the code for \"%s\" was saved to %s.",
	},
	notify_export_failed = { en = "The code couldn't be created." },
	notify_imported = { en = "Backup \"%s\" imported." },
	notify_pick_backup = { en = "Pick a backup on the left first." },
	notify_code_empty = { en = "Paste a code into the field first." },
	notify_code_bad = { en = "That isn't a Loadout Vault code." },
	notify_code_damaged = {
		en = "That code is incomplete or got changed along the way. Copy the whole thing and try again.",
	},
	notify_code_version = {
		en = "That code was made by a different version of the mod, so this build can't read it.",
	},
	notify_code_class = {
		en = "That code was made for a %s, so it can't be used on another class.",
	},
	notify_code_unavailable = { en = "This build can't show the import prompt." },
	notify_view_failed = { en = "The Loadout Vault window couldn't be opened." },
	notify_view_unavailable = {
		en = "The Loadout Vault window isn't registered, so it can't be opened. The mod log will say why.",
	},
}
