extends RefCounted
class_name GeometricAlgebra

func add(a: Dictionary[int, float], b: Dictionary[int, float]) -> Dictionary[int, float]:
	var c: Dictionary[int, float] = a.duplicate_deep()
	for key in b:
		c.set(key, c.get(key,0) + b.get(key,0))
	return c

func wedge(a: int, b: int) -> Array:
	var c: int = a ^ b
	var negative: bool = false
	var i: int = 1
	while i <= b:
		if i&b:
			var j: int = i << 1
			while j <= a:
				if j&a: negative = !negative
				j <<= 1
		i <<= 1
	return [c, negative]

func multiply(a: Dictionary[int, float], b: Dictionary[int, float]) -> Dictionary[int, float]:
	var c: Dictionary[int, float]
	for key1 in a:
		for key2 in b:
			var wedge_product: Array = wedge(key1, key2)
			var key: int = wedge_product[0]
			var negative: int = 1 - 2 * (wedge_product[1] as int)
			c.set(key, c.get(key, 0) + a[key1] * b[key2] * negative)
	return c

func invert(v: Dictionary[int, float]) -> Dictionary[int, float]:
	var u: Dictionary[int, float] = v.duplicate()
	for key in u:
		if key != 0: u.set(key, u.get(key) * -1)
	return u

func dot(a: Dictionary[int, float], b: Dictionary[int, float]) -> float:
	var dp: float = 0
	for key in a:
		if b.has(key): dp += a.get(key) * b.get(key)
	return dp

func normalize(v: Dictionary[int, float]) -> Dictionary[int, float]:
	var bivector_product = 0
	for key in v: if key != 0: bivector_product += v.get(key) * v.get(key)
	var final_product = v.get(0)*v.get(0) - bivector_product
	var u = v.duplicate()
	for key in u:
		u.set(key, u.get(key)/sqrt(final_product))
	return u
