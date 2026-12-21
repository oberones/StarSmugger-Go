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
		check(run.arrive((run.port+1)%run.ports.size()),"committed jump")
		check(run.jumps==(i+1)%4,"market refresh counter")
		if i==3:
			check(run.prices!=previous,"fourth jump refreshes all quotes")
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

