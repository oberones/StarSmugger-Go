extends SceneTree

const Voyage = preload("res://scripts/voyage.gd")

# Compare repeated circuits. Keep cash for a refill, value leftovers at zero.
func _initialize():
	var source := Voyage.new()
	for style in ["legal","opportunist","smuggler"]:
		var gains := []
		var reserves := []
		var recovery := []
		var milestones := {int(source.upgrades.scanner.price):[],int(source.upgrades.extension.price):[],int(source.ships.courier.price):[],int(source.ships.freighter.price):[]}
		var completed := 0
		for seed_index in 100:
			var run := Voyage.new(source)
			run.rng.seed = 51+seed_index
			run.start()
			var origin := 3 if style=="legal" else (1 if style=="opportunist" else 2)
			var target := 4 if style!="opportunist" else 6
			run.port = origin
			run.stock_visit()
			var peak := run.credits
			var below := 0
			var achieved := []
			var profitable := 0
			for circuit in 40:
				var before := run.credits
				for to in [target,origin]:
					var id: String = {3:"alloy",1:"synthspice",6:"neural_implants",2:"medigel",4:"neurodust"}[run.port]
					if style=="opportunist":
						id = ""
						var best := 0
						for candidate in run.profiles[run.ports[to].id].buyers:
							var expected := int(run.items[candidate].base*(1.0+run.markup(candidate,run.ports[to].zone)))
							var upside := expected-run.price(candidate)
							if run.trade_limit(candidate,true)>0 and upside>best:
								id = candidate
								best = upside
					if style=="smuggler" and to==4:
						id = ""
					var qty := mini(run.trade_limit(id,true),5 if style=="smuggler" else 10)
					while qty>0 and run.quote(id,qty,true).balance<38:
						qty -= 1
					if qty:
						run.trade(id,qty,true)
					var trip = run.prepare_trip(to)
					if trip==null:
						break
					if trip.offer.has("exposed"):
						trip.resolve_customs("bribe" if trip.credits>=20 else "surrender")
					else:
						trip.resolve(false)
					if not run.commit_trip(trip):
						quit(1)
						return
					for good in run.cargo.keys():
						var count := run.trade_limit(good,false)
						if count:
							run.trade(good,count,false)
						if style=="smuggler" and to==2 and good=="neurodust" and run.broker_limit(good)>0:
							run.sell_illicit(run.broker_quote(good,run.broker_limit(good)))
					run.refuel(run.refuel_limit())
				if run.port!=origin or run.completed!=2*(circuit+1):
					break
				completed += 1
				reserves.append(run.credits)
				if run.credits>before:
					gains.append(run.credits-before)
					profitable += 1
				for cost in milestones:
					if cost not in achieved and run.credits>=500+cost:
						milestones[cost].append(profitable)
						achieved.append(cost)
				if run.credits<peak:
					below += 1
				else:
					if below:
						recovery.append(below)
					peak = run.credits
					below = 0
		print(style," circuits ",completed," profitable ",gains.size()," median gain ",median(gains),
			" median cash ",median(reserves)," recovered dips ",recovery.size()," median circuits ",median(recovery))
		for cost in milestones:
			print(cost," CR reached by ",milestones[cost].size(),"/100 median profitable circuits ",median(milestones[cost]))
	compare_hulls(source)
	quit()

func median(values: Array) -> int:
	values.sort()
	return 0 if values.is_empty() else values[floori(values.size()*0.5)]

# Compare operating margin on the same seeded markets, ignoring capital cost.
# Quote only executable orders, then settle against the actual arrival bids.
func compare_hulls(source: Voyage):
	for route in [[4,3],[1,6],[2,8]]:
		for model in ["starter","courier","freighter"]:
			var margins := []
			var loads := []
			for index in 100:
				var run := Voyage.new(source)
				run.rng.seed = 51+index
				run.start()
				run.port = route[0]
				run.stock_visit()
				run.credits = 30000
				if model!="starter":
					run.outfit(run.yard_quote(model))
				run.credits = 10000
				var dest: int = route[1]
				run.buy_report(dest)
				var rows: Dictionary = run.observed(dest).rows
				var bids := []
				for id in run.stock:
					if not rows.has(id) or run.law(dest,id,"import")!="legal":
						continue
					var margin := run.unit_price(rows[id],false)-run.price(id)
					if margin>0:
						bids.append([margin,id])
				bids.sort()
				bids.reverse()
				for bid in bids:
					var id: String = bid[1]
					var qty := mini(run.trade_limit(id,true),rows[id].wanted)
					while qty>0 and run.unit_price(rows[id],false,qty-1)<=run.unit_price(run.depth(id),true,qty-1):
						qty -= 1
					if qty:
						run.trade(id,qty,true)
				loads.append(run.cargo_load())
				var trip = run.prepare_trip(dest)
				trip.resolve(false)
				run.commit_trip(trip)
				for id in run.cargo.keys():
					run.trade(id,run.trade_limit(id,false),false)
				margins.append(run.credits-10000-(run.tank_capacity()-run.fuel)*run.fuel_price())
			print(route," ",model," median load ",median(loads)," median net ",median(margins),
				" mean ",float(margins.reduce(func(a,b): return a+b,0))/margins.size())
