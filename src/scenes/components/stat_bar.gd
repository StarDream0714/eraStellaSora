extends Control
var bar: ProgressBar
var label: Label
func _ready() -> void:
	_build()
func _build() -> void:
	if bar != null: return
	bar = ProgressBar.new(); bar.set_anchors_preset(Control.PRESET_FULL_RECT); bar.show_percentage=false; add_child(bar)
	label = Label.new(); label.set_anchors_preset(Control.PRESET_FULL_RECT); label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; add_child(label)
func setup(title: String, value: int, maximum: int, variation: String = "HpBar") -> void:
	_build(); bar.theme_type_variation=variation; bar.max_value=maxi(1,maximum); bar.value=clampi(value,0,maximum)
	label.text="%s %d/%d" % [title,value,maximum]
func set_values(value:int, maximum:int) -> void:
	_build(); bar.max_value=maxi(1,maximum); bar.value=clampi(value,0,maximum); label.text=label.text.split(" ")[0]+" %d/%d" % [value,maximum]
