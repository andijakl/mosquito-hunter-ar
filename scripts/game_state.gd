extends Node

signal settings_changed
signal language_changed(lang: String)
signal difficulty_changed(diff: String)
signal high_scores_loaded

const LEGACY_HIGH_SCORES_KEY := "high_scores_v1"
const HIGH_SCORES_KEY := "high_scores_v2"
const SETTINGS_KEY := "settings_v1"
const MAX_HIGH_SCORES := 5

const DIFF_EASY := "easy"
const DIFF_NORMAL := "normal"
const DIFF_HARD := "hard"
const DIFF_TIME_ATTACK := "time_attack"
const TIME_ATTACK_TARGET := 15
const DIFFICULTIES: Array[String] = [DIFF_EASY, DIFF_NORMAL, DIFF_HARD, DIFF_TIME_ATTACK]

const SORT_PRIMARY := "primary"
const SORT_HITS := "hits"
const SORT_ACCURACY := "accuracy"

const DEFAULT_HIGH_SCORES_BY_DIFF: Dictionary = {
	"easy": [
		{"name": "SONNEN-JÄGER", "score": 750, "hits": 7, "accuracy": 54},
		{"name": "GARTEN-PROFI", "score": 600, "hits": 6, "accuracy": 47},
		{"name": "SUMM-FAN", "score": 450, "hits": 5, "accuracy": 40},
		{"name": "KLATSCH-KING", "score": 300, "hits": 3, "accuracy": 33},
		{"name": "ANFÄNGER", "score": 150, "hits": 2, "accuracy": 26},
	],
	"normal": [
		{"name": "FLIEGEN-MAX", "score": 900, "hits": 9, "accuracy": 52},
		{"name": "SUMM-PROFI", "score": 700, "hits": 7, "accuracy": 45},
		{"name": "BLITZ-JÄGER", "score": 500, "hits": 5, "accuracy": 38},
		{"name": "KÄFER-FAN", "score": 350, "hits": 4, "accuracy": 32},
		{"name": "MÜCKEN-SCHRECK", "score": 200, "hits": 2, "accuracy": 25},
	],
	"hard": [
		{"name": "MEGA-JÄGER", "score": 1400, "hits": 10, "accuracy": 50},
		{"name": "TURBO-ASS", "score": 1100, "hits": 8, "accuracy": 43},
		{"name": "GOLD-FÄNGER", "score": 850, "hits": 6, "accuracy": 37},
		{"name": "PANZER-KNACKER", "score": 600, "hits": 5, "accuracy": 31},
		{"name": "PROFI-SCHÜTZE", "score": 400, "hits": 3, "accuracy": 25},
	],
	"time_attack": [
		{"name": "BLITZ-SWAT", "time": 22.5, "hits": 15, "accuracy": 55},
		{"name": "TURBO-KLATSCH", "time": 28.0, "hits": 15, "accuracy": 48},
		{"name": "ZACK-JÄGER", "time": 34.2, "hits": 15, "accuracy": 41},
		{"name": "SUMM-FLITZER", "time": 41.0, "hits": 15, "accuracy": 34},
		{"name": "JAGD-SPRINT", "time": 50.5, "hits": 15, "accuracy": 27},
	],
}

const DIFFICULTY_CONFIGS: Dictionary = {
	"easy": {
		"speed_mult": 0.50,
		"mosquito_scale_mult": 1.38,
		"paranoia_enabled": false,
		"paranoia_per_shot": 0.0,
		"paranoia_per_hit": 0.0,
		"paranoia_decay_rate": 0.25,
		"paranoia_decay_grace": 0.15,
		"paranoia_strength": 0.0,
		"speedster_evade_enabled": false,
		"evade_cooldown_mult": 4.0,
		"evade_radius_mult": 0.0,
		"evade_strength_mult": 0.0,
		"miss_penalty": 2,
		"hit_radius_mult": 1.42,
		"crosshair_scale": 1.30,
		"golden_chance": 0.12,
		"armored_chance": 0.12,
		"speedster_chance": 0.16,
		"bgm_path": "res://assets/audio/bgm_easy_buzz.mp3",
	},
	"normal": {
		"speed_mult": 0.92,
		"mosquito_scale_mult": 1.14,
		"paranoia_enabled": true,
		"paranoia_per_shot": 0.08,
		"paranoia_per_hit": 0.025,
		"paranoia_decay_rate": 0.22,
		"paranoia_decay_grace": 0.18,
		"paranoia_strength": 0.28,
		"speedster_evade_enabled": true,
		"evade_cooldown_mult": 2.5,
		"evade_radius_mult": 0.52,
		"evade_strength_mult": 0.34,
		"miss_penalty": 5,
		"hit_radius_mult": 1.12,
		"crosshair_scale": 1.04,
		"golden_chance": 0.13,
		"armored_chance": 0.24,
		"speedster_chance": 0.25,
		"bgm_path": "res://assets/audio/bgm_normal_swarm.mp3",
	},
	"hard": {
		"speed_mult": 1.34,
		"mosquito_scale_mult": 1.02,
		"paranoia_enabled": true,
		"paranoia_per_shot": 0.13,
		"paranoia_per_hit": 0.045,
		"paranoia_decay_rate": 0.17,
		"paranoia_decay_grace": 0.25,
		"paranoia_strength": 0.52,
		"speedster_evade_enabled": true,
		"evade_cooldown_mult": 1.05,
		"evade_radius_mult": 0.90,
		"evade_strength_mult": 0.72,
		"miss_penalty": 10,
		"hit_radius_mult": 1.00,
		"crosshair_scale": 0.96,
		"golden_chance": 0.14,
		"armored_chance": 0.34,
		"speedster_chance": 0.36,
		"bgm_path": "res://assets/audio/bgm_hard_frenzy.mp3",
	},
	"time_attack": {
		"speed_mult": 0.98,
		"mosquito_scale_mult": 1.12,
		"paranoia_enabled": true,
		"paranoia_per_shot": 0.10,
		"paranoia_per_hit": 0.03,
		"paranoia_decay_rate": 0.22,
		"paranoia_decay_grace": 0.18,
		"paranoia_strength": 0.35,
		"speedster_evade_enabled": true,
		"evade_cooldown_mult": 1.85,
		"evade_radius_mult": 0.60,
		"evade_strength_mult": 0.45,
		"miss_penalty": 0,
		"hit_radius_mult": 1.10,
		"crosshair_scale": 1.02,
		"golden_chance": 0.13,
		"armored_chance": 0.20,
		"speedster_chance": 0.27,
		"bgm_path": "res://assets/audio/bgm_time_attack_dash.mp3",
	},
}

const TRANSLATIONS: Dictionary = {
	"de": {
		"game_title": "MÜCKEN-JÄGER AR",
		"subtitle_touch": "Bewege dein Handy oder wische zum Zielen.\nTippe zum Schießen – 60 Sekunden Jagdzeit!",
		"subtitle_desktop": "Ziele mit Maus, Pfeiltasten oder AR-Kamera.\nKlicke oder drücke Leertaste zum Schießen – 60 Sekunden!",
		"subtitle_touch_time_attack": "Bewege dein Handy oder wische zum Zielen.\nTriff alle 15 Mücken so schnell wie möglich!",
		"subtitle_desktop_time_attack": "Ziele mit Maus, Pfeiltasten oder AR-Kamera.\nTriff alle 15 Mücken so schnell wie möglich!",
		"start_hunt": "JAGD STARTEN",
		"settings": "EINSTELLUNGEN",
		"back": "ZURÜCK",
		"difficulty": "SCHWIERIGKEIT",
		"diff_easy": "LEICHT",
		"diff_normal": "MITTEL",
		"diff_hard": "SCHWER",
		"diff_time_attack": "ZEITJAGD",
		"diff_desc_easy": "Größere & langsamere Mücken • Keine Paranoia • -2 bei Fehlschuss",
		"diff_desc_normal": "Ausgewogener Mix • Leichte Paranoia beim Schießen • -5 bei Fehlschuss",
		"diff_desc_hard": "Kleinere, schnelle Mücken • Starke Paranoia • -10 bei Fehlschuss",
		"diff_desc_time_attack": "15 Mücken • Kein Nachspawnen • Schnellste Zeit gewinnt!",
		"leaderboard": "BESTENLISTE",
		"leaderboard_for": "BESTENLISTE – %s",
		"sort_score": "PUNKTE",
		"sort_time": "ZEIT",
		"sort_hits": "TREFFER",
		"sort_accuracy": "QUOTE",
		"record_points": "REKORD: %d PUNKTE",
		"points_short": "PKT",
		"points_hud": "PUNKTE: %d",
		"remaining_hud": "ÜBRIG: %d / %d",
		"paranoia_label": "PARANOIA",
		"player_you": "DU",
		"player_default": "JÄGER",
		"on": "AN",
		"off": "AUS",
		"ar_camera_btn": "AR-KAMERA: %s",
		"camera_btn": "KAMERA",
		"camera_on_btn": "KAMERA: AN",
		"camera_starting_btn": "KAMERA...",
		"sound_on_btn": "TON: AN",
		"sound_off_btn": "TON: AUS",
		"room_mode": "ZIMMER-MODUS",
		"live_camera_active": "LIVE-KAMERA AKTIV",
		"camera_starting": "KAMERA STARTET...",
		"hint_touch": "Wischen zum Zielen • 2. Finger oder Tippen zum Schießen!",
		"hint_desktop": "Maus bewegen / Pfeiltasten zum Zielen • Klick oder Leertaste zum Schießen!",
		"toast_cam_active_touch": "Live-Kamera aktiv – Handy bewegen zum Zielen • Tippen zum Schießen!",
		"toast_cam_active_desktop": "Live-Kamera aktiv – Kamera bewegen zum Zielen • Klick / Leertaste zum Schießen!",
		"toast_room_mode": "Zimmer-Modus aktiv.",
		"callout_armor": "PANZER!",
		"callout_speedster": "FLITZER! +%d",
		"callout_golden": "GOLD! +%d",
		"callout_remaining": "NOCH %d!",
		"callout_clear": "ALLE ERWISCHT!",
		"callout_egg_pop": "EIER WEG! +%d",
		"callout_egg_pop_ta": "EIER WEG!",
		"callout_nesting_bonus": "BRUT-BONUS! +%d",
		"callout_eggs_hatched": "GESCHLÜPFT! +%d",
		"ar_scan_pan": "AR-SCAN: SEITLICH SCHWENKEN ◀ ▶",
		"ar_scan_capturing": "AR-SCAN: %d/%d • WEITER SCHWENKEN ◀ ▶",
		"ar_scan_locked": "AR-TIEFE AKTIV • %d KANTEN",
		"ar_scan_edges_only": "AR-KANTEN: %d • SEITLICH FÜR TIEFE",
		"mosquito_standard": "Standard-Mücke",
		"mosquito_speedster": "Flitzer-Mücke",
		"mosquito_armored": "Panzer-Brummer",
		"mosquito_golden": "Gold-Königin",
		"time_up": "ZEIT ABGELAUFEN!",
		"time_attack_done": "ALLE 15 ERWISCHT!",
		"new_record": "★ NEUER REKORD! ★",
		"stat_score": "ENDSTAND",
		"stat_time": "ZEIT",
		"stat_hits": "TREFFER",
		"stat_accuracy": "QUOTE",
		"play_again": "NOCHMAL SPIELEN",
		"main_menu": "HAUPTMENÜ",
		"settings_title": "EINSTELLUNGEN",
		"setting_player_name": "SPIELERNAME",
		"player_name_placeholder": "DU",
		"setting_language": "SPRACHE",
		"setting_ar_mode": "AR-KAMERA-MODUS",
		"setting_depth_display": "TIEFEN-ANZEIGE",
		"setting_sfx": "SOUNDEFFEKTE",
		"setting_music": "HINTERGRUNDMUSIK",
		"lang_de": "DEUTSCH",
		"lang_en": "ENGLISH",
		"guide": "ANLEITUNG",
		"tutorial": "TUTORIAL",
		"start_tutorial": "TUTORIAL STARTEN",
		"guide_title": "ANLEITUNG",
		"guide_sec_controls": "STEUERUNG",
		"guide_ctrl_ar_title": "AR-KAMERA-MODUS",
		"guide_ctrl_ar_body": "Bewege dein Handy oder deine Kamera im Raum, um die Mücken zu suchen. Tippe auf den Bildschirm (oder klicke / drücke Leertaste), um zu schießen!",
		"guide_ctrl_room_title": "ZIMMER-MODUS (OHNE KAMERA)",
		"guide_ctrl_room_body": "Touch: Mit 1 Finger wischen zum Zielen, mit dem 2. Finger tippen oder kurz antippen zum Schießen.\nDesktop: Maus bewegen oder WASD / Pfeiltasten zum Zielen, Linksklick oder Leertaste zum Schießen.",
		"guide_sec_mosquitos": "MÜCKEN-ARTEN",
		"guide_bug_std_pts": "100 PKT",
		"guide_bug_std_desc": "Klassische gelbe Mücke. Fliegt ruhig – weicht nur bei aktiver Paranoia ab Mittel aus.",
		"guide_bug_spd_pts": "200 PKT",
		"guide_bug_spd_desc": "Grüne Flitzer-Mücke mit Fliegerbrille. Klein, schnell und weicht dem Fadenkreuz flink aus!",
		"guide_bug_arm_pts": "300 PKT",
		"guide_bug_arm_desc": "Gepanzerter Brummer mit Helm. Benötigt 2 Treffer – der erste sprengt die Panzerung!",
		"guide_bug_gld_pts": "500 PKT",
		"guide_bug_gld_desc": "Seltene Gold-Königin mit Krone. Fliegt im Zickzack und bringt riesige Bonuspunkte!",
		"guide_sec_modes": "SPIELMODI",
		"guide_mode_timed_title": "60-SEKUNDEN-JAGD (LEICHT / MITTEL / SCHWER)",
		"guide_mode_timed_body": "Sammle in 60 Sekunden so viele Punkte wie möglich! Leicht bietet größere, langsamere Mücken ohne Paranoia. Ab Mittel steigt beim Schießen die Paranoia – kurze Pausen beruhigen den Schwarm.",
		"guide_mode_ta_title": "ZEITJAGD (15 MÜCKEN & PARANOIA)",
		"guide_mode_ta_body": "Erwische alle 15 Mücken ohne Nachspawnen so schnell wie möglich! Jeder Schuss erhöht die Paranoia-Anzeige – je höher die Paranoia, desto nervöser weichen alle Mücken deinem Fadenkreuz aus. Kurze Schusspausen lassen die Paranoia wieder sinken.",
		"tut_badge": "TUTORIAL",
		"tut_menu_btn": "MENÜ",
		"tut_step1_title": "SCHRITT 1/3 – ZIELEN",
		"tut_step1_touch": "Bewege dein Handy oder wische über den Bildschirm, bis die gelbe Mücke im Fadenkreuz ist!",
		"tut_step1_desktop": "Bewege die Maus oder nutze WASD / Pfeiltasten, bis die gelbe Mücke im Fadenkreuz ist!",
		"tut_step2_title": "SCHRITT 2/3 – SCHIESSEN",
		"tut_step2_touch": "Super gezielt! Tippe jetzt auf den Bildschirm (oder mit dem 2. Finger), um die Mücke zu treffen!",
		"tut_step2_desktop": "Super gezielt! Klicke jetzt links oder drücke die Leertaste, um die Mücke zu treffen!",
		"tut_step3_title": "SCHRITT 3/3 – SPEZIAL-MÜCKEN",
		"tut_step3_body": "Erwische den Panzer-Brummer (2 Treffer nötig!) und den grünen Flitzer (weicht flink aus)!",
		"tut_locked_callout": "ZIEL ERFASST!",
		"tut_done_title": "TUTORIAL ABGESCHLOSSEN!",
		"tut_done_body": "Stark gemacht, Mücken-Jäger!\nDu beherrschst Zielen, Schießen und Spezial-Mücken.\nBereit für eine echte Jagd?",
		"kb_title": "SPIELERNAME",
		"kb_space": "LEERTASTE",
		"kb_clear": "LEEREN",
		"kb_done": "FERTIG",
		"kb_cancel": "ABBRECHEN",
		"ar_too_dark_notice": "Zu dunkel! Bitte Licht einschalten oder Kamera-Abdeckung entfernen.",
		"pause_btn": "PAUSE",
		"pause_title": "PAUSIERT",
		"pause_resume": "FORTSETZEN",
		"pause_quit": "ZUM HAUPTMENÜ",
		"licenses_credits": "LIZENZEN & CREDITS",
		"licenses_title": "LIZENZEN & CREDITS",
		"lic_sec_credits": "CREDITS",
		"lic_credits_subtitle": "MÜCKEN-JÄGER AR / MOSQUITO HUNTER AR",
		"lic_credits_body": "Ein Augmented-Reality-Comic-Arcade-Spiel.\nKonzept, Gamedesign, Comic-Grafiken, Soundeffekte, Musik & Programmierung für Mücken-Jäger AR.\nDie Ressourcen (einschließlich Grafiken, Soundeffekte und Musik) wurden von Google Pillowfort anhand eigener Prompts erstellt.\nErstellt mit der Godot Engine 4.\n\nVielen Dank fürs Spielen und fröhliche Mückenjagd!",
		"lic_sec_engine": "GODOT ENGINE",
		"lic_godot_title": "GODOT ENGINE – MIT-LIZENZ",
		"lic_godot_intro": "Dieses Spiel basiert auf der Open-Source-Spiel-Engine Godot Engine (https://godotengine.org).",
		"lic_sec_fonts": "SCHRIFTARTEN & DRITTANBIETER",
		"lic_fonts_title": "OPEN-SOURCE-SCHRIFTARTEN (SIL OFL 1.1)",
		"lic_fonts_body": "Verwendete Schriftarten: Bangers, Varela Round, Noto Sans, Noto Sans Symbols 2 und Noto Emoji.\nLizenziert unter der SIL Open Font License, Version 1.1 (OFL-1.1).\nDie Schriftarten dürfen frei verwendet, eingebettet und weitergegeben werden, solange sie nicht einzeln verkauft werden und dieser Lizenzhinweis erhalten bleibt.",
		"lic_thirdparty_title": "WEITERE OPEN-SOURCE-KOMPONENTEN",
		"lic_thirdparty_body": "Die Godot Engine enthält Open-Source-Bibliotheken von Drittanbietern unter permissiven Lizenzen (u. a. MIT, BSD, Zlib und FreeType License), darunter FreeType, zlib, libpng, libogg, libvorbis, Mbed TLS und ICU. Alle jeweiligen Urheberrechte verbleiben bei ihren Autoren.",
	},
	"en": {
		"game_title": "MOSQUITO HUNTER AR",
		"subtitle_touch": "Move your phone or swipe to aim.\nTap to shoot – 60 seconds of hunting!",
		"subtitle_desktop": "Aim with mouse, arrow keys, or AR camera.\nClick or press Space to shoot – 60 seconds!",
		"subtitle_touch_time_attack": "Move your phone or swipe to aim.\nSwat all 15 mosquitos as fast as you can!",
		"subtitle_desktop_time_attack": "Aim with mouse, arrow keys, or AR camera.\nSwat all 15 mosquitos as fast as you can!",
		"start_hunt": "START HUNT",
		"settings": "SETTINGS",
		"back": "BACK",
		"difficulty": "DIFFICULTY",
		"diff_easy": "EASY",
		"diff_normal": "MEDIUM",
		"diff_hard": "HARD",
		"diff_time_attack": "TIME ATTACK",
		"diff_desc_easy": "Larger & slower mosquitos • No paranoia • -2 miss penalty",
		"diff_desc_normal": "Balanced swarm • Mild paranoia on shots • -5 miss penalty",
		"diff_desc_hard": "Smaller, fast swarm • High paranoia • -10 miss penalty",
		"diff_desc_time_attack": "15 mosquitos • No respawns • Fastest time wins!",
		"leaderboard": "HIGH SCORES",
		"leaderboard_for": "HIGH SCORES – %s",
		"sort_score": "SCORE",
		"sort_time": "TIME",
		"sort_hits": "HITS",
		"sort_accuracy": "ACC %",
		"record_points": "BEST: %d POINTS",
		"points_short": "PTS",
		"points_hud": "SCORE: %d",
		"remaining_hud": "LEFT: %d / %d",
		"paranoia_label": "PARANOIA",
		"player_you": "YOU",
		"player_default": "HUNTER",
		"on": "ON",
		"off": "OFF",
		"ar_camera_btn": "AR CAMERA: %s",
		"camera_btn": "CAMERA",
		"camera_on_btn": "CAMERA: ON",
		"camera_starting_btn": "CAMERA...",
		"sound_on_btn": "SOUND: ON",
		"sound_off_btn": "SOUND: OFF",
		"room_mode": "ROOM MODE",
		"live_camera_active": "LIVE CAMERA ACTIVE",
		"camera_starting": "STARTING CAMERA...",
		"hint_touch": "Swipe to aim • 2nd finger or tap to shoot!",
		"hint_desktop": "Move mouse / arrow keys to aim • Click or Space to shoot!",
		"toast_cam_active_touch": "Live camera active – Move phone to aim • Tap to shoot!",
		"toast_cam_active_desktop": "Live camera active – Move camera to aim • Click / Space to shoot!",
		"toast_room_mode": "Room mode active.",
		"callout_armor": "ARMOR!",
		"callout_speedster": "ZIPPY! +%d",
		"callout_golden": "GOLD! +%d",
		"callout_remaining": "%d LEFT!",
		"callout_clear": "ALL CLEAR!",
		"callout_egg_pop": "EGGS POPPED! +%d",
		"callout_egg_pop_ta": "EGGS POPPED!",
		"callout_nesting_bonus": "NEST BONUS! +%d",
		"callout_eggs_hatched": "HATCHED! +%d",
		"ar_scan_pan": "AR SCAN: PAN SIDEWAYS ◀ ▶",
		"ar_scan_capturing": "AR SCAN: %d/%d • KEEP PANNING ◀ ▶",
		"ar_scan_locked": "AR DEPTH ACTIVE • %d EDGES",
		"ar_scan_edges_only": "AR EDGES: %d • PAN FOR DEPTH",
		"mosquito_standard": "Standard Mosquito",
		"mosquito_speedster": "Speedster Mosquito",
		"mosquito_armored": "Armored Tank",
		"mosquito_golden": "Golden Queen",
		"time_up": "TIME'S UP!",
		"time_attack_done": "ALL 15 SWATTED!",
		"new_record": "★ NEW RECORD! ★",
		"stat_score": "FINAL SCORE",
		"stat_time": "TIME",
		"stat_hits": "HITS",
		"stat_accuracy": "ACCURACY",
		"play_again": "PLAY AGAIN",
		"main_menu": "MAIN MENU",
		"settings_title": "SETTINGS",
		"setting_player_name": "PLAYER NAME",
		"player_name_placeholder": "YOU",
		"setting_language": "LANGUAGE",
		"setting_ar_mode": "AR CAMERA MODE",
		"setting_depth_display": "DEPTH DISPLAY",
		"setting_sfx": "SOUND EFFECTS",
		"setting_music": "BACKGROUND MUSIC",
		"lang_de": "DEUTSCH",
		"lang_en": "ENGLISH",
		"guide": "HOW TO PLAY",
		"tutorial": "TUTORIAL",
		"start_tutorial": "START TUTORIAL",
		"guide_title": "HOW TO PLAY",
		"guide_sec_controls": "CONTROLS",
		"guide_ctrl_ar_title": "AR CAMERA MODE",
		"guide_ctrl_ar_body": "Move your phone or camera around the room to spot mosquitos. Tap the screen (or click / press Space) to shoot!",
		"guide_ctrl_room_title": "ROOM MODE (NO CAMERA)",
		"guide_ctrl_room_body": "Touch: Drag with 1 finger to aim, tap with a 2nd finger or quick-tap to shoot.\nDesktop: Move mouse or use WASD / Arrow keys to aim, left-click or press Space to shoot.",
		"guide_sec_mosquitos": "MOSQUITO TYPES",
		"guide_bug_std_pts": "100 PTS",
		"guide_bug_std_desc": "Classic yellow mosquito. Flies steadily – only dodges when Paranoia rises in Medium and above.",
		"guide_bug_spd_pts": "200 PTS",
		"guide_bug_spd_desc": "Green Speedster with goggles. Small, quick, and darts away from your crosshair!",
		"guide_bug_arm_pts": "300 PTS",
		"guide_bug_arm_desc": "Armored Tank wearing a helmet. Takes 2 hits – the first shot cracks its armor!",
		"guide_bug_gld_pts": "500 PTS",
		"guide_bug_gld_desc": "Rare Golden Queen with a crown. Zig-zags fast and awards massive bonus points!",
		"guide_sec_modes": "GAME MODES",
		"guide_mode_timed_title": "60-SECOND HUNT (EASY / MEDIUM / HARD)",
		"guide_mode_timed_body": "Score as many points as possible in 60 seconds! Easy has larger, slower mosquitos and no paranoia. Medium introduces mild paranoia when shooting, and Hard cranks up speed and paranoia.",
		"guide_mode_ta_title": "TIME ATTACK (15 MOSQUITOS & PARANOIA)",
		"guide_mode_ta_body": "Swat all 15 mosquitos with no respawns as fast as you can! Every shot raises the Paranoia meter – higher Paranoia makes all mosquitos flee your crosshair. Pause briefly between shots to let Paranoia cool down.",
		"tut_badge": "TUTORIAL",
		"tut_menu_btn": "MENU",
		"tut_step1_title": "STEP 1/3 – AIMING",
		"tut_step1_touch": "Move your phone or drag the screen to bring the yellow mosquito into the crosshair!",
		"tut_step1_desktop": "Move the mouse or use WASD / Arrow keys to bring the yellow mosquito into the crosshair!",
		"tut_step2_title": "STEP 2/3 – SHOOTING",
		"tut_step2_touch": "Great aim! Now tap the screen (or tap with a 2nd finger) to swat the mosquito!",
		"tut_step2_desktop": "Great aim! Now left-click or press Space to swat the mosquito!",
		"tut_step3_title": "STEP 3/3 – SPECIAL MOSQUITOS",
		"tut_step3_body": "Swat the Armored Tank (needs 2 hits!) and the green Speedster (dodges quickly)!",
		"tut_locked_callout": "TARGET LOCKED!",
		"tut_done_title": "TUTORIAL COMPLETE!",
		"tut_done_body": "Awesome job, Mosquito Hunter!\nYou mastered aiming, shooting, and special mosquitos.\nReady for a real hunt?",
		"kb_title": "PLAYER NAME",
		"kb_space": "SPACE",
		"kb_clear": "CLEAR",
		"kb_done": "OK",
		"kb_cancel": "CANCEL",
		"ar_too_dark_notice": "Too dark! Please turn on lights or remove camera cover.",
		"pause_btn": "PAUSE",
		"pause_title": "PAUSE",
		"pause_resume": "RESUME",
		"pause_quit": "MAIN MENU",
		"licenses_credits": "LICENSES & CREDITS",
		"licenses_title": "LICENSES & CREDITS",
		"lic_sec_credits": "CREDITS",
		"lic_credits_subtitle": "MOSQUITO HUNTER AR / MÜCKEN-JÄGER AR",
		"lic_credits_body": "An Augmented Reality comic-arcade bug-swatting game.\nConcept, game design, comic-style visuals, sound effects, music & programming for Mosquito Hunter AR.\nThe resources (including graphics, sound effects, and music) were created by Google Pillowfort based on the developer's prompts.\nBuilt with Godot Engine 4.\n\nThank you for playing and happy swatting!",
		"lic_sec_engine": "GODOT ENGINE",
		"lic_godot_title": "GODOT ENGINE – MIT LICENSE",
		"lic_godot_intro": "This game is powered by the open-source Godot Engine (https://godotengine.org).",
		"lic_sec_fonts": "FONTS & THIRD-PARTY",
		"lic_fonts_title": "OPEN-SOURCE FONTS (SIL OFL 1.1)",
		"lic_fonts_body": "Fonts used: Bangers, Varela Round, Noto Sans, Noto Sans Symbols 2, and Noto Emoji.\nLicensed under the SIL Open Font License, Version 1.1 (OFL-1.1).\nThese fonts may be freely used, embedded, and redistributed provided they are not sold by themselves and this license notice is preserved.",
		"lic_thirdparty_title": "OTHER OPEN-SOURCE COMPONENTS",
		"lic_thirdparty_body": "Godot Engine includes third-party open-source libraries under permissive licenses (including MIT, BSD, Zlib, and FreeType licenses), such as FreeType, zlib, libpng, libogg, libvorbis, Mbed TLS, and ICU. All respective copyrights remain with their authors.",
	},
}

var last_score: int = 0
var last_time_seconds: float = 0.0
var last_hits: int = 0
var last_shots: int = 0
var last_was_new_record: bool = false
var last_rank: int = -1
var last_difficulty: String = DIFF_NORMAL

# Persisted settings
var language: String = "de"
var difficulty: String = DIFF_NORMAL
var prefer_ar_camera: bool = true
var show_depth_overlay: bool = false
var player_name: String = ""
var sfx_enabled: bool = true
var music_enabled: bool = true

var settings_return_scene: String = "res://scenes/title_screen.tscn"
var guide_return_scene: String = "res://scenes/title_screen.tscn"
var is_tutorial_mode: bool = false

# Per-difficulty high scores: { "easy": [...], "normal": [...], "hard": [...] }
var high_scores_by_diff: Dictionary = {}
var _data_loaded: bool = false
var _unsub_auto_save: Callable

var _display_font: FontVariation
var _body_font: FontVariation
var _comic_theme: Theme


func _ready() -> void:
	high_scores_by_diff = DEFAULT_HIGH_SCORES_BY_DIFF.duplicate(true)
	_load_all_persistent_data()
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		if not _data_loaded:
			return {}
		return {
			SETTINGS_KEY: _build_settings_payload(),
			HIGH_SCORES_KEY: _build_scores_payload(),
		}
	, {"intervalMs": 15000})


func _exit_tree() -> void:
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()


func is_touch_device() -> bool:
	return (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)


const UI_MODE_DESKTOP := 0
const UI_MODE_TOUCH_LANDSCAPE := 1
const UI_MODE_PORTRAIT := 2


func get_ui_layout_mode(vp_size: Vector2) -> int:
	if vp_size.y > vp_size.x * 1.05:
		return UI_MODE_PORTRAIT
	if is_touch_device():
		return UI_MODE_TOUCH_LANDSCAPE
	return UI_MODE_DESKTOP


func is_portrait_viewport(vp_size: Vector2) -> bool:
	return vp_size.y > vp_size.x * 1.05


func tr_text(key: String) -> String:
	var lang_dict: Dictionary = TRANSLATIONS.get(language, TRANSLATIONS["de"])
	if lang_dict.has(key):
		return str(lang_dict[key])
	var fallback_dict: Dictionary = TRANSLATIONS["de"]
	return str(fallback_dict.get(key, key))


func is_time_attack(diff: String = "") -> bool:
	var d := diff if not diff.is_empty() else difficulty
	return d == DIFF_TIME_ATTACK


func format_time_seconds(seconds: float) -> String:
	return "%.1f s" % maxf(0.0, seconds)


func get_difficulty_name(diff: String = "") -> String:
	var d := diff if not diff.is_empty() else difficulty
	return tr_text("diff_" + d)


func get_difficulty_config(diff: String = "") -> Dictionary:
	var d := diff if not diff.is_empty() else difficulty
	if DIFFICULTY_CONFIGS.has(d):
		return DIFFICULTY_CONFIGS[d]
	return DIFFICULTY_CONFIGS[DIFF_NORMAL]


func set_language(new_lang: String) -> void:
	if new_lang != "de" and new_lang != "en":
		return
	if language == new_lang:
		return
	language = new_lang
	save_settings()
	language_changed.emit(language)
	settings_changed.emit()


func set_difficulty(new_diff: String) -> void:
	if not (new_diff in DIFFICULTIES):
		return
	if difficulty == new_diff:
		return
	difficulty = new_diff
	save_settings()
	if AudioManager != null:
		AudioManager.set_bgm_for_difficulty(difficulty)
	difficulty_changed.emit(difficulty)
	settings_changed.emit()


func set_prefer_ar_camera(enabled: bool) -> void:
	if prefer_ar_camera == enabled:
		return
	prefer_ar_camera = enabled
	save_settings()
	settings_changed.emit()


func set_show_depth_overlay(enabled: bool) -> void:
	if show_depth_overlay == enabled:
		return
	show_depth_overlay = enabled
	save_settings()
	settings_changed.emit()


func set_player_name(new_name: String) -> void:
	var cleaned := new_name.strip_edges()
	if cleaned.length() > 16:
		cleaned = cleaned.substr(0, 16)
	if player_name == cleaned:
		return
	player_name = cleaned
	save_settings()
	settings_changed.emit()


func get_effective_player_name() -> String:
	var cleaned := player_name.strip_edges()
	if not cleaned.is_empty():
		return cleaned
	return tr_text("player_you")


func set_sfx_enabled(enabled: bool) -> void:
	if sfx_enabled == enabled:
		return
	sfx_enabled = enabled
	if AudioManager != null:
		AudioManager.apply_audio_settings(sfx_enabled, music_enabled)
	save_settings()
	settings_changed.emit()


func set_music_enabled(enabled: bool) -> void:
	if music_enabled == enabled:
		return
	music_enabled = enabled
	if AudioManager != null:
		AudioManager.apply_audio_settings(sfx_enabled, music_enabled)
	save_settings()
	settings_changed.emit()


func _build_settings_payload() -> Dictionary:
	return {
		"schemaVersion": 2,
		"language": language,
		"difficulty": difficulty,
		"prefer_ar_camera": prefer_ar_camera,
		"show_depth_overlay": show_depth_overlay,
		"player_name": player_name,
		"sfx_enabled": sfx_enabled,
		"music_enabled": music_enabled,
	}


func save_settings() -> void:
	PillowfortStorage.set_value(SETTINGS_KEY, _build_settings_payload())


func _finite_int(val: Variant, fallback: int) -> int:
	if val is int or val is float:
		var f := float(val)
		if not is_nan(f) and not is_inf(f):
			return int(round(f))
	return fallback


func _finite_float(val: Variant, fallback: float) -> float:
	if val is int or val is float:
		var f := float(val)
		if not is_nan(f) and not is_inf(f):
			return f
	return fallback


func _default_accuracy_for_sample(diff: String, entry_name: String) -> int:
	var def_list: Array = DEFAULT_HIGH_SCORES_BY_DIFF.get(diff, [])
	for entry in def_list:
		if entry is Dictionary and str(entry.get("name", "")) == entry_name:
			return clampi(int(entry.get("accuracy", 0)), 0, 100)
	return 0


func _sanitize_score_list(raw_entries: Variant, diff: String) -> Array:
	var loaded: Array = []
	var is_ta := is_time_attack(diff)
	if raw_entries is Array:
		for item in raw_entries:
			if item is Dictionary:
				var entry_name := str(item.get("name", tr_text("player_default"))).strip_edges()
				if entry_name.is_empty():
					entry_name = tr_text("player_default")
				if entry_name.length() > 16:
					entry_name = entry_name.substr(0, 16)
				var entry_acc := clampi(_finite_int(item.get("accuracy"), 0), 0, 100)
				if entry_acc == 0:
					entry_acc = _default_accuracy_for_sample(diff, entry_name)
				if is_ta:
					var entry_time := _finite_float(item.get("time"), -1.0)
					if entry_time > 0.0 and entry_time < 9999.0:
						var entry_hits := maxi(0, _finite_int(item.get("hits"), TIME_ATTACK_TARGET))
						loaded.append({"name": entry_name, "time": snappedf(entry_time, 0.1), "hits": entry_hits, "accuracy": entry_acc})
				else:
					var entry_score := maxi(0, _finite_int(item.get("score"), 0))
					var entry_hits := maxi(0, _finite_int(item.get("hits"), 0))
					loaded.append({"name": entry_name, "score": entry_score, "hits": entry_hits, "accuracy": entry_acc})
	if loaded.is_empty():
		var def_list: Array = DEFAULT_HIGH_SCORES_BY_DIFF.get(diff, DEFAULT_HIGH_SCORES_BY_DIFF[DIFF_NORMAL])
		return def_list.duplicate(true)
	if is_ta:
		loaded.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["time"]) < float(b["time"])
		)
	else:
		loaded.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["score"]) > int(b["score"])
		)
	return loaded.slice(0, MAX_HIGH_SCORES)


func _build_scores_payload() -> Dictionary:
	var boards: Dictionary = {}
	for diff in DIFFICULTIES:
		var clean_list: Array = []
		var src_list: Array = high_scores_by_diff.get(diff, [])
		var is_ta := is_time_attack(diff)
		for e in src_list:
			if e is Dictionary:
				var acc := clampi(_finite_int(e.get("accuracy"), 0), 0, 100)
				if is_ta:
					clean_list.append({
						"name": str(e.get("name", "JÄGER")),
						"time": snappedf(float(e.get("time", 99.9)), 0.1),
						"hits": int(e.get("hits", TIME_ATTACK_TARGET)),
						"accuracy": acc,
					})
				else:
					clean_list.append({
						"name": str(e.get("name", "JÄGER")),
						"score": int(e.get("score", 0)),
						"hits": int(e.get("hits", 0)),
						"accuracy": acc,
					})
		boards[diff] = clean_list
	return {
		"schemaVersion": 3,
		"boards": boards,
	}


func _load_all_persistent_data() -> void:
	# 1. Load settings
	var s_res: Dictionary = await PillowfortStorage.get_value(SETTINGS_KEY, null)
	if not is_inside_tree():
		return
	if s_res.get("ok", false) and s_res.get("data") is Dictionary:
		var raw_s: Dictionary = s_res["data"]
		var saved_lang := str(raw_s.get("language", "de"))
		if saved_lang == "de" or saved_lang == "en":
			language = saved_lang
		var saved_diff := str(raw_s.get("difficulty", DIFF_NORMAL))
		if saved_diff in DIFFICULTIES:
			difficulty = saved_diff
		if raw_s.has("prefer_ar_camera"):
			prefer_ar_camera = bool(raw_s["prefer_ar_camera"])
		if raw_s.has("show_depth_overlay"):
			show_depth_overlay = bool(raw_s["show_depth_overlay"])
		if raw_s.has("player_name"):
			var saved_name := str(raw_s["player_name"]).strip_edges()
			if saved_name.length() > 16:
				saved_name = saved_name.substr(0, 16)
			player_name = saved_name
		if raw_s.has("sfx_enabled"):
			sfx_enabled = bool(raw_s["sfx_enabled"])
		if raw_s.has("music_enabled"):
			music_enabled = bool(raw_s["music_enabled"])

	if AudioManager != null:
		AudioManager.apply_audio_settings(sfx_enabled, music_enabled)
		AudioManager.set_bgm_for_difficulty(difficulty)

	# 2. Load per-difficulty high scores (with migration from v1 normal scores)
	var hs_res: Dictionary = await PillowfortStorage.get_value(HIGH_SCORES_KEY, null)
	if not is_inside_tree():
		return

	var loaded_v2 := false
	if hs_res.get("ok", false) and hs_res.get("data") is Dictionary:
		var raw_hs: Dictionary = hs_res["data"]
		var boards: Variant = raw_hs.get("boards", null)
		if boards is Dictionary:
			for diff in DIFFICULTIES:
				high_scores_by_diff[diff] = _sanitize_score_list(boards.get(diff, []), diff)
			loaded_v2 = true

	if not loaded_v2:
		var legacy_res: Dictionary = await PillowfortStorage.get_value(LEGACY_HIGH_SCORES_KEY, null)
		if not is_inside_tree():
			return
		for diff in DIFFICULTIES:
			high_scores_by_diff[diff] = DEFAULT_HIGH_SCORES_BY_DIFF[diff].duplicate(true)
		if legacy_res.get("ok", false) and legacy_res.get("data") is Dictionary:
			var raw_leg: Dictionary = legacy_res["data"]
			high_scores_by_diff[DIFF_NORMAL] = _sanitize_score_list(raw_leg.get("entries", []), DIFF_NORMAL)

	_data_loaded = true
	high_scores_loaded.emit()
	settings_changed.emit()


func get_high_scores(diff: String = "") -> Array:
	var d := diff if not diff.is_empty() else difficulty
	if not high_scores_by_diff.has(d):
		high_scores_by_diff[d] = DEFAULT_HIGH_SCORES_BY_DIFF.get(d, DEFAULT_HIGH_SCORES_BY_DIFF[DIFF_NORMAL]).duplicate(true)
	return high_scores_by_diff[d]


func get_sorted_high_scores(diff: String = "", sort_by: String = SORT_PRIMARY) -> Array:
	var d := diff if not diff.is_empty() else difficulty
	var is_ta := is_time_attack(d)
	var copy: Array = get_high_scores(d).duplicate(true)
	copy.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sort_by == SORT_HITS:
			var ha := int(a.get("hits", 0))
			var hb := int(b.get("hits", 0))
			if ha != hb:
				return ha > hb
		elif sort_by == SORT_ACCURACY:
			var aa := int(a.get("accuracy", 0))
			var ab := int(b.get("accuracy", 0))
			if aa != ab:
				return aa > ab
		# Tie-breaker (or SORT_PRIMARY): Time asc for Time Attack, Score desc otherwise
		if is_ta:
			var ta := float(a.get("time", 9999.0))
			var tb := float(b.get("time", 9999.0))
			if not is_equal_approx(ta, tb):
				return ta < tb
		else:
			var sa := int(a.get("score", 0))
			var sb := int(b.get("score", 0))
			if sa != sb:
				return sa > sb
		return bool(a.get("is_latest", false)) and not bool(b.get("is_latest", false))
	)
	return copy


func record_round_result(score: int, hits: int, shots: int) -> void:
	last_score = maxi(0, score)
	last_time_seconds = 0.0
	last_hits = maxi(0, hits)
	last_shots = maxi(0, shots)
	last_difficulty = difficulty

	var acc := get_accuracy_percent()
	var prev_best := get_best_score(last_difficulty)
	last_was_new_record = last_score > prev_best and last_score > 0

	var current_list: Array = get_high_scores(last_difficulty)
	var merged: Array = current_list.duplicate(true)
	var player_entry := {
		"name": get_effective_player_name(),
		"score": last_score,
		"hits": last_hits,
		"accuracy": acc,
		"is_latest": true,
	}
	for e in merged:
		if e is Dictionary:
			e.erase("is_latest")
	merged.append(player_entry)
	merged.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a["score"])
		var sb := int(b["score"])
		if sa != sb:
			return sa > sb
		return bool(a.get("is_latest", false)) and not bool(b.get("is_latest", false))
	)
	merged = merged.slice(0, MAX_HIGH_SCORES)

	last_rank = -1
	for i in range(merged.size()):
		if bool(merged[i].get("is_latest", false)):
			last_rank = i
			break

	high_scores_by_diff[last_difficulty] = merged
	PillowfortStorage.set_value(HIGH_SCORES_KEY, _build_scores_payload())


func record_time_attack_result(elapsed_seconds: float, hits: int, shots: int) -> void:
	last_time_seconds = maxf(0.1, snappedf(elapsed_seconds, 0.1))
	last_score = 0
	last_hits = maxi(0, hits)
	last_shots = maxi(0, shots)
	last_difficulty = DIFF_TIME_ATTACK

	var acc := get_accuracy_percent()
	var prev_best := get_best_time(DIFF_TIME_ATTACK)
	last_was_new_record = (prev_best <= 0.0 or last_time_seconds < prev_best)

	var current_list: Array = get_high_scores(DIFF_TIME_ATTACK)
	var merged: Array = current_list.duplicate(true)
	var player_entry := {
		"name": get_effective_player_name(),
		"time": last_time_seconds,
		"hits": last_hits,
		"accuracy": acc,
		"is_latest": true,
	}
	for e in merged:
		if e is Dictionary:
			e.erase("is_latest")
	merged.append(player_entry)
	merged.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta := float(a["time"])
		var tb := float(b["time"])
		if not is_equal_approx(ta, tb):
			return ta < tb
		return bool(a.get("is_latest", false)) and not bool(b.get("is_latest", false))
	)
	merged = merged.slice(0, MAX_HIGH_SCORES)

	last_rank = -1
	for i in range(merged.size()):
		if bool(merged[i].get("is_latest", false)):
			last_rank = i
			break

	high_scores_by_diff[DIFF_TIME_ATTACK] = merged
	PillowfortStorage.set_value(HIGH_SCORES_KEY, _build_scores_payload())


func get_best_score(diff: String = "") -> int:
	var list: Array = get_high_scores(diff)
	if list.is_empty():
		return 0
	return int(list[0].get("score", 0))


func get_best_time(diff: String = DIFF_TIME_ATTACK) -> float:
	var list: Array = get_high_scores(diff)
	if list.is_empty():
		return 0.0
	return float(list[0].get("time", 0.0))


func get_accuracy_percent() -> int:
	if last_shots <= 0:
		return 0
	return clampi(int(round(float(last_hits) / float(last_shots) * 100.0)), 0, 100)


func get_display_font() -> FontVariation:
	if _display_font == null:
		_display_font = _make_font("res://assets/fonts/Bangers-Regular.ttf")
	return _display_font


func get_body_font() -> FontVariation:
	if _body_font == null:
		_body_font = _make_font("res://assets/fonts/VarelaRound-Regular.ttf")
	return _body_font


func _make_font(ttf_path: String) -> FontVariation:
	var fv := FontVariation.new()
	if ResourceLoader.exists(ttf_path):
		fv.base_font = load(ttf_path)
	var fallbacks: Array[Font] = []
	for fb_path in [
		"res://assets/fonts/NotoSansSymbols2-Regular.ttf",
		"res://assets/fonts/NotoEmoji-Regular.ttf",
	]:
		if ResourceLoader.exists(fb_path):
			var fb_res: Resource = load(fb_path)
			if fb_res is Font:
				fallbacks.append(fb_res)
	fv.fallbacks = fallbacks
	return fv


func make_button_style(bg: Color, shadow_y: float = 5.0, shadow_x: float = 3.0, pressed: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(13)
	sb.shadow_color = Color(0.03, 0.04, 0.06, 0.94)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(shadow_x, shadow_y)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12 if pressed else 10
	sb.content_margin_bottom = 8 if pressed else 10
	return sb


func apply_colored_button_style(btn: Button, normal_bg: Color, hover_bg: Color, pressed_bg: Color, font_col: Color = Color(0.05, 0.06, 0.08, 1.0)) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(normal_bg, 5.0, 3.0, false))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_bg, 6.0, 4.0, false))
	btn.add_theme_stylebox_override("focus", make_button_style(hover_bg, 6.0, 4.0, false))
	btn.add_theme_stylebox_override("pressed", make_button_style(pressed_bg, 2.0, 1.0, true))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)
	var is_light_text := font_col.get_luminance() > 0.5
	var outline_col := Color(0.04, 0.05, 0.07, 0.96) if is_light_text else Color(1.0, 0.98, 0.88, 0.55)
	btn.add_theme_color_override("font_outline_color", outline_col)
	btn.add_theme_constant_override("outline_size", 3 if is_light_text else 2)


func make_window_card_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.14, 0.19, 0.97)
	sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0.02, 0.03, 0.05, 0.92)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(7, 8)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func make_header_banner_style(bg: Color = Color(0.07, 0.25, 0.33, 1.0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
	sb.border_width_left = 0
	sb.border_width_top = 0
	sb.border_width_right = 0
	sb.border_width_bottom = 4
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


func make_inner_card_style(
	bg: Color = Color(0.13, 0.20, 0.27, 0.98),
	border_col: Color = Color(0.04, 0.05, 0.07, 1.0),
	shadow_offset: Vector2 = Vector2(3, 4),
	pad_x: float = 14.0,
	pad_y: float = 10.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(13)
	sb.shadow_color = Color(0.02, 0.03, 0.05, 0.88)
	sb.shadow_size = 0
	sb.shadow_offset = shadow_offset
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func make_ribbon_badge_style(
	bg: Color = Color(0.08, 0.28, 0.37, 1.0),
	border_col: Color = Color(0.04, 0.05, 0.07, 1.0)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(11)
	sb.shadow_color = Color(0.02, 0.03, 0.05, 0.90)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(3, 4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


func make_leaderboard_row(
	rank_index: int,
	p_name: String,
	value_text: String,
	is_latest: bool = false,
	compact: bool = false,
	ui_mode: int = -1,
	hits_text: String = "",
	acc_text: String = "",
	active_sort: String = SORT_PRIMARY
) -> PanelContainer:
	var mode := ui_mode
	if mode < 0:
		var vp := get_viewport()
		mode = get_ui_layout_mode(vp.get_visible_rect().size) if vp != null else UI_MODE_DESKTOP
	var is_portrait := (mode == UI_MODE_PORTRAIT)
	var is_touch_land := (mode == UI_MODE_TOUCH_LANDSCAPE)

	var body_font := get_body_font()
	var display_font := get_display_font()

	var row_panel := PanelContainer.new()
	row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var row_sb := StyleBoxFlat.new()
	row_sb.set_corner_radius_all(12 if is_portrait else 9)
	row_sb.content_margin_left = 16 if is_portrait else (12 if is_touch_land else 10)
	row_sb.content_margin_right = 18 if is_portrait else (14 if is_touch_land else 12)
	row_sb.content_margin_top = 10 if is_portrait else (5 if is_touch_land else (3 if compact else 4))
	row_sb.content_margin_bottom = 10 if is_portrait else (5 if is_touch_land else (3 if compact else 4))

	if is_latest:
		row_sb.bg_color = Color(0.11, 0.33, 0.22, 0.98)
		row_sb.border_color = Color(0.28, 0.94, 0.46, 1.0)
		row_sb.set_border_width_all(4 if is_portrait else 3)
	elif rank_index == 0:
		row_sb.bg_color = Color(0.24, 0.21, 0.12, 0.96)
		row_sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
		row_sb.set_border_width_all(3 if is_portrait else 2)
	elif rank_index == 1:
		row_sb.bg_color = Color(0.17, 0.24, 0.31, 0.96)
		row_sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
		row_sb.set_border_width_all(3 if is_portrait else 2)
	elif rank_index == 2:
		row_sb.bg_color = Color(0.22, 0.18, 0.16, 0.96)
		row_sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
		row_sb.set_border_width_all(3 if is_portrait else 2)
	elif rank_index % 2 == 0:
		row_sb.bg_color = Color(0.14, 0.21, 0.28, 0.94)
		row_sb.border_color = Color(0.05, 0.07, 0.10, 0.9)
		row_sb.set_border_width_all(3 if is_portrait else 2)
	else:
		row_sb.bg_color = Color(0.11, 0.17, 0.23, 0.94)
		row_sb.border_color = Color(0.05, 0.07, 0.10, 0.9)
		row_sb.set_border_width_all(3 if is_portrait else 2)

	row_panel.add_theme_stylebox_override("panel", row_sb)

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 14 if is_portrait else 10)
	row_panel.add_child(hbox)

	# Medal / rank badge pill
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(96 if is_portrait else (52 if is_touch_land else 42), 0)
	var badge_sb := StyleBoxFlat.new()
	badge_sb.set_corner_radius_all(10 if is_portrait else 7)
	badge_sb.set_border_width_all(3 if is_portrait else 2)
	badge_sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
	badge_sb.shadow_color = Color(0.02, 0.03, 0.05, 0.85)
	badge_sb.shadow_size = 0
	badge_sb.shadow_offset = Vector2(3, 3) if is_portrait else Vector2(2, 2)
	badge_sb.content_margin_left = 10 if is_portrait else 6
	badge_sb.content_margin_right = 10 if is_portrait else 6
	badge_sb.content_margin_top = 5 if is_portrait else 2
	badge_sb.content_margin_bottom = 5 if is_portrait else 2

	var badge_text := "#%d" % (rank_index + 1)
	var badge_fg := Color(0.06, 0.07, 0.09, 1.0)
	if rank_index == 0:
		badge_sb.bg_color = Color(1.0, 0.82, 0.14, 1.0)
		badge_text = "★ 1"
	elif rank_index == 1:
		badge_sb.bg_color = Color(0.84, 0.89, 0.95, 1.0)
	elif rank_index == 2:
		badge_sb.bg_color = Color(0.86, 0.52, 0.25, 1.0)
	else:
		badge_sb.bg_color = Color(0.18, 0.27, 0.36, 1.0)
		badge_fg = Color(0.86, 0.92, 0.96, 1.0)
	badge.add_theme_stylebox_override("panel", badge_sb)

	var rank_sz := 36 if is_portrait else (22 if is_touch_land else (18 if compact else 20))
	var name_sz := (36 if is_latest else 34) if is_portrait else ((22 if is_latest else 20) if is_touch_land else (19 if is_latest else (17 if compact else 18)))
	var val_sz := 36 if is_portrait else (23 if is_touch_land else (19 if compact else 21))
	var sub_sz := 32 if is_portrait else (20 if is_touch_land else (17 if compact else 18))

	var rank_lbl := Label.new()
	rank_lbl.text = badge_text
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_lbl.add_theme_font_override("font", display_font)
	rank_lbl.add_theme_font_size_override("font_size", rank_sz)
	rank_lbl.add_theme_color_override("font_color", badge_fg)
	if rank_index >= 3:
		rank_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.95))
		rank_lbl.add_theme_constant_override("outline_size", 3 if is_portrait else 2)
	badge.add_child(rank_lbl)

	var name_lbl := Label.new()
	name_lbl.text = p_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", display_font if is_latest else body_font)
	name_lbl.add_theme_font_size_override("font_size", name_sz)
	name_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.68, 1.0) if is_latest else Color(0.95, 0.97, 0.99, 1.0))
	name_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.9))
	name_lbl.add_theme_constant_override("outline_size", 4 if is_portrait else 2)

	var val_lbl := Label.new()
	val_lbl.text = value_text
	val_lbl.custom_minimum_size = Vector2(180 if is_portrait else (112 if is_touch_land else 96), 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_override("font", display_font)
	val_lbl.add_theme_font_size_override("font_size", val_sz if active_sort == SORT_PRIMARY else sub_sz)
	if is_latest:
		val_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.68, 1.0))
	elif active_sort == SORT_PRIMARY:
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22, 1.0) if rank_index == 0 else Color(0.98, 0.98, 1.0, 1.0))
	else:
		val_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.90, 0.95))
	val_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.95))
	val_lbl.add_theme_constant_override("outline_size", 4 if is_portrait else 2)

	hbox.add_child(badge)
	hbox.add_child(name_lbl)
	hbox.add_child(val_lbl)

	if not hits_text.is_empty():
		var hits_lbl := Label.new()
		hits_lbl.text = hits_text
		hits_lbl.custom_minimum_size = Vector2(105 if is_portrait else (72 if is_touch_land else 62), 0)
		hits_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hits_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hits_lbl.add_theme_font_override("font", display_font if active_sort == SORT_HITS else body_font)
		hits_lbl.add_theme_font_size_override("font_size", val_sz if active_sort == SORT_HITS else sub_sz)
		if is_latest:
			hits_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.68, 1.0))
		elif active_sort == SORT_HITS:
			hits_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.56, 1.0))
		else:
			hits_lbl.add_theme_color_override("font_color", Color(0.72, 0.86, 0.78, 0.94))
		hits_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.92))
		hits_lbl.add_theme_constant_override("outline_size", 3 if is_portrait else 2)
		hbox.add_child(hits_lbl)

	if not acc_text.is_empty():
		var acc_lbl := Label.new()
		acc_lbl.text = acc_text
		acc_lbl.custom_minimum_size = Vector2(115 if is_portrait else (76 if is_touch_land else 66), 0)
		acc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		acc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		acc_lbl.add_theme_font_override("font", display_font if active_sort == SORT_ACCURACY else body_font)
		acc_lbl.add_theme_font_size_override("font_size", val_sz if active_sort == SORT_ACCURACY else sub_sz)
		if is_latest:
			acc_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.68, 1.0))
		elif active_sort == SORT_ACCURACY:
			acc_lbl.add_theme_color_override("font_color", Color(0.42, 0.88, 1.0, 1.0))
		else:
			acc_lbl.add_theme_color_override("font_color", Color(0.72, 0.84, 0.94, 0.94))
		acc_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.07, 0.92))
		acc_lbl.add_theme_constant_override("outline_size", 3 if is_portrait else 2)
		hbox.add_child(acc_lbl)

	return row_panel


func get_comic_theme() -> Theme:
	if _comic_theme != null:
		return _comic_theme

	var theme := Theme.new()
	var body_font := get_body_font()
	var display_font := get_display_font()
	var touch := is_touch_device()

	theme.default_font = body_font
	theme.default_font_size = 24 if touch else 18

	# Default PanelContainer style: dark tactical comic slate with 4px ink border and chunky offset shadow
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.09, 0.14, 0.19, 0.97)
	panel_sb.border_color = Color(0.04, 0.05, 0.07, 1.0)
	panel_sb.set_border_width_all(4)
	panel_sb.set_corner_radius_all(18)
	panel_sb.shadow_color = Color(0.02, 0.03, 0.05, 0.92)
	panel_sb.shadow_size = 0
	panel_sb.shadow_offset = Vector2(7, 8)
	panel_sb.content_margin_left = 20
	panel_sb.content_margin_right = 20
	panel_sb.content_margin_top = 16
	panel_sb.content_margin_bottom = 16
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# Primary Comic Button (vibrant hazard gold with bold ink border & tactile shadow compression)
	var btn_normal := make_button_style(Color(1.0, 0.82, 0.14, 1.0), 5.0, 3.0, false)
	btn_normal.content_margin_left = 22
	btn_normal.content_margin_right = 22
	btn_normal.content_margin_top = 11
	btn_normal.content_margin_bottom = 11

	var btn_hover := make_button_style(Color(1.0, 0.90, 0.32, 1.0), 6.0, 4.0, false)
	btn_hover.content_margin_left = 22
	btn_hover.content_margin_right = 22
	btn_hover.content_margin_top = 11
	btn_hover.content_margin_bottom = 11

	var btn_pressed := make_button_style(Color(0.92, 0.64, 0.08, 1.0), 2.0, 1.0, true)
	btn_pressed.content_margin_left = 22
	btn_pressed.content_margin_right = 22
	btn_pressed.content_margin_top = 13
	btn_pressed.content_margin_bottom = 9

	var btn_disabled := make_button_style(Color(0.35, 0.40, 0.46, 0.85), 2.0, 1.0, false)
	btn_disabled.content_margin_left = 22
	btn_disabled.content_margin_right = 22
	btn_disabled.content_margin_top = 11
	btn_disabled.content_margin_bottom = 11

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_font("font", "Button", display_font)
	theme.set_font_size("font_size", "Button", 32 if touch else 26)
	theme.set_color("font_color", "Button", Color(0.05, 0.06, 0.08, 1.0))
	theme.set_color("font_hover_color", "Button", Color(0.05, 0.06, 0.08, 1.0))
	theme.set_color("font_pressed_color", "Button", Color(0.05, 0.06, 0.08, 1.0))
	theme.set_color("font_outline_color", "Button", Color(1.0, 0.98, 0.88, 0.55))
	theme.set_constant("outline_size", "Button", 2)

	theme.set_color("font_color", "Label", Color(0.93, 0.96, 0.98, 1.0))

	_comic_theme = theme
	return _comic_theme
