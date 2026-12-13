import Cocoa
import SceneKit
import JavaScriptCore

typealias V = SCNVector3
func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255)/255, green: CGFloat((hex >> 8) & 255)/255, blue: CGFloat(hex & 255)/255, alpha: 1)
}
let teal = 0x4ae6d1, amber = 0xff994d, steel = 0x364757, dark = 0x182632, ivory = 0xd7d0af
func part(_ parent: SCNNode, _ shape: SCNGeometry, _ pos: V, _ tint: Int, glow: Bool = false) -> SCNNode {
    let n = SCNNode(geometry: shape), m = SCNMaterial()
    m.diffuse.contents = color(tint)
    m.specular.contents = NSColor.darkGray
    if glow { m.emission.contents = color(tint) }
    shape.materials = [m]; n.position = pos; parent.addChildNode(n); return n
}
@discardableResult func box(_ p: SCNNode,_ x: CGFloat,_ y: CGFloat,_ z: CGFloat,_ w: CGFloat,_ h: CGFloat,_ d: CGFloat,_ c: Int,_ glow: Bool = false) -> SCNNode {
    part(p, SCNBox(width:w,height:h,length:d,chamferRadius:min(w,h,d)*0.14),V(x,y,z),c,glow:glow)
}
@discardableResult func orb(_ p: SCNNode,_ x: CGFloat,_ y: CGFloat,_ z: CGFloat,_ w: CGFloat,_ h: CGFloat,_ d: CGFloat,_ c: Int,_ glow: Bool = false) -> SCNNode {
    let n = part(p,SCNSphere(radius:1),V(x,y,z),c,glow:glow); n.scale = V(w,h,d); return n
}
func scout() -> SCNNode {
    let p = SCNNode()
    for sign: CGFloat in [-1,1] {
        let x = sign*0.24
        box(p,x,0.18,0.09,0.38,0.36,0.64,dark)
        box(p,x,0.62,0,0.32,0.69,0.38,steel)
        box(p,x,0.73,0.19,0.30,0.31,0.14,ivory)
        box(p,x,1.10,0,0.41,0.52,0.47,0x756951)
        orb(p,sign*0.55,1.93,0,0.26,0.24,0.25,ivory)
        box(p,sign*0.56,1.63,0.11,0.28,0.49,0.34,steel)
        box(p,sign*0.55,1.47,0.30,0.29,0.29,0.43,dark)
    }
    box(p,0,1.70,0,0.89,0.78,0.56,ivory)
    box(p,0,1.38,0,0.91,0.17,0.60,0x574936)
    box(p,0,1.78,0.30,0.17,0.67,0.06,0xad5f36).eulerAngles.z = -0.43
    box(p,-0.24,1.90,0.31,0.18,0.07,0.05,teal,true)
    box(p,0,1.85,-0.34,0.62,0.76,0.35,steel)
    orb(p,0,2.35,0.02,0.40,0.43,0.38,ivory)
    box(p,0,2.37,0.34,0.66,0.17,0.16,dark)
    box(p,0,2.38,0.432,0.53,0.055,0.04,teal,true)
    box(p,0,2.18,0.32,0.34,0.19,0.13,steel)
    box(p,0.53,1.54,0.72,0.21,0.23,0.96,dark)
    box(p,0.53,1.55,1.25,0.12,0.12,0.20,steel)
    return p
}
func drone() -> SCNNode {
    let p = SCNNode()
    orb(p,0,0,0,0.68,0.48,0.57,steel)
    orb(p,0,0.22,0,0.60,0.38,0.50,0xb67b51)
    orb(p,0,0.03,0.46,0.30,0.27,0.15,dark)
    orb(p,0,0.04,0.59,0.16,0.16,0.07,amber,true)
    for s: CGFloat in [-1,1] {
        box(p,s*0.68,0,0,0.54,0.18,0.23,dark)
        orb(p,s*0.90,0.02,0,0.24,0.35,0.39,steel)
        box(p,s*0.90,-0.03,0.34,0.16,0.14,0.36,0xb67b51)
        orb(p,s*0.90,-0.28,0,0.12,0.13,0.18,amber,true)
        box(p,s*0.33,-0.40,-0.09,0.13,0.53,0.16,dark).eulerAngles.z = s*0.35
    }
    return p
}

// Original Relay Captain: heavy command drone with a crown antenna and twin pods.
func relayCaptain() -> SCNNode {
    let p = SCNNode()
    let bronze = 0x9c5139, armor = 0x51404b
    box(p,0,0,0,1.12,0.72,0.84,armor)
    box(p,0,0.38,-0.04,0.76,0.32,0.62,bronze)
    box(p,0,0.10,0.46,0.84,0.25,0.16,dark)
    box(p,0,0.10,0.56,0.65,0.075,0.06,amber,true)
    for sign: CGFloat in [-1,1] {
        box(p,sign*0.73,0.02,0,0.32,0.76,0.65,bronze)
        box(p,sign*0.73,-0.10,0.48,0.20,0.22,0.55,dark)
        orb(p,sign*0.73,-0.40,0,0.13,0.10,0.18,amber,true)
        box(p,sign*0.25,0.62,-0.12,0.09,0.36,0.09,steel).eulerAngles.z = -sign*0.25
    }
    orb(p,0,0.57,0.15,0.13,0.12,0.13,amber,true)
    return p
}

final class Game: NSObject, NSApplicationDelegate {
    let js = JSContext()!, scene = SCNScene(), hero = scout(), foe = drone(), warden = ironWarden(), extraDrone = drone(), thirdDrone = drone(), captain = relayCaptain()
    lazy var view = SCNView()
    lazy var heading = NSTextField(labelWithString:"")
    lazy var status = NSTextField(labelWithString:"")
    lazy var basic = NSButton()
    lazy var special = NSButton()
    lazy var retry = NSButton()
    lazy var retreatButton = NSButton()
    lazy var roster = NSButton()
    lazy var scoutUpgrade = NSButton()
    lazy var wardenUpgrade = NSButton()
    lazy var resources = NSTextField(labelWithString: "")
    lazy var stages = NSPopUpButton()
    lazy var targets = NSPopUpButton()
    var captainActive = false
    var models: [String: SCNNode] { ["scout": hero, "warden": warden, "e0": captainActive ? captain : foe, "e1": extraDrone, "e2": thirdDrone] }
    var window: NSWindow!, busy = false
    let save = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Tosche3D/scout.json")
    func eval(_ code:String) -> JSValue { js.evaluateScript(code) }
    func loadEngine() {
        for name in ["combat", "arena"] {
            let file = Bundle.main.url(forResource: name, withExtension: "js")!
            _ = eval(try! String(contentsOf: file, encoding: .utf8))
            precondition(js.exception == nil, "Unable to load " + name)
        }
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        loadEngine()
        if let data = try? Data(contentsOf:save), let obj = try? JSONSerialization.jsonObject(with:data) as? [String:Any] {
            js.setObject(obj,forKeyedSubscript:"diskProfile" as NSString)
            _ = eval("loadProfile(diskProfile)")
        }
        window = NSWindow(contentRect:NSRect(x:0,y:0,width:980,height:620),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        window.title = "Tosche • Training Outpost"; window.minSize = NSSize(width:740,height:510)
        let root = NSView(); window.contentView = root
        view.scene = scene; view.antialiasingMode = .multisampling4X; view.backgroundColor = color(0x283647)
        let controls = NSStackView(); controls.spacing = 10
        for (b,title,key,action) in [(basic,"Blaster","1",#selector(fire)),(special,"Expose","2",#selector(expose)),(retry,"Fight again","r",#selector(start)),(retreatButton,"Retreat","",#selector(retreatFight))] {
            b.title = title; b.keyEquivalent = key; b.keyEquivalentModifierMask = []; b.bezelStyle = .rounded; b.target = self; b.action = action; controls.addArrangedSubview(b)
        }
        heading.font = .boldSystemFont(ofSize:17); status.font = .monospacedDigitSystemFont(ofSize:13,weight:.medium)
        let setup = NSStackView()
        setup.spacing = 10
        stages.addItems(withTitles: ["Training Outpost", "Iron Blockade", "Relay Station"])
        stages.autoenablesItems = false
        stages.setAccessibilityLabel("Next encounter")
        targets.setAccessibilityLabel("Enemy target")
        roster.bezelStyle = .rounded
        roster.target = self
        roster.action = #selector(toggleWarden)
        for item in [roster as NSView, stages] { setup.addArrangedSubview(item) }
        for (button, action) in [(scoutUpgrade, #selector(upgradeScout)), (wardenUpgrade, #selector(upgradeWarden))] {
            button.target = self; button.action = action; button.bezelStyle = .rounded
        }
        let progression = NSStackView(views:[resources, scoutUpgrade, wardenUpgrade]); progression.spacing = 4; progression.orientation = .vertical; progression.alignment = .leading
        controls.addArrangedSubview(targets)
        let hud = NSStackView(views:[heading,status,controls,setup,progression]); hud.orientation = .vertical; hud.alignment = .leading; hud.spacing = 7
        for v in [view as NSView,hud] { root.addSubview(v); v.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([view.topAnchor.constraint(equalTo:root.topAnchor),view.leadingAnchor.constraint(equalTo:root.leadingAnchor),view.trailingAnchor.constraint(equalTo:root.trailingAnchor),view.bottomAnchor.constraint(equalTo:hud.topAnchor,constant:-12),hud.leadingAnchor.constraint(equalTo:root.leadingAnchor,constant:20),hud.bottomAnchor.constraint(equalTo:root.bottomAnchor,constant:-12)])
        buildScene(); view.pointOfView = scene.rootNode.childNode(withName:"Camera",recursively:false); start(); window.center(); window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool { true }
    func buildScene() {
        let root = scene.rootNode
        scene.background.contents = color(0x586979); scene.fogStartDistance = 12; scene.fogEndDistance = 33; scene.fogColor = color(0x657380)
        let cam = SCNNode(); cam.camera = SCNCamera(); cam.camera?.fieldOfView = 40
        cam.position = V(0,3.4,8); cam.look(at:V(0,1.12,0)); cam.name = "Camera"; root.addChildNode(cam)
        for (kind,intensity,pos,tint) in [(SCNLight.LightType.directional,CGFloat(1400),V(-5,8,5),0xffddad),(.ambient,450,V(0,0,0),0xb7cfe7)] {
            let light = SCNLight(); light.type = kind; light.intensity = intensity; light.color = color(tint)
            let n = SCNNode(); n.light = light; n.position = pos
            if kind == .directional { n.look(at:V(0,0,0)); light.castsShadow = true; light.shadowRadius = 4 }
            root.addChildNode(n)
        }
        box(root,0,-0.3,0,44,0.5,48,0x927860)
        for i in -3...3 { for j in -2...1 {
            box(root,CGFloat(i)*1.62,-0.055,CGFloat(j)*1.60,1.59,0.11,1.57,0x56606a)
        }}
        for i in -4...4 {
            let x = CGFloat(i)*2.4, h = CGFloat((i*i+2)%4)+2
            box(root,x,h/2,-7.5,2.25,h,2.1,0x8e8373)
            box(root,x,h*0.73,-6.40,1.65,0.24,0.16,dark)
            box(root,x+0.65,h+0.45,-7.6,0.12,1,0.12,steel)
        }
        for i in 0..<4 { box(root,-4.6+CGFloat(i%2)*0.8,0.39+CGFloat(i/2)*0.78,-2.1,0.75,0.75,0.82,0x8e623f) }
        for (id, model) in Array(models) + [("captain", captain)] {
            let isAlly = id == "scout" || id == "warden"
            model.eulerAngles.y = isAlly ? 0.92 : -1.14
            let dy: CGFloat = isAlly ? 0.035 : 0.16
            // Animate a wrapper's child so replays always reset the formation exactly.
            let idle = SCNNode()
            for child in model.childNodes {
                idle.addChildNode(child)
            }
            model.addChildNode(idle)
            idle.runAction(.repeatForever(.sequence([.moveBy(x:0,y:dy,z:0,duration:0.75),.moveBy(x:0,y:-dy,z:0,duration:0.75)])))
            root.addChildNode(model)
            if id == "captain" { model.isHidden = true; continue }
            let ring = SCNTorus(ringRadius: isAlly ? 0.70 : 0.64, pipeRadius:0.023)
            let marker = part(root, ring, V(0, 0.03, 0), isAlly ? teal : amber, glow:true)
            marker.name = "ring-" + id
        }
    }
    func placeFormation() {
        let ids = eval("battle.units.map(u=>u.id)").toArray() as? [String] ?? []
        captainActive = eval("battle.units.some(u=>u.id==='e0' && u.name==='Captain')").toBool()
        foe.isHidden = captainActive
        captain.isHidden = !captainActive
        let allies = ids.filter { $0 == "scout" || $0 == "warden" }
        let enemies = ids.filter { $0.hasPrefix("e") }
        for (id, model) in models {
            let isAlly = allies.contains(id)
            let side = isAlly ? allies : enemies
            let ring = scene.rootNode.childNode(withName: "ring-" + id, recursively: false)
            model.removeAllActions()
            model.opacity = 1
            model.isHidden = !ids.contains(id)
            ring?.isHidden = model.isHidden
            guard let index = side.firstIndex(of: id) else { continue }
            let offset: CGFloat = side.count == 3 ? CGFloat(index - 1) * 0.85 : (side.count == 1 ? 0 : (index == 0 ? -0.66 : 0.66))
            let x: CGFloat = (isAlly ? -2.0 : 2.0) + offset
            let z: CGFloat = side.count == 3 ? CGFloat(1 - index) * 1.35 : (side.count == 1 ? 0 : (index == 0 ? 0.56 : -0.79))
            model.position = V(x, isAlly ? 0 : 1.45, z)
            model.eulerAngles.z = 0
            let large = !isAlly && enemies.count > 1 && index == 0
            let scale: CGFloat = large ? 1.18 : (!isAlly && enemies.count == 3 && index == 1 ? 1.08 : 1)
            model.scale = V(scale, scale, scale)
            if large && model !== captain {
                model.childNodes.first?.childNodes.first?.geometry?.firstMaterial?.diffuse.contents = color(0x81584c)
            } else if id == "e0" && model !== captain {
                model.childNodes.first?.childNodes.first?.geometry?.firstMaterial?.diffuse.contents = color(steel)
            }
            ring?.position = V(x, 0.03, z)
        }
    }
    @objc func start() {
        guard !busy else { return }
        let stage = max(stages.indexOfSelectedItem, 0)
        guard eval("startArena(" + String(stage) + ")").toBool() else { return }
        placeFormation()
        persist()
        refresh()
    }
    @objc func retreatFight() {
        guard !busy, eval("retreatArena()").toBool() else { return }
        persist(); refresh()
    }
    @objc func toggleWarden() {
        guard !busy, eval("useWarden(!profile.squad.includes('warden'))").toBool() else { return }
        persist()
        refresh()
    }
    @objc func upgradeScout() { applyUpgrade("scout") }
    @objc func upgradeWarden() { applyUpgrade("warden") }
    func applyUpgrade(_ id: String) {
        guard !busy, eval("nativeUpgrade('" + id + "')").toBool() else { return }
        persist(); refresh()
    }
    func persist() {
        do { try FileManager.default.createDirectory(at:save.deletingLastPathComponent(),withIntermediateDirectories:true)
            try eval("JSON.stringify(profile)").toString().write(to:save,atomically:true,encoding:.utf8)
        } catch { window.title = "Tosche • Save unavailable" }
    }
    func refresh() {
        let hud = eval("arenaHUD()")
        let active = hud.forProperty("active")!.toBool()
        heading.stringValue = hud.forProperty("title")!.toString()
        status.stringValue = hud.forProperty("detail")!.toString()
        basic.isEnabled = active && !busy
        special.isEnabled = basic.isEnabled && hud.forProperty("canSpecial")!.toBool()
        special.title = hud.forProperty("special")!.toString()
        retreatButton.isHidden = !active
        retreatButton.isEnabled = active && !busy
        retry.isHidden = active
        retry.isEnabled = !busy
        let selected = targets.selectedItem?.tag
        targets.removeAllItems()
        for enemy in hud.forProperty("enemies")!.toArray() as? [[String:Any]] ?? [] {
            guard let id = enemy["id"] as? String, let slot = Int(id.dropFirst()), let name = enemy["name"] as? String else { continue }
            targets.addItem(withTitle: name)
            targets.lastItem?.tag = slot
        }
        if let selected = selected { targets.selectItem(withTag: selected) }
        if targets.indexOfSelectedItem < 0 && targets.numberOfItems > 0 { targets.selectItem(at: 0) }
        targets.isHidden = targets.numberOfItems < 2 || !active
        targets.isEnabled = !busy
        stages.isEnabled = !active && !busy
        stages.item(at: 1)?.isEnabled = hud.forProperty("stageOne")!.toBool()
        stages.item(at: 2)?.isEnabled = hud.forProperty("stageTwo")!.toBool()
        let owned = hud.forProperty("warden")!.toBool()
        let joined = hud.forProperty("joined")!.toBool()
        let canRecruit = hud.forProperty("recruit")!.toBool()
        let shards = hud.forProperty("shards")!.toInt32()
        let cost = hud.forProperty("cost")!.toInt32()
        if owned {
            roster.title = joined ? "Bench Iron Warden" : "Add Iron Warden"
        } else if canRecruit {
            roster.title = "Recruit Iron Warden (\(cost) shards)"
        } else {
            roster.title = "Iron Warden   \(shards)/\(cost) shards"
        }
        roster.isEnabled = !busy && !active && (owned || canRecruit)
        let progression = eval("progressionHUD()")
        resources.stringValue = "Gear: " + progression.forProperty("gear")!.toString() + "   Credits: " + progression.forProperty("credits")!.toString()
        let parts = progression.forProperty("components")!
        resources.stringValue += "   Circuits: " + parts.forProperty("circuit")!.toString() + "   Plates: " + parts.forProperty("plate")!.toString() + "   Alloy: " + progression.forProperty("alloy")!.toString()
        let rows = progression.forProperty("heroes")!.toArray() as? [[String:Any]] ?? []
        for (button, row) in zip([scoutUpgrade, wardenUpgrade], rows) {
            let name = row["name"] as? String ?? "Hero"
            let rank = row["rank"] as? Int ?? 0
            let cost = row["cost"] as? Int ?? 0
            let credits = row["creditCost"] as? Int ?? 10
            let component = row["component"] as? String ?? "component"
            let partCost = row["componentCost"] as? Int ?? 0
            let alloy = row["alloyCost"] as? Int ?? 0
            var requirements = "\(cost) gear, \(credits) cr"
            if partCost > 0 { requirements += ", \(partCost) \(component)" }
            if alloy > 0 { requirements += ", \(alloy) alloy" }
            button.title = rank >= 20 ? "\(name) R20 MAX" : "\(name) R\(rank) → R\(rank+1) (\(requirements))"
            button.toolTip = rank >= 20 ? "Maximum gear rank" : requirements
            button.setAccessibilityHelp(button.toolTip)
            button.isEnabled = !busy && (row["enabled"] as? Bool ?? false)
        }
    }
    func bolt(_ from:V,_ to:V,_ tint:Int,_ delay:Double) {
        let b = orb(scene.rootNode,from.x,from.y,from.z,0.16,0.07,0.07,tint,true); b.opacity = 0
        b.runAction(.sequence([.wait(duration:delay),.fadeIn(duration:0.01),.move(to:to,duration:0.14),.removeFromParentNode()]))
    }
    @objc func fire(){ attack("basic") }
    @objc func expose(){ attack("special") }
    func attack(_ kind:String) {
        guard !busy, kind == "basic" || kind == "special" else { return }
        let slot = targets.selectedItem?.tag ?? 0
        let result = eval("takeTurn('" + kind + "'," + String(slot) + ")")
        guard !result.isNull, !result.isUndefined,
              let from = result.forProperty("from")?.toString(), let source = models[from],
              let to = result.forProperty("to")?.toString(), let target = models[to] else { return }
        busy = true
        refresh(); persist()
        func centre(_ node: SCNNode, _ id: String) -> V {
            let p = node.position
            return V(p.x, p.y + (id.hasPrefix("e") ? 0.06 : 1.55), p.z)
        }
        if result.forProperty("guard")!.toBool() {
            let ring = scene.rootNode.childNode(withName: "ring-" + from, recursively: false)
            ring?.runAction(.sequence([.scale(to:1.28,duration:0.13),.scale(to:1,duration:0.18)]))
        } else {
            bolt(centre(source, from), centre(target, to), teal, 0)
            if kind == "special" { bolt(centre(source, from), centre(target, to), teal, 0.08) }
            target.runAction(.sequence([.wait(duration:0.15),.rotateBy(x:0,y:0,z:-0.16,duration:0.08),.rotateBy(x:0,y:0,z:0.16,duration:0.12)]))
        }
        let counters = result.forProperty("counters")!.toArray() as? [[String:String]] ?? []
        var delay = 0.28
        for hit in counters {
            guard let f = hit["from"], let t = hit["to"], let n = models[f], let m = models[t] else { continue }
            bolt(centre(n, f), centre(m, t), amber, delay)
            delay += 0.18
        }
        for id in eval("arenaHUD().dead").toArray() as? [String] ?? [] {
            if let model = models[id], model.opacity > 0 {
                model.runAction(.sequence([.wait(duration:delay),.fadeOut(duration:0.22)]))
                scene.rootNode.childNode(withName: "ring-" + id, recursively: false)?.isHidden = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.24) { self.busy = false; self.refresh() }
    }
}
let game = Game()
if CommandLine.arguments.contains("--check") {
    game.loadEngine(); game.buildScene()
    precondition(game.warden.childNodes.first!.childNodes.count >= 5)
    let checkFile = Bundle.main.url(forResource: "arena-check", withExtension: "js")!
    let ok = game.eval(try! String(contentsOf: checkFile, encoding: .utf8))
    precondition(ok.toBool() && game.js.exception == nil)
    game.placeFormation()
    precondition(game.models.values.filter { !$0.isHidden }.count == 4 && game.thirdDrone.isHidden)
    precondition(game.eval("var nativeCheckProfile = initial(); nativeCheckProfile.unlocked.push('warden'); nativeCheckProfile.squad = ['scout','warden']; nativeCheckProfile.cleared = 2; loadProfile(nativeCheckProfile); startArena(2)").toBool())
    game.placeFormation()
    precondition(game.captainActive && game.foe.isHidden && !game.captain.isHidden)
    precondition(game.models.values.filter { !$0.isHidden }.count == 5)
    precondition(game.eval("retreatArena(); startArena(1)").toBool())
    game.placeFormation()
    precondition(!game.captainActive && game.captain.isHidden && !game.foe.isHidden)
    print("PASS native scene, Captain swap, Warden geometry, formation, progression and combat")
    if let i = CommandLine.arguments.firstIndex(of:"--render"), i+1 < CommandLine.arguments.count {
        guard let device = MTLCreateSystemDefaultDevice() else { print("GPU unavailable"); exit(2) }
        let renderer = SCNRenderer(device:device,options:nil)
        renderer.scene = game.scene
        renderer.pointOfView = game.scene.rootNode.childNode(withName:"Camera",recursively:false)
        let shot = renderer.snapshot(atTime:0, with:CGSize(width:980,height:500), antialiasingMode:.multisampling4X)
        if let img = shot.tiffRepresentation.flatMap({ NSBitmapImageRep(data:$0) }),
           let png = img.representation(using:.png,properties:[:]) {
            try png.write(to:URL(fileURLWithPath:CommandLine.arguments[i+1]))
        }
    }
} else {
    let app = NSApplication.shared; app.setActivationPolicy(.regular); app.delegate = game; app.run()
}
