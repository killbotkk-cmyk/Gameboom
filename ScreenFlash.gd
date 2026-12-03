extends ColorRect
class_name ScreenFlash

var _tween: Tween

func flash(intensity: float = 0.9, duration: float = 0.5) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	color = Color(1.0, 1.0, 1.0, clampf(intensity, 0.0, 1.0))
	_tween = create_tween()
	_tween.tween_property(self, "color:a", 0.0, maxf(duration, 0.05)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
