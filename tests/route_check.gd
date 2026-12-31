extends SceneTree

const Voyage = preload("res://scripts/voyage.gd")
const LEGS := 20

# Compare repeatable circuits using only public buyers and local quotes.
# Replacement fuel is paid before every purchase. Value unsold cargo at zero.
func pilot(run: Voyage, dest: int) -> bool:
	for id in run.cargo.keys():
		var qty := run.trade_limit(id,false)
		if qty > 0:
			run.trade(id,qty,false)
	if run.refuel_limit() > 0:
		run.refuel(run.refuel_limit())
	if run.fuel < run.fuel_cost(dest):
		return false
	var target: Dictionary = run.ports[dest]
	var ids: Array = run.profiles[target.id].buyers.duplicate()
	ids.sort_custom(func(a,b): return run.items[a].base > run.items[b].base)
	for id in ids:
		var qty := run.trade_limit(id,true)
		var expected := int(run.items[id].base*(1.0+run.markup(id,target.zone)))
		while qty>0:
			var order := run.quote(id,qty,true)
			if order.balance>=38 and order.average<expected:
				run.trade(id,qty,true)
				break
			qty -= 1
	var trip = run.prepare_trip(dest)
	trip.resolve(false)
	return run.commit_trip(trip)

func _initialize():
	var args := OS.get_cmdline_user_args()
	var samples := 10 if args.is_empty() else maxi(1,args[0].to_int())
	var source := Voyage.new()
	for funds in [500,30000]:
		var routes := []
		var visits := {}
		for place in source.ports:
			visits[place.id] = 0
		for a in source.ports.size():
			for b in range(a+1,source.ports.size()):
				var results := []
				var finished := 0
				for index in samples:
					var run := Voyage.new(source)
					run.rng.seed = index+51
					run.start()
					run.credits = funds
					run.port = a
					run.stock_visit()
					for step in LEGS:
						if not pilot(run,b if step%2==0 else a):
							break
						visits[run.ports[run.port].id] += 1
					finished += int(run.completed==LEGS)
					var refill := (run.tank_capacity()-run.fuel)*run.fuel_price()
					results.append(run.credits+run.sellable_value()-refill-funds)
				results.sort()
				var median: int = results[floori(samples/2.0)]
				routes.append([median,source.ports[a].id,source.ports[b].id,finished])
		routes.sort_custom(func(a,b): return a[0]>b[0])
		print("Starting credits ",funds," • ",samples," seeds • ",LEGS," legs. Completed arrivals ",visits)
		print("Median change, route, completions")
		for route in routes:
			print(route)
	quit()
