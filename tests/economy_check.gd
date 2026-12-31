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
			check(run.fuel_cost(to) == (0 if from==to else [15,17,38][d]),"fuel %d to %d" % [from,to])
			check(run.duration(to) == [3.0,7.5,12.0][d],"duration %d to %d" % [from,to])
	run.port = 0
	run.stock_visit()
	var common := "alloy"
	# Isolate hold limits from price bands and normal market limits.
	run.markets.mercury.depth[common] = {"supply":80,"available":80,"demand":160,"wanted":160}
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
		run.effects.clear()
		run.markets.mercury.expiry.clear()
		run.event(event)
		run.resolve(false)
		check(run.news==event and not run.report.is_empty(),event+" message")
		match event:
			"Lost Cargo":
				check(run.cargo.is_empty(),"lost cargo debit")
			"Merchant Strike":
				for id in run.stock:
					check(run.base_quote("mercury",id)==2*before[id],"strike price")
			"Market Glut":
				var changed := 0
				for id in run.stock:
					if run.base_quote("mercury",id)!=before[id]:
						changed += 1
						check(run.base_quote("mercury",id)==maxi(1,floori(before[id]/2.0)),"glut price")
				check(changed==1,"glut affects one item")
			_:
				var paid := 10000-run.credits
				check(paid>=floori(10000*float(run.rules[event+" wealth minimum"])) and paid<=ceili(10000*float(run.rules[event+" wealth maximum"])),event+" scaled debit")
	run.credits = 10
	run.fuel = 0
	run.cargo = {common:1}
	run.prices[run.ports[0].id][common] = 5
	check(not run.stranded(),"cash plus a five-credit cargo unit buys passage")
	run.cargo.clear()
	check(run.stranded(),"empty hold and ten credits is stranded")
	run.credits = 100000
	run.fuel = run.tank_capacity()
	run.jumps = 0
	for i in 4:
		var previous: Dictionary = run.prices.duplicate(true)
		var trip = run.prepare_trip((run.port+1)%run.ports.size())
		trip.resolve(false)
		check(run.commit_trip(trip),"committed jump")
		check(run.jumps==(i+1)%4,"market refresh counter")
		if i==3:
			check(run.prices!=previous,"fourth jump rotates scheduled quotes")
	encounter_checks()
	trading_checks()
	market_checks()
	customs_checks()
	ship_checks()
	var args := OS.get_cmdline_user_args()
	if args.size()==1:
		save_checks(run,args[0])
		progress_checks(args[0])
		customs_save_checks(args[0])
		ship_save_checks(args[0])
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

func trading_checks():
	var run := Voyage.new()
	run.rng.seed = 51
	run.start()
	var id: String = run.profiles[run.ports[run.port].id].exports[0]
	var quotes: Dictionary = run.prices[run.ports[run.port].id]
	quotes[id] = 30
	run.credits = 218
	check(run.fuel==100 and not run.refuel(1),"new tank full")
	run.fuel = 37
	check(run.prepare_trip(7)==null and run.credits==218,"cash cannot bypass fuel requirement")
	check(run.refuel(1) and run.fuel==38 and run.credits==217,"buy exact shortfall")
	var order := run.quote(id,3,true)
	quotes[id] = 31
	check(not run.trade(id,3,true,order),"stale purchase declined")
	quotes[id] = 30
	check(run.trade(id,3,true),"first purchase")
	quotes[id] = 45
	check(not run.trade(id,6,true,order),"refuse stale preview")
	check(run.trade(id,2,true) and run.lots[id].cost==180,"combine different purchase prices")
	quotes[id] = 50
	check(run.quote(id,2,false).margin=="Margin +28 CR","sale preview includes allocated cost")
	check(run.trade(id,2,false) and run.stats.margin==28 and run.lots[id].cost==108,"partial sale conserves cost")
	run.event("Lost Cargo")
	check(run.stats.lost==1 and run.lots[id].cost==72,"loss reduces basis")
	run.trade(id,2,false)
	check(run.lots.is_empty() and run.stats.margin==56,"final sale removes lot")
	run.cargo[id] = 2
	run.trade(id,1,true)
	check(run.margin_text(id,2)=="Margin unknown","unknown basis never fabricates profit")
	run.trade(id,2,false)
	check(run.unknown_units(id)==0 and run.lots[id].cost==50,"older unknown units leave first")
	quotes[id] = 17
	check(run.price_effect(id).is_empty(),"low ordinary price has no event")
	run.event("Merchant Strike")
	check(run.price_effect(id)=="Merchant Strike" and run.price(id)==34,"actual event tracked independently of ratio")
	run.jumps = 3
	run.rules["arrival event chance"] = 0.0
	var trip = run.prepare_trip(7)
	check(trip.effects==run.effects and trip.markets!=run.markets,"staged rotation preserves unexpired badges")
	check(run.commit_trip(trip) and run.completed==1 and run.fuel==0 and run.stats.fuel_spent==1,"exact fuel used once")
	for i in 55:
		run.log_entry(str(i))
	check(run.history.size()==50 and run.history.back().ends_with(" 5"),"recent history capped")
	run.rules["same zone fuel"] = 20
	check(run.cheapest(run.port)==17,"cheapest legal departure follows current fuel costs")

	run.credits = 0
	run.fuel = 17
	run.cargo.clear()
	check(not run.stranded() and run.prepare_trip(4)!=null,"enough fuel even without cash")
	run.fuel = 16
	check(run.stranded() and not run.refuel(1),"cannot purchase with empty wallet")
	run.rules["fuel price"] = 2
	run.credits = 1
	check(run.stranded() and run.refuel_limit()==0,"price applies to shortfall")
	run.credits = 2
	check(not run.stranded() and run.refuel_limit()==1 and run.refuel(1) and run.credits==0,"last credits recover the voyage")

func progress_checks(folder: String):
	var run := Voyage.new()
	run.rng.seed = 73
	run.start()
	run.save_path = folder.path_join("progress-%d.json" % OS.get_process_id())
	var id: String = run.stock[0]
	run.cargo[id] = 1
	run.credits = 100000
	run.jumps = 3
	var old := {"version":1,"port":run.port,"cargo":run.cargo,"credits":run.credits,"jumps":3,
		"capacity":30,"stock":run.stock,"prices":run.prices,"news":"","report":"","screen":"travel"}
	var file := FileAccess.open(run.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(run.restore()=="travel" and run.imported and run.unknown_units(id)==1,"v1 migration retains unknown cargo")
	run.trade(id,2,true)
	run.fuel = 73
	run.event("Market Glut")
	check(run.save("travel") and FileAccess.get_file_as_string(run.save_path+".v1")==JSON.stringify(old),"v1 backup preserved")
	var clone := Voyage.new()
	clone.save_path = run.save_path
	check(clone.restore()=="travel" and clone.lots==run.lots and clone.history==run.history
		and clone.stats==run.stats and clone.effects==run.effects and clone.fuel==run.fuel,"v4 progress round trip")
	var a = run.prepare_trip(7)
	var b = clone.prepare_trip(7)
	check(a.prices==b.prices and a.stock==b.stock and a.offer==b.offer and a.rng.state==b.rng.state,"fourth jump deterministic after restore")
	var bad = JSON.parse_string(FileAccess.get_file_as_string(run.save_path))
	bad.fuel = 101
	check(clone.restore_data(bad)=="" and clone.fuel==73,"reject invalid tank")
	bad.fuel = 73
	bad.markets.mercury.depth.alloy.available = -1
	check(clone.restore_data(bad)=="" and clone.markets==run.markets,"invalid supply cannot replace a live market")
	bad.version = 3
	bad.effects = {}
	bad.cargo[id] = 30
	check(clone.restore_data(bad.duplicate(true))=="travel" and clone.fuel==73
		and clone.sellable_value()==30*run.prices[run.ports[run.port].id][id],"v3 keeps fuel and original liquidation value")
	var restored = clone.prepare_trip(7)
	check(restored.markets[run.ports[run.port].id].depth[id].demand < 60,"imported demand guarantee ends on departure")
	bad.cargo[id] = 3
	bad.version = 2
	bad.erase("fuel")
	bad.stats.fares = 34
	bad.stats.erase("fuel_spent")
	check(clone.restore_data(bad.duplicate(true))=="travel" and clone.fuel==100 and clone.stats.fuel_spent==34,"v2 migration preserves travel spending")
	bad.lots[id].units = 4
	check(clone.restore_data(bad)=="" and clone.lots[id].units==2,"reject inconsistent basis without mutating live run")
	DirAccess.remove_absolute(run.save_path)
	DirAccess.remove_absolute(run.save_path+".v1")

func market_checks():
	var run := Voyage.new()
	run.rng.seed = 51
	run.start()
	var outlets := {}
	for place in run.ports:
		var profile: Dictionary = run.profiles[place.id]
		for id in profile.exports:
			check(run.items[id].rarity==place.zone and id in run.markets[place.id].offers,"permanent export "+id)
		for id in profile.buyers:
			if run.items[id].rarity != place.zone:
				outlets[id] = true
	for id in run.items:
		check(outlets.has(id),"regular nonlocal buyer for "+id)
	run.port = 0
	run.stock_visit()
	run.rules["arrival event chance"] = 0.0
	run.credits = 10000
	run.prices.mercury.alloy = 100
	var row := {"supply":10,"available":10,"demand":10,"wanted":10}
	run.markets.mercury.depth.alloy = row
	var preview := run.quote("alloy",10,true)
	check(preview.total==1080 and preview.bands=="5×100 + 3×110 + 2×125","bulk purchase preview")
	run.credits = 1079
	check(run.trade_limit("alloy",true)==9,"credit limit includes final premium")
	run.credits = 10000
	check(run.trade("alloy",6,true) and run.trade("alloy",4,true) and run.credits==8920,"split orders pay same total")
	check(not run.trade("alloy",1,true) and run.sellable_value()==920,"stock exhausted and tiered liquidation")
	var local := run.observed(0)
	check(run.cargo_bid(local,0,"alloy")==920 and run.cargo_estimate(local,0)==run.sellable_value(),
		"board breakdown and executable bulk sale agree")
	check(run.quote("alloy",10,false).total==920 and run.trade("alloy",10,false)
		and run.credits==9840 and row.wanted==0,"bulk resale loses spread and exhausts bid")
	run.cargo.alloy = 1
	check(run.trade_limit("alloy",false)==0 and run.sellable_value()==0,"no double counting spent bids")
	check(run.cargo_bid(local,0,"alloy")==100 and run.cargo_bid(run.observed(0),0,"alloy")==0,
		"itemized estimates use the selected snapshot and current hold")
	run.cargo.clear()
	var state := run.market_rng.state
	var offers := run.stock.duplicate()
	run.stock_visit()
	check(state==run.market_rng.state and offers==run.stock and row.available==0,"no menu restock")
	var stage = run.prepare_trip(5)
	check(stage.markets.mercury.depth.alloy.available==3 and row.available==0
		and stage.markets.mercury.depth.alloy.wanted==3,"quarter recovery is staged")
	var cash := run.credits
	check(run.observed(5).is_empty() and run.buy_report(5) and not run.buy_report(5)
		and run.credits==cash-10 and run.market_rng.state==state,"one live report, no random draw")
	check(not run.commit_trip(stage),"purchase invalidates old flight")
	var snapshot := run.observed(5).duplicate(true)
	run.commit_trip(run.prepare_trip(4))
	check(run.completed==1 and run.observed(5)==snapshot and run.observed(5).time==0,"report ages without leaking live data")
	check(run.markets.mercury.rotation==4 and run.markets.mars.rotation==5,"staggered clocks")
	run.credits = 20
	run.fuel = 0
	check(not run.buy_report(0),"reports protect minimum refuelling cash")
	run.credits = 0
	run.cargo.clear()
	check(run.stranded(),"unrecoverable with empty hold")
	run.markets.ceres.depth.alloy.wanted = 0
	run.cargo.alloy = 4
	var rescue := run.emergency_offer()
	check(not run.stranded() and rescue.units.alloy==3 and rescue.total==18,"minimum surplus units for rescue")
	check(run.accept_emergency(rescue) and not run.accept_emergency(rescue)
		and run.refuel(15) and run.cargo.alloy==1,"single confirmed rescue funds fuel")
	run.start()
	run.port = 0
	run.stock_visit()
	run.bulletin = {"index":0,"begins":1,"ends":5}
	var original := run.base_quote("mercury","plasteel_scraps")
	check(run.trade("plasteel_scraps",6,true),"Mercury exports affordable")
	var initial := run.credits
	run.commit_trip(run.prepare_trip(5))
	check(run.affected("europa","medigel") and run.depth("medigel").wanted>0,"epidemic creates new orders")
	check(run.trade("plasteel_scraps",6,false) and run.credits>initial+6*original,"Europa buys Mercury cargo")
	check(run.trade("biofoam",1,true),"Europa return cargo")
	run.commit_trip(run.prepare_trip(0))
	check(run.trade("biofoam",1,false) and run.fuel==66,"Mercury return sale with two fuel debits")
	run.event("Merchant Strike")
	run.event("Merchant Strike")
	check(run.base_quote("mercury","alloy")==2*run.prices.mercury.alloy,"repeated strikes cannot stack")
	for dest in [1,2,0]:
		run.commit_trip(run.prepare_trip(dest))
	check(run.effects.is_empty() and run.base_quote("mercury","alloy")==run.prices.mercury.alloy
		and run.bulletin.index!=0 and run.bulletin.begins==6,"strike expiry and next forecast")
	run.start()
	run.port = 7
	run.stock_visit()
	run.credits = 30000
	run.rules["arrival event chance"] = 0.0
	check(run.trade_limit("aetherium_core",true)==1 and run.trade("aetherium_core",1,true),"one core per rotation")
	run.markets.pluto.rotation = 2
	run.commit_trip(run.prepare_trip(8))
	check(run.markets.pluto.depth.aetherium_core.available==0,"core stays depleted between rotations")
	run.commit_trip(run.prepare_trip(7))
	check(run.trade_limit("aetherium_core",true)==1,"core returns on port rotation")
	run.start()
	run.port = 0
	run.stock_visit()
	run.bulletin = {"index":1,"begins":1,"ends":4}
	run.commit_trip(run.prepare_trip(1))
	var supply: Dictionary = run.markets.mercury.depth.alloy
	check(supply.available==ceili(supply.supply/2.0) and run.base_quote("mercury","alloy")>run.prices.mercury.alloy,
		"shutdown reduces output and raises local prices")
	run.commit_trip(run.prepare_trip(0))
	run.event("Merchant Strike")
	check(run.base_quote("mercury","alloy")==floori(2.5*run.prices.mercury.alloy),"stacked premiums capped")
	run.start()
	run.port = 0
	run.stock_visit()
	run.fuel = 0
	run.credits = 0
	run.prices.mercury.alloy = 10
	run.cargo = {"alloy":2}
	run.markets.mercury.depth.alloy = {"supply":20,"available":20,"wanted":1,"demand":1}
	check(run.stranded() and run.emergency_offer().is_empty(),"single remaining ordinary bid cannot count twice")
	run.credits = 3
	var mixed := run.emergency_offer()
	check(mixed.units.alloy==1 and mixed.total==2 and run.accept_emergency(mixed)
		and run.trade("alloy",1,false) and run.refuel(15),"ordinary bid plus emergency surplus funds exact top-up")

func customs_checks():
	var run := Voyage.new()
	run.rng.seed = 825
	run.start()
	var invalid := run.laws.duplicate(true)
	invalid.ports.luna.unknown = {}
	check(not run.valid_laws(invalid),"reject unknown commodity law")
	invalid = run.laws.duplicate(true)
	invalid.ports.unknown = {}
	check(not run.valid_laws(invalid),"reject unknown port")
	check(run.law(1,"quantum_seeds","import")=="restricted" and run.law(0,"quantum_seeds","import")=="legal","port overrides zone")
	run.port = 4
	run.stock_visit()
	check(is_equal_approx(run.crossing(2).probability,30.0/7.0),"baseline per-flight odds")
	run.cargo = {"neurodust":3,"neural_implants":1}
	run.grace = {"neurodust":1}
	run.lots = {"neurodust":{"units":2,"cost":305}}
	run.heat = 100
	var plan := run.crossing(2,true)
	check(plan.exposed=={"neurodust":2} and plan.probability>20 and plan.fee==25,"maximum heat and partial coverage")
	run.rules["arrival event chance"] = 0.0
	var trip = run.prepare_trip(2,true)
	trip.event("Customs Shake-Down")
	check(not run.commit_trip(trip) and run.credits==500 and run.fuel==100,"unresolved choice cannot dock")
	check(trip.resolve_customs("surrender") and not trip.resolve_customs("surrender")
		and trip.cargo.neurodust==1 and trip.lots.is_empty(),"seize only exposed new units with basis")
	check(run.commit_trip(trip) and not run.commit_trip(trip) and run.credits==475 and run.fuel==83
		and run.stats.lost==2 and run.grace.is_empty(),"settle permit and seizure once")
	check(run.trade_limit("neural_implants",false)==1 and run.trade_limit("neurodust",false)==0,"permit allows local sale only")
	var onward = run.prepare_trip(4)
	check(onward.clearance.is_empty() and onward.crossing(2).exposed.has("neural_implants"),"expired permit cannot cover return")
	run.credits = 0
	run.fuel = 0
	run.cargo = {"neurodust":7}
	run.clearance = {}
	check(run.sellable_value()==0 and run.emergency_offer().is_empty() and not run.stranded(),"black market rescue distinct from legal salvage")
	var order := run.broker_quote("neurodust",5)
	check(order.fee==floori(order.unit*0.1)*5 and order.balance==run.credits+order.net
		and order.net==order.unit*5-order.fee and order.rate==145,"broker quote rounds commission per unit")
	check(order.heat==100 and order.reputation==maxi(-100,run.reputation-10),"preview clamps broker penalties")
	check(run.sell_illicit(order) and not run.sell_illicit(order) and run.broker_limit("neurodust")==0
		and run.credits==order.net and run.heat==100 and run.refuel(17),"finite demand, fee, heat cap and refill")
	check(run.commit_trip(run.prepare_trip(4)) and run.broker_used.luna.neurodust==4 and run.heat==95,"one broker unit recovered and heat cooled")
	run.fuel = 100
	run.credits = 0
	trip = run.prepare_trip(2)
	trip.event("Customs Shake-Down")
	check(not trip.resolve_customs("bribe") and trip.resolve_customs("surrender") and trip.cargo.is_empty(),"physical seizure with zero cash")
	run.credits = 120
	run.heat = 0
	for action in ["bribe","forge"]:
		var outcomes := {}
		for seed_value in range(1,40):
			trip = run.prepare_trip(2)
			trip.event("Customs Shake-Down")
			trip.rng.seed = seed_value
			trip.resolve_customs(action)
			var failed: bool = trip.cargo.is_empty()
			outcomes[failed] = true
			check(trip.credits==(0 if failed else (100 if action=="bribe" else 120))
				and trip.heat==(15 if failed else 0) and trip.stats.fees==120-trip.credits+run.stats.fees,action+" capped loss and heat")
			if outcomes.size()==2:
				break
		check(outcomes.size()==2,action+" success and failure")
	run.port = 7
	run.stock_visit()
	run.cargo = {"temporal_relics":1}
	check(run.crossing(4).restricted and not run.crossing(4,true).exposed.size(),"Pluto export control")
	trip = run.prepare_trip(4,true)
	trip.event("Customs Shake-Down")
	check(trip.resolve_customs("declare") and trip.credits==95 and not trip.crossing(7).restricted,"show documents, return import unrestricted")
	run.port = 0
	run.stock_visit()
	run.credits = 500
	run.cargo = {}
	check(run.trade("plasteel_scraps",2,true) and run.commit_trip(run.prepare_trip(5))
		and run.trade("plasteel_scraps",2,false) and run.trade("biofoam",1,true)
		and run.commit_trip(run.prepare_trip(0)) and run.trade("biofoam",1,false)
		and run.refuel(34) and run.heat==0,"legal circuit and fuel replacement")

func customs_save_checks(folder: String):
	var run := Voyage.new()
	run.rng.seed = 321
	run.start()
	run.port = 4
	run.stock_visit()
	run.trade("neurodust",1,true)
	run.save_path = folder.path_join("customs-%d.json" % OS.get_process_id())
	run.save("travel")
	var old = JSON.parse_string(FileAccess.get_file_as_string(run.save_path))
	old.version = 4
	for field in ["heat","reputation","grace","clearance","broker_used"]:
		old.erase(field)
	var file := FileAccess.open(run.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(run.restore()=="travel" and run.grace=={"neurodust":1} and run.heat==0,"v4 one passage declaration")
	check(run.trade("neurodust",1,true) and run.save("travel") and run.restore()=="travel"
		and run.crossing(2).exposed=={"neurodust":1} and FileAccess.file_exists(run.save_path+".v4"),"backup and no extension on purchase or reload")
	var bad = JSON.parse_string(FileAccess.get_file_as_string(run.save_path))
	bad.grace.neurodust = 3
	check(run.restore_data(bad)=="" and run.grace.neurodust==1,"reject invalid protection")
	var a = run.prepare_trip(2)
	run.restore()
	var b = run.prepare_trip(2)
	check(a.offer==b.offer and a.news==b.news and a.markets==b.markets and a.rng.state==b.rng.state,"preflight replay")
	check(run.trade("neurodust",1,false) and run.grace.is_empty(),"sale consumes protection first")
	DirAccess.remove_absolute(run.save_path)
	DirAccess.remove_absolute(run.save_path+".v4")

func ship_checks():
	var run := Voyage.new()
	run.rng.seed = 951
	run.start()
	run.rules["arrival event chance"] = 0.0
	run.port = 4
	run.stock_visit()
	run.credits = 10000
	run.heat = 40
	var invalid := run.upgrades.duplicate(true)
	invalid.drive.effect = 101
	check(not run.valid_equipment(run.ships,invalid),"reject unbounded drive modifier")
	invalid = run.upgrades.duplicate(true)
	invalid.crew.hulls.append("unknown")
	check(not run.valid_equipment(run.ships,invalid),"reject unsupported hull reference")
	var order := run.yard_quote("extension")
	var staged = run.prepare_trip(2)
	check(run.outfit(order) and not run.outfit(order) and not run.commit_trip(staged),"atomic equipment purchase and stale flight rejection")
	run.cargo = {"alloy":31}
	check(run.capacity==40 and not run.outfit(run.yard_quote("extension")),"no removal while over base capacity")
	run.cargo.alloy = 20
	check(not run.outfit(run.yard_quote("courier")),"courier rejects extension even with cargo space")
	check(run.outfit(run.yard_quote("extension")) and run.credits==9100,"resale below purchase price")
	check(run.outfit(run.yard_quote("courier")) and run.capacity==20 and run.heat==40 and run.cargo_load()==20,"exactly full courier retains cargo and heat")
	check(run.fuel_cost(2)==12 and run.cheapest(4)==11,"courier operating fuel")
	check(run.outfit(run.yard_quote("drive")) and run.fuel_cost(2)==10,"drive rounds combined burn once")
	run.fuel = 0
	check(run.minimum_refill_cost()==9 and run.refuel(10) and run.commit_trip(run.prepare_trip(2))
		and run.fuel==0 and run.completed==1,"reserve and actual fuel debit use same hull")
	check(run.outfit(run.yard_quote("starter")) and run.capacity==30 and "drive" in run.modules,"return to starter retains modules")
	run.credits = 900
	check(not run.outfit(run.yard_quote("scanner")),"protect minimum refill reserve")
	run.credits = 20000
	check(run.outfit(run.yard_quote("scanner")) and not run.outfit(run.yard_quote("crew")),"starter slots bounded")
	run.credits = 0
	check(not run.stranded() and run.can_sell_equipment(),"allow selling equipment to recover fuel")
	var state := run.market_rng.state
	check(run.buy_report(5) and not run.buy_report(5) and run.credits==0 and state==run.market_rng.state,"free scanner at empty tank, no reroll")
	run.credits = 20000
	check(run.outfit(run.yard_quote("freighter")) and run.capacity==55 and run.fuel_cost(7)==42,"freighter drive before overhead")
	check(run.outfit(run.yard_quote("defense")) and run.outfit(run.yard_quote("crew")),"four freighter slots")
	run.event("Pirate Ambush")
	check(run.offer.wins==3 and run.offer.total==4,"evasion preview and roll use improved odds")
	run.event("Crew Mutiny")
	check(run.offer.wins==7 and run.offer.total==8,"crew negotiation odds")
	run.start()
	run.port = 6
	run.stock_visit()
	run.credits = 10000
	run.heat = 32
	run.outfit(run.yard_quote("licence"))
	run.outfit(run.yard_quote("hidden"))
	run.cargo = {"neural_implants":2,"neurodust":5,"quantum_seeds":1}
	check(run.assign_hidden("neurodust",1) and run.assign_hidden("neurodust",1)
		and run.assign_hidden("neurodust",1) and run.assign_hidden("neurodust",1)
		and not run.assign_hidden("quantum_seeds",1),"four assigned units across entire hold")
	check(not run.outfit(run.yard_quote("hidden")),"must clear assignments before sale")
	var plan := run.crossing(2)
	check(plan.covered=={"neural_implants":2} and plan.exposed=={"neurodust":1,"quantum_seeds":1}
		and plan.hidden=={"neurodust":4} and plan.policy.units=={"neural_implants":2},"licence, concealment and insurance separate")
	check(run.crossing(1).exposed=={"quantum_seeds":1},"Luna licence has no effect at Venus")
	var trip = run.prepare_trip(2,true,true)
	trip.event("Customs Shake-Down")
	trip.resolve_customs("surrender")
	check(trip.claims_paid==0 and trip.cargo.neurodust==4 and trip.concealed.neurodust==4,"surrender loses exposed unit without payout")
	check(run.commit_trip(trip) and run.trade_limit("neural_implants",false)==2,"standing licence clears sale on arrival")
	run.cargo = {"neurodust":4}
	run.clearance = {}
	trip = run.prepare_trip(4)
	trip.event("Lost Cargo")
	check(trip.concealed.neurodust==3 and run.concealed.neurodust==4,"staged loss clamps assignments without touching live voyage")
	run.start()
	run.port = 0
	run.stock_visit()
	run.cargo = {"temporal_relics":1}
	run.lots = {"temporal_relics":{"units":1,"cost":100}}
	run.fuel = 15
	run.credits = 1
	plan = run.crossing(1,false,true)
	check(plan.premium==1 and plan.policy.maximum==63 and run.claim_value(3000)==500,"deductible, premium and payout cap")
	trip = run.prepare_trip(1,false,true)
	check(trip.credits==0 and run.credits==1 and trip.fuel==0,"insured flight staged at exact funds")
	trip.event("Lost Cargo")
	trip.pay_claim("temporal_relics")
	check(run.commit_trip(trip) and not run.commit_trip(trip) and run.credits==63 and not run.stranded()
		and run.claims_paid==63 and run.last_claim==1,"one claim before recovery, duplicate attempts rejected")
	run.cargo = {"temporal_relics":1}
	run.fuel = 100
	check(run.crossing(0).policy.basis==floori(run.items.temporal_relics.base*0.2),"historical units conservatively valued")
	trip = run.prepare_trip(0)
	trip.event("Lost Cargo")
	check(trip.credits==63 and trip.claims_paid==63,"insurance expires after one flight")
	for seed_value in range(1,50):
		trip = run.prepare_trip(0,false,true)
		trip.rng.seed = seed_value
		trip.event("Pirate Ambush")
		trip.resolve(true)
		if trip.cargo.is_empty():
			break
	check(trip.cargo.is_empty() and trip.claims_paid>63 and trip.last_claim==2,"failed pirate escape pays on actual cargo loss")

func ship_save_checks(folder: String):
	var run := Voyage.new()
	run.rng.seed = 917
	run.start()
	run.save_path = folder.path_join("ship-%d.json" % OS.get_process_id())
	run.save("port")
	var old = JSON.parse_string(FileAccess.get_file_as_string(run.save_path))
	old.version = 5
	old.capacity = 68
	old.heat = 62
	old.credits = 10000
	old.cargo = {"neurodust":3}
	var file := FileAccess.open(run.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(run.restore()=="port" and run.starter_capacity==68 and run.heat==62 and run.modules.is_empty(),"preserve oversized v5 hold and heat")
	check(run.outfit(run.yard_quote("hidden")) and run.assign_hidden("neurodust",1) and run.save("port")
		and FileAccess.file_exists(run.save_path+".v5") and run.restore()=="port" and run.concealed=={"neurodust":1},"v5 backup and assignment reload")
	var bad = JSON.parse_string(FileAccess.get_file_as_string(run.save_path))
	bad.modules.append("hidden")
	check(run.restore_data(bad)=="" and run.modules==["hidden"],"reject duplicate modules without mutation")
	bad.modules = ["hidden"]
	bad.concealed.neurodust = 4
	check(run.restore_data(bad)=="" and run.capacity==68,"reject phantom hidden units")
	var original := run.save_path
	run.rules["arrival event chance"] = 0.0
	run.cargo = {"neurodust":1}
	run.lots = {"neurodust":{"units":1,"cost":150}}
	run.port = 4
	run.stock_visit()
	run.concealed = {}
	var trip = run.prepare_trip(3,false,true)
	trip.event("Lost Cargo")
	check(run.commit_trip(trip) and run.save("port") and run.restore()=="port" and run.last_claim==1
		and run.claims_paid==98 and run.premiums_paid==2 and not run.commit_trip(trip),"settled claim survives reload without replay")
	run.save_path = original+"/unwritable"
	check(not run.save("port") and run.heat==57 and run.claims_paid==98 and run.modules==["hidden"],"failed save retains ship and claim")
	DirAccess.remove_absolute(original)
	DirAccess.remove_absolute(original+".v5")
