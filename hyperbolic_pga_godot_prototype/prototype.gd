extends Node2D

const R: float = 1
const VISUAL_R: float = 1024
var geometry := HyperbolicGeometry.new()
var player := HyperSprite2D.new()
var other :=  HyperSprite2D.new()
var hyperlines: Array[HyperLine2D]
var hypersprites: Array[HyperSprite2D]
var bullet_speed: float = 1.0/2.0
@export var delta_label: Label
@export var physics_delta_label: Label
@export var avg_delta_label: Label
@export var avg_physics_delta_label: Label
var max_process_delta = 0.01
var max_physics_process_delta = 0.01
var timer := Timer.new()
var timer2 := Timer.new()
var physics_performance_sum: float
var visual_performance_sum: float
var physics_process_sample_size: int = 0
var process_sample_size: int = 0

class HyperLine2D extends HyperbolicGeometry:
	var points: Array[Dictionary]
	var projection := Line2D.new()
	func translate_line(v: Dictionary[int, float], r: float):
		for i in range(points.size()):
			points[i] = translate(points[i], v, r)
	func project_line(r: float, visual_r: float):
		projection.clear_points()
		for i in range(points.size()):
			var projected_point = project(points[i], r)
			projection.add_point(Vector2(projected_point.get(2,0), projected_point.get(4,0)) * visual_r/r)
	func draw_line(start: Dictionary[int, float], length: int, step: Dictionary[int, float], r: float) -> Array[Dictionary]:
		points = super(start, length, step, r)
		return points
	func draw_equilateral(center: Dictionary[int, float], start: Dictionary[int, float], sides: int, r: float) -> Array[Dictionary]:
		points = super(center, start, sides, r)
		return points

class HyperSprite2D extends HyperbolicGeometry:
	var base_position: Dictionary[int, float] = {1:R, 2:0, 4:0}
	var velocity: Dictionary[int, float] = {1:R, 2:0, 4:0}
	var offset: Dictionary[int, float] = {1:R, 2:0, 4:0}
	var true_scale: Vector2 = Vector2.ONE
	var base_facing: Dictionary[int, float]
	var facing_offset: Dictionary[int, float]
	var sprite := Sprite2D.new()
	func _init() -> void:
		base_facing = translate(base_position, inverse_project({2:0.1*R}, R), R)
		facing_offset = translate(offset, inverse_project({2:0.1*R}, R), R)
	func translate_sprite(v: Dictionary[int, float], r: float):
		base_position = translate(base_position, v, r)
		base_facing = translate(base_facing, v, r)
	func move(delta: float, r: float):
		offset = translate(offset, scale(velocity, delta, r), r)
		facing_offset = translate(facing_offset, scale(velocity, delta, r), r)
	func project_sprite(r:float, visual_r: float):
		var projected_base_facing = project(translate(base_facing, invert(base_position), r), r)
		var base_angle = Vector2(projected_base_facing.get(2), projected_base_facing.get(4)).angle()
		var projected_offset_facing = project(translate(facing_offset, invert(offset), r), r)
		var offset_angle = Vector2(projected_offset_facing.get(2), projected_offset_facing.get(4)).angle()
		var true_position = translate(rotate(offset, base_angle+offset_angle), base_position, r)
		var projected_pos = project(true_position, r)
		sprite.position = Vector2(projected_pos.get(2), projected_pos.get(4)) * visual_r/r
		sprite.rotation = base_angle + offset_angle
		sprite.scale = true_scale * visual_scale(true_position, R)

func _ready() -> void:
	var boundary := Line2D.new()
	for i in range(361):
		boundary.add_point(Vector2.RIGHT.rotated(deg_to_rad(i)) * 1024)
	add_child(boundary)
	var hyperline: HyperLine2D
	var step_x = geometry.inverse_project({2:0.1*R}, R)
	var step_y = geometry.inverse_project({4:0.1*R}, R)
	const grid_range = 25
	const percision_loss = 5
	for i in range(grid_range*2+1):
		hyperline = HyperLine2D.new()
		hyperline.draw_line(geometry.scale(step_x, i-grid_range, R), grid_range/percision_loss, geometry.scale(step_y, percision_loss, R), R)
		hyperlines.append(hyperline)
		add_child(hyperline.projection)
		hyperline = HyperLine2D.new()
		hyperline.draw_line(geometry.scale(step_x, i-grid_range, R), grid_range/percision_loss, geometry.invert(geometry.scale(step_y, percision_loss, R)), R)
		hyperlines.append(hyperline)
		add_child(hyperline.projection)
		hyperline = HyperLine2D.new()
		hyperline.draw_line(geometry.scale(step_y, i-grid_range, R), grid_range/percision_loss, geometry.scale(step_x, percision_loss, R), R)
		hyperlines.append(hyperline)
		add_child(hyperline.projection)
		hyperline = HyperLine2D.new()
		hyperline.draw_line(geometry.scale(step_y, i-grid_range, R), grid_range/percision_loss, geometry.invert(geometry.scale(step_x, percision_loss, R)), R)
		hyperlines.append(hyperline)
		add_child(hyperline.projection)
	hyperline = HyperLine2D.new()
	hyperline.draw_equilateral({1:R}, geometry.scale(step_x, grid_range, R), 360*2, R)
	hyperlines.append(hyperline)
	add_child(hyperline.projection)
	
	other.translate_sprite(geometry.inverse_project({2: 0.5*R}, R), R)
	player.sprite.texture = preload("res://icon.svg")
	other.sprite.texture = preload("res://icon.svg")
	add_child(player.sprite)
	add_child(other.sprite)
	
	add_child(timer)
	timer.one_shot = true
	timer.start(0.5)
	add_child(timer2)
	timer2.one_shot = true
	timer2.start(999)
	timer.timeout.connect(_sampling_wait)

func _sampling_wait():
	timer2.start(0.5)

func _physics_process(delta: float) -> void:
	if timer.time_left > 0:
		max_physics_process_delta = delta
		return
	elif timer2.time_left <= 0:
		physics_process_sample_size += 1
		physics_performance_sum += max_physics_process_delta/delta*100
		avg_physics_delta_label.text = "average physics speed:\n"+str(physics_performance_sum/physics_process_sample_size)+"%"
	physics_delta_label.text = "physics process speed:\n"+str(max_physics_process_delta/delta*100)+"%"
	var velocity = Input.get_vector("left", "right", "up", "down") * delta
	var v: Dictionary[int, float] = {2: velocity.x, 4: velocity.y}
	#v = geometry.inverse_project(v, R)
	#player.translate_sprite(v, R)
	v = geometry.invert(geometry.inverse_project(v, R))
	other.translate_sprite(v, R)
	if Input.is_action_just_pressed("spawn_triangle"):
		var triangle := HyperLine2D.new()
		triangle.draw_equilateral({1:R}, geometry.inverse_project({2:0.01}, R), 3, R)
		triangle.projection.modulate = Color.GREEN
		hyperlines.append(triangle)
		add_child(triangle.projection)
	if Input.is_action_just_pressed("shoot"):
		var bullet := HyperSprite2D.new()
		bullet.sprite.texture = preload("res://icon.svg")
		var mouse_direction = get_local_mouse_position().normalized()
		bullet.velocity = geometry.inverse_project({2:mouse_direction.x*bullet_speed,4:mouse_direction.y*bullet_speed}, R)
		bullet.true_scale = Vector2.ONE / 2
		hypersprites.append(bullet)
		add_child(bullet.sprite)
		
	for hyperline in hyperlines:
		hyperline.translate_line(v, R)
	for hypersprite in hypersprites:
		hypersprite.translate_sprite(v, R)
		hypersprite.move(delta, R)

var last_frame: float = Time.get_ticks_msec()
var count:float = 0
var sum: float = 0

func _process(delta: float) -> void:
	if timer.time_left > 0:
		max_process_delta = delta
		last_frame = Time.get_ticks_msec()
		return
	elif timer2.time_left > 0:
		last_frame = Time.get_ticks_msec()
	elif timer2.time_left <= 0:
		count += 1
		sum += Time.get_ticks_msec() - last_frame
		print(sum/count)
		last_frame = Time.get_ticks_msec()
		
		process_sample_size += 1
		visual_performance_sum += max_process_delta/delta*100
		avg_delta_label.text = "average visual speed:\n"+str(visual_performance_sum/process_sample_size)+"%"
	delta_label.text = "visual process speed:\n"+str(max_process_delta/delta*100)+"%"
	player.project_sprite(R, VISUAL_R)
	other.project_sprite(R, VISUAL_R)
	for hyperline in hyperlines:
		hyperline.project_line(R, VISUAL_R)
	for hypersprite in hypersprites:
		hypersprite.project_sprite(R, VISUAL_R)
