extends Node2D
class_name ComicBurstEffect

const WORDS_STANDARD_DE := ["PATSCH!", "ZACK!", "TREFFER!", "KLATSCH!"]
const WORDS_STANDARD_EN := ["SPLAT!", "ZAP!", "POW!", "SMACK!"]
const WORDS_SPEEDSTER_DE := ["ZISCH!", "BLITZ!", "ERWISCHT!"]
const WORDS_SPEEDSTER_EN := ["ZIP!", "FLASH!", "GOTCHA!"]
const WORDS_ARMOR_CRACK_DE := ["KLANG!", "KRACK!", "PENG!"]
const WORDS_ARMOR_CRACK_EN := ["CLANG!", "CRACK!", "DINK!"]
const WORDS_ARMORED_KILL_DE := ["BUMM!", "KRACH!", "KNACK!"]
const WORDS_ARMORED_KILL_EN := ["BOOM!", "SMASH!", "CRUSH!"]
const WORDS_GOLDEN_DE := ["JACKPOT!", "GOLD!", "SUPER!"]
const WORDS_GOLDEN_EN := ["JACKPOT!", "GOLD!", "SUPER!"]
const WORDS_EGG_POP_DE := ["PLOPP!", "PLATSCH!", "MATSCH!"]
const WORDS_EGG_POP_EN := ["POP!", "SQUISH!", "SPLAT!"]
const WORDS_EGG_HATCH_DE := ["SUMM!", "SCHLÜPFT!"]
const WORDS_EGG_HATCH_EN := ["BUZZ!", "HATCHED!"]
const WORDS_NEST_BONUS_DE := ["BONUS!", "VOLLTREFFER!"]
const WORDS_NEST_BONUS_EN := ["BONUS!", "BULLSEYE!"]

@onready var burst_sprite: Sprite2D = $BurstSprite
@onready var word_label: Label = $WordLabel
@onready var score_label: Label = $ScoreLabel

var _configured: bool = false


func _ready() -> void:
	if not _configured:
		setup("standard", "")


func setup(
	kind: String,
	subtext: String = "",
	scale_mult: float = 1.0,
	burst_tint: Color = Color.WHITE,
	word_color: Color = Color(1.0, 0.14, 0.12, 1.0)
) -> void:
	_configured = true
	var is_en := (GameState.language == "en")
	var words: Array = WORDS_STANDARD_EN if is_en else WORDS_STANDARD_DE
	match kind:
		"speedster":
			words = WORDS_SPEEDSTER_EN if is_en else WORDS_SPEEDSTER_DE
		"armor_crack":
			words = WORDS_ARMOR_CRACK_EN if is_en else WORDS_ARMOR_CRACK_DE
		"armored_kill":
			words = WORDS_ARMORED_KILL_EN if is_en else WORDS_ARMORED_KILL_DE
		"golden":
			words = WORDS_GOLDEN_EN if is_en else WORDS_GOLDEN_DE
		"egg_pop":
			words = WORDS_EGG_POP_EN if is_en else WORDS_EGG_POP_DE
		"egg_hatch":
			words = WORDS_EGG_HATCH_EN if is_en else WORDS_EGG_HATCH_DE
		"nest_bonus":
			words = WORDS_NEST_BONUS_EN if is_en else WORDS_NEST_BONUS_DE

	if burst_sprite != null:
		burst_sprite.modulate = burst_tint

	if word_label != null:
		word_label.add_theme_font_override("font", GameState.get_display_font())
		word_label.add_theme_color_override("font_color", word_color)
		word_label.text = str(words[randi() % words.size()])

	if score_label != null:
		score_label.add_theme_font_override("font", GameState.get_display_font())
		if subtext.is_empty():
			score_label.visible = false
		else:
			score_label.visible = true
			score_label.text = subtext

	scale = Vector2(0.22, 0.22) * scale_mult
	rotation = randf_range(-0.2, 0.2)

	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.18, 1.18) * scale_mult, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(0.98, 0.98) * scale_mult, 0.08)
	tw.tween_interval(0.24)
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.tween_property(self, "position:y", position.y - 38.0, 0.22)
	tw.set_parallel(false)
	tw.tween_callback(queue_free)
