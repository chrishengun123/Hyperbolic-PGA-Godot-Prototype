extends GeometricAlgebra
class_name HyperbolicGeometry

func multiply(a: Dictionary[int, float], b: Dictionary[int, float]) -> Dictionary[int, float]:
	var c: Dictionary[int, float]
	for key1 in a:
		for key2 in b:
			var wedge_product: Array = wedge(key1, key2)
			var key: int = wedge_product[0]
			var negative: int = 1 - 2 * (wedge_product[1] as int)
			if key1&1 and key2&1: negative *= -1
			c.set(key, c.get(key, 0) + a[key1] * b[key2] * negative)
	return c

#func translate(a: Dictionary[int, float], b: Dictionary[int, float], r: float) -> Dictionary[int, float]:
#	var rotor: Dictionary[int, float] = add({0:-1}, multiply(b, {1:r}))
#	rotor = normalize(rotor)
#	var c: Dictionary[int, float] = multiply(multiply(rotor, a), super.invert(rotor))
#	#floating point error correction
#	var dp = dot(c, c)
#	if c.has(1): dp -= c.get(1) * c.get(1)
#	c.set(1, sqrt(r*r+dp))
#	return c

func translate(a: Dictionary[int, float], b: Dictionary[int, float], r: float) -> Dictionary[int, float]:
	var c: Dictionary[int, float]
	var dp: float = dot(a, b)
	if a.has(1) and b.has(1): dp -= a.get(1,r) * b.get(1,r)
	var k: float = dp/(r*(r+b.get(1,r)))+a.get(1,r)/r
	c.set(1, (a.get(1,r)*b.get(1,r)+dp) / r)
	for key in (a.keys()+b.keys()):
		if key != 1:
			c.set(key, a.get(key, 0) + k * b.get(key, 0))
	# floating point error correction
	dp = dot(c, c)
	if c.has(1): dp -= c.get(1) * c.get(1)
	c.set(1, sqrt(r*r+dp))
	return c

func project(v: Dictionary[int, float], r: float) -> Dictionary[int, float]:
	var u: Dictionary[int, float]
	for key in v:
		if key != 1:
			u.set(key, (v.get(key,0)*r) / (v.get(1,0)+r))
	return u

func inverse_project(v: Dictionary[int, float], r: float) -> Dictionary[int, float]:
	var u: Dictionary[int, float]
	var vsquared = dot(v, v)
	u.set(1, r * ((r*r + vsquared) / (r*r - vsquared)))
	for key in v:
		if key != 1:
			u.set(key, (v.get(key,0)*2*r*r) / (r*r - vsquared))
	return u

func visual_scale(v: Dictionary[int, float], r: float) -> float:
	return (2*r) / (r+v.get(1,r))

func invert(v: Dictionary[int, float]) -> Dictionary[int, float]:
	var u: Dictionary[int, float] = super(v)
	if u.has(1): u.set(1, u.get(1) * -1)
	return u

func distance(a: Dictionary[int, float], b: Dictionary[int, float], r: float) -> float:
	return r * acosh((2*a.get(1)*b.get(1)-dot(a,b)) / (r*r))

func scale(v: Dictionary[int, float], s: float, r: float) -> Dictionary[int, float]:
	var negative: bool = s < 0
	if negative: s *= -1
	var d: float = distance({1:r}, v, r)
	var u: Dictionary[int, float]
	u.set(1, r*cosh(d*s/r))
	var ratio = (r*sinh(d*s/r)) / sqrt(v.get(1,r)*v.get(1,r)-r*r)
	for key in v:
		if key != 1:
			u.set(key, v.get(key) * ratio)
	if negative: u = invert(u)
	return u

func rotate(v: Dictionary[int, float], rad) -> Dictionary[int, float]:
	var u: Dictionary[int, float] = v.duplicate()
	u.set(2, v.get(2,0)*cos(rad) - v.get(4,0)*sin(rad))
	u.set(4, v.get(2,0)*sin(rad) + v.get(4,0)*cos(rad))
	return u

func draw_line(start: Dictionary[int, float], length: int, step: Dictionary[int, float], r: float) -> Array[Dictionary]:
	var line: Array[Dictionary]
	var acc: Dictionary[int, float] = {1:r}
	for i in range(length+1):
		line.append(translate(acc, start, r))
		acc = translate(acc, step, r)
	return line

func draw_equilateral(center: Dictionary[int, float], start: Dictionary[int, float], sides: int, r: float) -> Array[Dictionary]:
	var shape: Array[Dictionary]
	for i in range(sides+1):
		shape.append(translate(center, rotate(start, i*2*PI/sides), r))
	return shape
