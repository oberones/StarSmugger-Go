extends SceneTree

const Voyage = preload("res://scripts/voyage.gd")

# Compare first-flight policies on identical markets. No UI draws or retries.
func _initialize():
	var source := Voyage.new()
	var args := OS.get_cmdline_user_args()
	var count := 1000 if args.is_empty() else maxi(1, args[0].to_int())
	for policy in ["max", "38", "53", "100", "mixed", "empty"]:
		var blocked := 0
		var stranded := 0
		var buyers := 0
		for index in count:
			var run := Voyage.new(source)
			run.rng.seed = 51 + index
			run.start()
			var goods := run.stock.filter(func(id): return run.items[id].rarity == 0)
			goods.sort_custom(func(a,b): return run.price(a) < run.price(b))
			var budget: int = run.credits - policy.to_int()
			if policy == "mixed":
				budget = floori((run.credits - 53) / 4.0)
			if policy != "empty":
				for id in goods:
					var qty := run.trade_limit(id,true)
					while qty>0 and run.quote(id,qty,true).total>budget:
						qty -= 1
					if qty > 0:
						run.trade(id,qty,true)
					if policy != "mixed":
						break
			var trip = run.prepare_trip(7)
			if trip == null:
				blocked += 1
				continue
			trip.resolve(false)
			run.commit_trip(trip)
			stranded += int(run.stranded())
			buyers += int(run.sellable_value() > 0)
		print("%s starts=%d cannot reach Pluto=%d stranded=%d buyer=%d" % [policy,count,blocked,stranded,buyers])
	quit()
