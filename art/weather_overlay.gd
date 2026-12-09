extends Control
var weather = "Clear"
var elapsed = 0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	elapsed+=dt
	queue_redraw()

func _draw() -> void:
	var width=size.x
	var height=size.y
	if width<1 or height<1: return
	# Sparse, square-edged rain streaks, tinted for the subdued medieval palette.
	if weather=="Rain":
		for i in range(110):
			var x=fmod(i*137.13+elapsed*110,width+30)-15
			var y=fmod(i*71.83+elapsed*310,height+20)-10
			draw_line(Vector2(floor(x/2)*2,floor(y/2)*2),Vector2(floor(x/2)*2-4,floor(y/2)*2+12),Color(0.68,0.76,0.76,0.22),1.5)
	# Edge darkening is drawn beneath the HUD, not baked into the models.
	for i in range(12):
		var inset=float(i)*4
		var a=0.022*(1.0-float(i)/12.0)
		draw_rect(Rect2(inset,inset,width-inset*2,4),Color(0.06,0.07,0.08,a))
		draw_rect(Rect2(inset,height-inset-4,width-inset*2,4),Color(0.06,0.07,0.08,a))
		draw_rect(Rect2(inset,inset,4,height-inset*2),Color(0.06,0.07,0.08,a))
		draw_rect(Rect2(width-inset-4,inset,4,height-inset*2),Color(0.06,0.07,0.08,a))
