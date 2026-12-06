extends Area2D
## A moving circular hitbox. Sweeping its disk over each timestep also covers thin targets.
var velocity := Vector2.ZERO
var radius := 5.0
var remaining := 330.0
var power := 1
var hostile := false
var attack := ""
var effect := ""
var pierce := 0
var bounce := 0
var steer := 0.0
var struck := {}
var tail := PackedVector2Array()
var finished := false
var tint := Color("#8de5db")

func configure(origin: Vector2, direction: Vector2, spec: Dictionary) -> void:
	position = origin
	radius = spec.radius
	velocity = direction.normalized() * float(spec.speed)
	power = spec.power
	remaining = spec.range
	hostile = spec.get("hostile", false)
	attack = spec.get("attack", "")
	effect = spec.get("status", "")
	pierce = spec.get("pierce", 0)
	bounce = spec.get("bounce", 0)
	steer = spec.get("steer", 0.0)
	tint = Color("#ff876f") if hostile else (Color("#ffce7f") if attack != "auto" else tint)
	monitoring = false
	monitorable = false
	var circle := CircleShape2D.new()
	circle.radius = radius
	var hitbox := CollisionShape2D.new()
	hitbox.shape = circle
	add_child(hitbox)

func nearest_target(targets: Array, excluded: String = "") -> Vector2:
	var dest := position + velocity
	var best := INF
	for target in targets:
		var dist := position.distance_squared_to(target.at)
		if not struck.has(target.id) and target.id != excluded and dist < best:
			dest = target.at
			best = dist
	return dest

func advance(delta: float, targets: Array, hit: Callable) -> void:
	if finished or delta <= 0:
		return
	if steer > 0 and not targets.is_empty():
		var target_dir := position.direction_to(nearest_target(targets))
		velocity = velocity.rotated(clampf(velocity.angle_to(target_dir), -steer * delta, steer * delta))
	var direction := velocity.normalized()
	var travel := minf(remaining, velocity.length() * delta)
	var contacts: Array = []
	for target in targets:
		if struck.has(target.id):
			continue
		var offset: Vector2 = target.at - position
		var along := offset.dot(direction)
		var reach := radius + float(target.radius)
		var cross := offset.length_squared() - along * along
		if cross > reach * reach:
			continue
		var half_chord := sqrt(maxf(0.0, reach * reach - cross))
		var entry := maxf(0.0, along - half_chord)
		if along + half_chord >= 0 and entry <= travel:
			contacts.append({"id":target.id,"distance":entry})
	contacts.sort_custom(func(a, b): return a.distance < b.distance)
	tail.append(position)
	if tail.size() > 5:
		tail.remove_at(0)
	for contact in contacts:
		struck[contact.id] = true
		var impact: Vector2 = position + direction * float(contact.distance)
		hit.call(contact.id, self, impact)
		if finished:
			return
		if bounce > 0 and targets.size() > struck.size():
			bounce -= 1
			remaining -= contact.distance
			position = impact
			velocity = position.direction_to(nearest_target(targets)) * velocity.length()
			queue_redraw()
			return
		if pierce == 0:
			position = impact
			finished = true
			return
		pierce -= 1
	position += direction * travel
	remaining -= travel
	finished = remaining <= 0
	queue_redraw()

func _draw() -> void:
	var pts := PackedVector2Array()
	for p in tail:
		pts.append(p - position)
	pts.append(Vector2.ZERO)
	if pts.size() >= 2:
		draw_polyline(pts, Color(tint, 0.48), radius * 0.8, true)
	draw_circle(Vector2.ZERO, radius, tint)
	draw_circle(Vector2(-1, -1), radius * 0.46, Color.WHITE)
