extends SceneTree

const Voyage = preload("res://scripts/voyage.gd")

# One unit from a permanent export to a regular buyer or broker.
# Pay actual fees and replacement fuel. Unsold units have zero cash value.
func _initialize():
	var source := Voyage.new()
	var args := OS.get_cmdline_user_args()
	var samples := 1000 if args.is_empty() else maxi(1,args[0].to_int())
	for policy in ["legal","permit","surrender","forge","bribe"]:
		var results := []
		var seizures := 0
		var stranded := 0
		var inspections := 0
		for index in samples:
			var run := Voyage.new(source)
			run.rng.seed = 51+index
			run.start()
			run.port = 6 if policy=="permit" else 4
			run.stock_visit()
			var dest := 3 if policy=="legal" else 2
			var id := "neural_implants" if policy=="permit" else "neurodust"
			if not run.trade(id,1,true):
				quit(1)
				return
			var trip = run.prepare_trip(dest,policy=="permit")
			if trip.news=="Customs Shake-Down":
				inspections += 1
			if trip.offer.has("exposed"):
				trip.resolve_customs("declare" if policy=="permit" else policy)
				seizures += int(trip.cargo.is_empty())
			else:
				trip.resolve(false)
			if not run.commit_trip(trip):
				quit(1)
				return
			if run.cargo.has(id):
				if policy in ["legal","permit"]:
					run.trade(id,1,false)
				else:
					run.sell_illicit(run.broker_quote(id,1))
			stranded += int(run.stranded())
			results.append(run.credits-500-(run.tank_capacity()-run.fuel)*run.fuel_price())
		results.sort()
		print("%s n=%d mean=%.1f p10=%d median=%d inspections=%d seized=%d stranded=%d" % [
			policy,samples,float(results.reduce(func(a,b): return a+b,0))/samples,
			results[floori(samples*0.1)],results[floori(samples*0.5)],inspections,seizures,stranded])
	quit()
