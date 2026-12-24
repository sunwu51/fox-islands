class_name Hud
extends CanvasLayer

signal resume_pressed
signal restart_pressed
signal quit_pressed

var _toast_tween: Tween
var _coin_tween: Tween

@onready var _coin_icon: TextureRect = %CoinIcon
@onready var _coin_count: Label = %CoinCount
@onready var _time: Label = %Time
@onready var _toast: Control = %Toast
@onready var _toast_text: Label = %ToastText
@onready var _fade: ColorRect = %Fade
@onready var _overlay: Control = %Overlay
@onready var _title: Label = %Title
@onready var _stars: Label = %Stars
@onready var _details: Label = %Details
@onready var _resume: Button = %Resume
@onready var _restart: Button = %Restart


func _ready() -> void:
	_resume.pressed.connect(resume_pressed.emit)
	_restart.pressed.connect(restart_pressed.emit)
	(%Quit as Button).pressed.connect(quit_pressed.emit)
	(%Quit as Button).visible = not OS.has_feature("web")
	_overlay.hide()
	_toast.modulate.a = 0.0
	_fade.modulate.a = 0.0


func set_coins(count: int, total: int) -> void:
	_coin_count.text = "%d / %d" % [count, total]
	if count == 0:
		return
	if _coin_tween:
		_coin_tween.kill()
	_coin_icon.pivot_offset = _coin_icon.size / 2.0
	_coin_icon.scale = Vector2.ONE * 1.45
	_coin_tween = create_tween()
	_coin_tween.tween_property(_coin_icon, "scale", Vector2.ONE, 0.3)


func set_time(seconds: float) -> void:
	_time.text = format_time(seconds)


func toast(text: String, seconds: float) -> void:
	if _toast_tween:
		_toast_tween.kill()
	_toast_text.text = text
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(seconds)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func fade(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, 0.22)
	await tween.finished


func show_title() -> void:
	_show_menu("狐狸与浮岛", "开始游戏")
	_restart.hide()


func show_pause() -> void:
	_show_menu("暂停", "继续")
	_restart.show()


func _show_menu(title: String, resume_text: String) -> void:
	_title.text = title
	_stars.hide()
	_details.text = "WASD 或方向键移动，鼠标转视角\n空格跳跃，按住跳得更高\nR 重新开始，Esc 暂停"
	_resume.text = resume_text
	_resume.show()
	_overlay.show()
	_resume.grab_focus()


func show_result(stars: int, coins: int, total: int, seconds: float, falls: int) -> void:
	_title.text = "过关！"
	_stars.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	_stars.show()
	_details.text = "金币  %d / %d\n用时  %s\n掉落  %d 次" % [coins, total, format_time(seconds), falls]
	_resume.hide()
	_restart.show()
	_overlay.show()
	_restart.grab_focus()


func hide_overlay() -> void:
	_overlay.hide()


static func format_time(seconds: float) -> String:
	return "%d:%04.1f" % [floori(seconds / 60.0), fmod(seconds, 60.0)]
