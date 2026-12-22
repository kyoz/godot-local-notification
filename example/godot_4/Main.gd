extends Node

@onready var not_granted_lbl: Control = $Canvas/Center/VBox/HBox/NotGrantedLbl
@onready var granted_lbl: Control = $Canvas/Center/VBox/HBox/GrantedLbl

var notification_tag: int = 1

func _ready() -> void:
	LocalNotification.init()

	_update_status()
	
	var _o: int = LocalNotification.connect("on_permission_request_completed", Callable(self, "_on_permission_request_completed"))
	

func _notification(what: int) -> void:
	if (what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN):
		_update_status()


func _on_permission_request_completed() -> void:
	_update_status()


func _update_status() -> void:
	not_granted_lbl.hide()
	granted_lbl.hide()
	
	
	if LocalNotification.isPermissionGranted():
		granted_lbl.show()
		return
	
	not_granted_lbl.show()


func _on_RequestPermissionBtn_pressed() -> void:
	LocalNotification.requestPermission()
	
	# To ensure the request process is done, you can use the signal as you like,
	# I prefer this solution
	await LocalNotification.on_permission_request_completed
	
	if LocalNotification.isPermissionGranted():
		OS.alert("Permission Granted")
	else:
		OS.alert("Permission is Denied or Blocked by system :'(")


func _on_GetPermissionStatusBtn_pressed() -> void:
	OS.alert(str(LocalNotification.isPermissionGranted()))


func _on_OpenSettingBtn_pressed() -> void:
	LocalNotification.openAppSetting()



func _on_ShowBtn_pressed() -> void:
	LocalNotification.cancel(notification_tag)
	LocalNotification.show("Normal Notification", "It works :))", 5, notification_tag)


func _on_ShowRepeatingBtn_pressed() -> void:
	LocalNotification.cancel(notification_tag)
	LocalNotification.showRepeating("Repeating Notification", "Next notification will fire in 15s", 5, 15, notification_tag)


func _on_ShowDailyBtn_pressed() -> void:
	LocalNotification.cancel(notification_tag)
	var current_time: Dictionary = Time.get_datetime_dict_from_system()
	var current_hour: int = current_time.hour
	var current_minute: int = current_time.minute + 1
	
	# This is just for testing, in real app, you just set hour and minute you want
	if (current_minute >= 60):
		current_hour += 1
		current_minute = 0
	
	if current_hour >= 24:
		current_hour = 0
	
	LocalNotification.showDaily("Daily Notification", "See you after a day :))", current_hour, current_minute, notification_tag)
	OS.alert("A notification will show after one minute and every day at that time :)")


func _on_CancelBtn_pressed() -> void:
	LocalNotification.cancel(notification_tag)
	OS.alert("Notification has been canceled")
