class_name ReservedSpace
extends Control
## 다른 층의 UI가 쓰는 높이만큼 비워 두는 자리 (main.tscn Column/HudSpace ← Hud.space_changed).


func _on_space_changed(height: float) -> void:
	custom_minimum_size.y = height
