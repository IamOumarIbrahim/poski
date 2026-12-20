class_name RuneShimmerEffect
extends RichTextEffect

## Custom Godot 4.8 RichTextEffect for living crimson-gold lore keywords ([rune]...[/rune]).

var bbcode: String = "rune"


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var speed: float = float(char_fx.env.get("speed", 3.5))
	var phase: float = char_fx.elapsed_time * speed - float(char_fx.relative_index) * 0.35
	var glow: float = 0.5 + 0.5 * sin(phase)
	char_fx.offset.y = roundf(sin(phase * 0.7) * 1.2)
	var base_col := Color(0.62, 0.12, 0.13)
	var peak_col := Color(0.84, 0.36, 0.14)
	char_fx.color = base_col.lerp(peak_col, glow * 0.65)
	return true
