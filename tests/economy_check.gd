extends SceneTree

const Voyage = preload("res://scripts/voyage.gd")
var failures := []
var checks := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures.append(label)
		printerr(label)

func _initialize():
	var run := Voyage.new()
	run.rng.seed = 51
	run.start()
	check(run.port < 4 and run.credits == 500 and run.cargo_load() == 0, "starting conditions")
	for from in run.ports.size():
		run.port = from
		run.stock_visit()
		var local := 0
		for id in run.stock:
			local += int(run.items[id].rarity == run.ports[from].zone)
		check(local==4 and run.stock.size()==6,"%s visit assortment" % run.ports[from].id)
		for to in run.ports.size():
			var d := absi(int(run.ports[from].zone)-int(run.ports[to].zone))
			check(run.fare(to) == (0 if from==to else [15,17,38][d]),"fare %d to %d" % [from,to])
			check(run.duration(to) == [3.0,7.5,12.0][d],"duration %d to %d" % [from,to])
	run.port = 0
	run.stock_visit()
	var common: String = run.stock[0]
	var price := run.price(common)
	run.credits = price - 1
	check(run.affordable_units(common) == 0 and not run.trade(common,1,true),"one credit short")
	run.credits = 6 * price
	check(run.affordable_units(common) == 6 and run.trade_limit(common,true) == 6,"exact funds for six")
	run.cargo[common] = 27
	check(run.affordable_units(common) == 6 and run.trade_limit(common,true) == 3,"space limits the purchase independently")
	check(run.trade(common,3,true) and run.trade_limit(common,true) == 0 and run.affordable_units(common) == 3,"full hold with credits left")
	check(run.trade_limit(common,false) == 30 and run.trade(common,30,false) and run.trade_limit(common,false) == 0,"sell all then none")
	run.credits = 214000
	check(not run.trade(common,31,true) and run.cargo_load()==0,"reject a full-hold overflow")
	check(run.trade(common,30,true) and not run.trade(common,1,true),"fill exactly 30 slots")
	check(not run.trade(common,31,false) and run.trade(common,30,false) and run.cargo.is_empty(),"sell only owned units")
	for event in run.EVENTS:
		run.credits = 10000
		run.cargo = {common:1}
		var quotes: Dictionary = run.prices[run.ports[run.port].id]
		var before := quotes.duplicate()
		run.event(event)
		run.resolve(false)
		check(run.news==event and not run.report.is_empty(),event+" message")
		match event:
			"Lost Cargo":
				check(run.cargo.is_empty(),"lost cargo debit")
			"Merchant Strike":
				for id in run.stock:
					check(quotes[id]==2*before[id],"strike price")
			"Market Glut":
				var changed := 0
				for id in run.stock:
					if quotes[id]!=before[id]:
						changed += 1
						check(quotes[id]==maxi(1,floori(before[id]/2.0)),"glut price")
				check(changed==1,"glut affects one item")
			_:
				var paid := 10000-run.credits
				check(paid>=floori(10000*float(run.rules[event+" wealth minimum"])) and paid<=ceili(10000*float(run.rules[event+" wealth maximum"])),event+" scaled debit")
	run.credits = 10
	run.cargo = {common:1}
	run.prices[run.ports[0].id][common] = 5
	check(not run.stranded(),"cash plus a five-credit cargo unit buys passage")
	run.cargo.clear()
	check(run.stranded(),"empty hold and ten credits is stranded")
	run.credits = 100000
	run.jumps = 0
	for i in 4:
		var previous: Dictionary = run.prices.duplicate(true)
		var trip = run.prepare_trip((run.port+1)%run.ports.size())
		trip.resolve(false)
		check(run.commit_trip(trip),"committed jump")
		check(run.jumps==(i+1)%4,"market refresh counter")
		if i==3:
			check(run.prices!=previous,"fourth jump refreshes all quotes")
	encounter_checks()
	var args := OS.get_cmdline_user_args()
	if args.size()==1:
		save_checks(run,args[0])
	print("%d economy and persistence checks, %d failed." % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)

func save_checks(run, folder: String):
	var path := folder.path_join("legacy-check-%d.json" % OS.get_process_id())
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"CurrentPortName":"Ceres Free Port","Credits":241,"CargoLimit":30,"CargoHold":{"Medigel":2},"Prices":run.prices,"SavedState":3}))
	file.close()
	check(run.restore_legacy(path)=="travel" and run.port==4 and run.credits==241 and run.cargo=={"medigel":2},"migrate original game save")
	run.save_path = path+".godot"
	check(run.save("port") and run.restore()=="port","save migrated game")
	file = FileAccess.open(run.save_path,FileAccess.WRITE)
	file.store_string('{"version":1,"port":0}')
	file.close()
	check(run.restore()=="" and run.port==4 and run.cargo_load()==2,"reject incomplete save without losing current run")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(run.save_path)


func encounter_checks():
	var run := Voyage.new()
	run.rng.seed = 73
	run.start()
	var cases := {
		"Pirate Ambush":[1,2,0,202],
		"Engine Malfunction":[3,5,50,176],
		"Crew Mutiny":[3,4,75,176],
		"Customs Shake-Down":[1,3,0,151]}
	for title in cases:
		var expected: Array = cases[title]
		for bound in [" minimum"," maximum"]:
			run.rules[title+" base"+bound] = 101
			run.rules[title+" wealth"+bound] = 0.0
		run.credits = 500
		run.event(title)
		var offer := run.offer
		check([offer.wins,offer.total,offer.win,offer.loss]==expected,title+" odds and odd bill rounding")
		run.resolve(false)
		check(run.credits==399,title+" safe payment")
		var seen := {}
		for seed_value in 32:
			run.credits = 500
			run.event(title)
			run.rng.seed = seed_value
			run.resolve(true)
			var cost := 500-run.credits
			seen[cost] = true
			run.resolve(false)
			check(500-run.credits==cost,title+" only charged once")
		check(seen.size()==2 and seen.has(expected[2]) and seen.has(expected[3]),title+" both advertised outcomes")
		run.credits = 80
		run.event(title)
		check(run.offer.bill==80 and run.offer.loss==80 and run.offer.win<80,title+" last chance")
		run.credits = 0
		run.event(title)
		check(run.offer.is_empty() and not run.report.is_empty(),title+" identical outcomes become notice")
	run.event("Lost Cargo")
	check(run.cargo.is_empty() and "empty" in run.report,"empty hold notice")
	run.cargo = {"medigel":1}
	run.event("Pirate Ambush")
	check(run.offer.item=="medigel" and run.offer.loss==0,"cargo still at risk without cash")
	for i in 32:
		run.credits = 500
		run.cargo = {"medigel":2,run.stock[1]:1}
		run.event("Pirate Ambush")
		var id: String = run.offer.item
		var before := run.cargo.duplicate()
		run.resolve(true)
		if run.credits < 500:
			before[id] -= 1
			if before[id]==0:
				before.erase(id)
			check(run.cargo==before and run.credits==399,"pirates take the named unit and bill")
			break
	run.credits = 500
	run.jumps = 3
	run.rules["arrival event chance"] = 1.0
	var old_prices := run.prices.duplicate(true)
	var state := run.rng.state
	var trip = run.prepare_trip((run.port+1)%run.ports.size())
	check(run.credits==500 and run.jumps==3 and run.prices==old_prices and run.rng.state==state,"staging isolates fourth jump")
	check(not trip.news.is_empty() and trip.jumps==0,"staged trip includes refresh and event")
	trip.event("Engine Malfunction")
	check(not run.commit_trip(trip),"cannot dock with unresolved choice")
	trip.resolve(false)
	check(run.commit_trip(trip) and not run.commit_trip(trip),"only commit a trip once")
