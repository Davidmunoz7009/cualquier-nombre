import SwiftUI
import SceneKit
import CoreMotion
import ActivityKit
import UIKit

@main
struct ApexRushApp: App {
    var body: some Scene {
        WindowGroup {
            RaceView().preferredColorScheme(.dark).statusBarHidden(true)
        }
    }
}

final class RaceActivityBridge: ObservableObject {
    private var activity: Activity<RaceActivityAttributes>?

    func start() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        Task {
            if let existing = Activity<RaceActivityAttributes>.activities.first {
                activity = existing
                return
            }
            let state = RaceActivityAttributes.ContentState(speed: 0, position: 8, lap: 1, nitro: 100, status: "EN PARRILLA")
            do {
                activity = try Activity.request(
                    attributes: RaceActivityAttributes(raceName: "CIRCUIT CUP"),
                    contentState: state,
                    pushType: nil
                )
            } catch { }
        }
    }

    func update(speed: Int, position: Int, lap: Int, nitro: Int, finished: Bool) {
        let state = RaceActivityAttributes.ContentState(
            speed: speed, position: position, lap: lap, nitro: nitro,
            status: finished ? "CARRERA FINALIZADA" : "EN CARRERA"
        )
        Task {
            if let current = activity ?? Activity<RaceActivityAttributes>.activities.first {
                activity = current
                await current.update(using: state)
            }
        }
    }
}

final class RaceEngine: NSObject, ObservableObject, SCNSceneRendererDelegate {
    let scene = SCNScene()
    let motion = CMMotionManager()

    @Published private(set) var speed = 0
    @Published private(set) var position = 8
    @Published private(set) var lap = 1
    @Published private(set) var nitro = 100
    @Published private(set) var finished = false
    @Published private(set) var gyroActive = false
    @Published private(set) var countdown = 3
    @Published var braking = false
    @Published var nitroOn = false

    private let rx: Float = 86
    private let rz: Float = 64
    private let length = 469.0
    private var playerDistance = 0.0
    private var botDistances = (0..<7).map { Double(20 + $0 * 24) }
    private var botSpeeds: [Double] = [48, 52, 48, 54, 49, 53, 50]
    private var bots: [SCNNode] = []
    private var player = SCNNode()
    private var camera = SCNNode()
    private var lastTime: TimeInterval = 0
    private var countdownTime = 3.0
    private var steering = 0.0
    private var lane = 0.0
    private var lastUIUpdate = 0.0

    override init() {
        super.init()
        buildScene()
        player = makeCar(color: UIColor(red: 0.88, green: 0.055, blue: 0.035, alpha: 1), number: "01")
        player.addChildNode(camera)
        scene.rootNode.addChildNode(player)
        let colors: [UIColor] = [.systemBlue, .systemYellow, .systemGreen, .systemPurple, .white, .systemOrange, .systemTeal]
        for i in 0..<7 {
            let bot = makeCar(color: colors[i], number: String(format: "%02d", i + 2))
            bots.append(bot)
            scene.rootNode.addChildNode(bot)
        }
        placeCars()
        configureGyroscope()
    }

    private func configureGyroscope() {
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            self.steering = max(-1, min(1, Double(data.gravity.x) * 2.2))
            self.gyroActive = true
        }
    }

    private func buildScene() {
        scene.background.contents = UIColor(red: 0.54, green: 0.69, blue: 0.82, alpha: 1)
        scene.fogColor = UIColor(red: 0.64, green: 0.72, blue: 0.78, alpha: 1)
        scene.fogStartDistance = 190
        scene.fogEndDistance = 430
        scene.lightingEnvironment.contents = environmentMap()
        scene.lightingEnvironment.intensity = 0.8

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 420
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let sun = SCNLight()
        sun.type = .directional
        sun.intensity = 1450
        sun.color = UIColor(red: 1, green: 0.92, blue: 0.82, alpha: 1)
        sun.castsShadow = true
        sun.shadowRadius = 8
        let sunNode = SCNNode()
        sunNode.light = sun
        sunNode.eulerAngles = SCNVector3(-0.9, 0.4, 0)
        scene.rootNode.addChildNode(sunNode)

        let floor = SCNFloor()
        floor.reflectivity = 0.025
        floor.firstMaterial?.diffuse.contents = UIColor(red: 0.16, green: 0.24, blue: 0.18, alpha: 1)
        floor.firstMaterial?.roughness.contents = 0.98
        let floorNode = SCNNode(geometry: floor)
        floorNode.position.y = -0.3
        scene.rootNode.addChildNode(floorNode)

        let roadPath = UIBezierPath(ovalIn: CGRect(x: -98, y: -76, width: 196, height: 152))
        roadPath.append(UIBezierPath(ovalIn: CGRect(x: -74, y: -52, width: 148, height: 104)))
        roadPath.usesEvenOddFillRule = true
        let road = SCNShape(path: roadPath, extrusionDepth: 0.35)
        let asphalt = SCNMaterial()
        asphalt.lightingModel = .physicallyBased
        asphalt.diffuse.contents = asphaltTexture()
        asphalt.roughness.contents = 0.82
        asphalt.metalness.contents = 0.08
        road.materials = [asphalt]
        let roadNode = SCNNode(geometry: road)
        roadNode.eulerAngles.x = -.pi / 2
        roadNode.position.y = 0.01
        scene.rootNode.addChildNode(roadNode)

        for i in 0..<64 {
            let t = Float(i) / 64 * 2 * .pi
            let dash = SCNBox(width: 0.18, height: 0.035, length: 3.4, chamferRadius: 0)
            dash.firstMaterial?.diffuse.contents = UIColor(white: 0.88, alpha: 1)
            let node = SCNNode(geometry: dash)
            node.position = SCNVector3(rx * cos(t), 0.24, rz * sin(t))
            node.eulerAngles.y = atan2(rz * cos(t), rx * sin(t))
            scene.rootNode.addChildNode(node)
        }

        for side: Float in [-1, 1] {
            for i in 0..<92 {
                let t = Float(i) / 92 * 2 * .pi
                let rail = SCNBox(width: 4.9, height: 1.0, length: 0.52, chamferRadius: 0.06)
                let mat = SCNMaterial()
                mat.diffuse.contents = i % 6 < 3 ? UIColor.white : UIColor(red: 0.85, green: 0.12, blue: 0.08, alpha: 1)
                mat.metalness.contents = 0.4
                mat.roughness.contents = 0.38
                rail.materials = [mat]
                let node = SCNNode(geometry: rail)
                node.position = SCNVector3((rx + side * 13) * cos(t), 0.58, (rz + side * 10) * sin(t))
                node.eulerAngles.y = atan2(rz * cos(t), rx * sin(t))
                scene.rootNode.addChildNode(node)
            }
        }

        for i in 0..<26 {
            let t = Float(i) / 26 * 2 * .pi
            let h = CGFloat(15 + (i % 5) * 5)
            let building = SCNBox(width: 12, height: h, length: 12, chamferRadius: 0.3)
            let material = SCNMaterial()
            material.diffuse.contents = UIColor(red: 0.36, green: 0.43, blue: 0.49, alpha: 1)
            material.metalness.contents = 0.24
            material.roughness.contents = 0.6
            building.materials = [material]
            let node = SCNNode(geometry: building)
            node.position = SCNVector3(178 * cos(t), Float(8 + (i % 5) * 2), 145 * sin(t))
            scene.rootNode.addChildNode(node)
        }

        let cam = SCNCamera()
        cam.fieldOfView = 64
        cam.wantsHDR = true
        cam.bloomIntensity = 0.25
        cam.bloomThreshold = 1.3
        camera.camera = cam
        camera.position = SCNVector3(0, 7.5, 19)
        camera.eulerAngles = SCNVector3(-0.18, 0, 0)
    }

    private func makeCar(color: UIColor, number: String) -> SCNNode {
        let root = SCNNode()
        let paint = SCNMaterial()
        paint.lightingModel = .physicallyBased
        paint.diffuse.contents = color
        paint.metalness.contents = 0.82
        paint.roughness.contents = 0.2
        let body = SCNBox(width: 2.05, height: 0.62, length: 4.25, chamferRadius: 0.24)
        body.materials = [paint]
        let bodyNode = SCNNode(geometry: body)
        bodyNode.position.y = 0.78
        root.addChildNode(bodyNode)
        let cabin = SCNBox(width: 1.62, height: 0.72, length: 1.85, chamferRadius: 0.25)
        let glass = SCNMaterial()
        glass.diffuse.contents = UIColor(red: 0.035, green: 0.075, blue: 0.11, alpha: 1)
        glass.metalness.contents = 0.65
        glass.roughness.contents = 0.12
        cabin.materials = [glass]
        let cabinNode = SCNNode(geometry: cabin)
        cabinNode.position = SCNVector3(0, 1.37, 0.1)
        root.addChildNode(cabinNode)
        let roof = SCNBox(width: 1.45, height: 0.1, length: 1.45, chamferRadius: 0.1)
        roof.materials = [paint]
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(0, 1.76, 0.1)
        root.addChildNode(roofNode)
        for x: Float in [-1.03, 1.03] {
            for z: Float in [-1.38, 1.38] {
                let wheel = SCNCylinder(radius: 0.45, height: 0.3)
                wheel.firstMaterial?.diffuse.contents = UIColor(white: 0.025, alpha: 1)
                wheel.firstMaterial?.roughness.contents = 0.95
                let wn = SCNNode(geometry: wheel)
                wn.position = SCNVector3(x, 0.46, z)
                wn.eulerAngles.z = .pi / 2
                root.addChildNode(wn)
                let rim = SCNCylinder(radius: 0.22, height: 0.315)
                rim.firstMaterial?.diffuse.contents = UIColor(white: 0.72, alpha: 1)
                rim.firstMaterial?.metalness.contents = 0.9
                let rn = SCNNode(geometry: rim)
                rn.position = SCNVector3(x, 0.46, z)
                rn.eulerAngles.z = .pi / 2
                root.addChildNode(rn)
            }
        }
        let lamp = SCNBox(width: 0.45, height: 0.12, length: 0.06, chamferRadius: 0.03)
        let lampMat = SCNMaterial()
        lampMat.emission.contents = UIColor(red: 0.8, green: 0.93, blue: 1, alpha: 1)
        lamp.materials = [lampMat]
        for x: Float in [-0.66, 0.66] {
            let node = SCNNode(geometry: lamp)
            node.position = SCNVector3(x, 0.9, -2.13)
            root.addChildNode(node)
        }
        let text = SCNText(string: number, extrusionDepth: 0.002)
        text.font = UIFont.systemFont(ofSize: 0.5, weight: .black)
        text.firstMaterial?.diffuse.contents = UIColor.white
        let textNode = SCNNode(geometry: text)
        textNode.scale = SCNVector3(0.8, 0.8, 0.8)
        textNode.position = SCNVector3(-0.3, 1.15, -0.7)
        textNode.eulerAngles.x = -.pi / 2
        root.addChildNode(textNode)
        return root
    }

    private func placeCars() {
        placePlayer()
        for i in bots.indices {
            let d = botDistances[i]
            let t = Float(d / length * 2 * Double.pi)
            bots[i].position = SCNVector3((rx + Float(i % 3 - 1) * 2) * cos(t), 0, (rz + Float(i % 3 - 1) * 1.5) * sin(t))
            bots[i].eulerAngles.y = yaw(t)
        }
    }

    private func yaw(_ t: Float) -> Float {
        let dx = -rx * sin(t)
        let dz = rz * cos(t)
        return atan2(-dx, -dz)
    }

    private func placePlayer() {
        let t = Float(playerDistance / length * 2 * Double.pi)
        let x = (rx + Float(lane)) * cos(t)
        let z = (rz + Float(lane) * 0.7) * sin(t)
        player.position = SCNVector3(x, 0, z)
        player.eulerAngles.y = yaw(t) + Float(steering) * 0.12
    }

    func toggleBrake() { braking.toggle() }
    func toggleNitro() { nitroOn.toggle() }

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastTime == 0 { lastTime = time; return }
        let dt = min(max(time - lastTime, 0), 0.05)
        lastTime = time
        if finished { return }
        if countdownTime > 0 {
            countdownTime -= dt
            let n = max(0, Int(ceil(countdownTime)))
            if n != countdown { DispatchQueue.main.async { self.countdown = n } }
            return
        }
        let target = braking ? 18.0 : ((nitroOn && nitro > 0) ? 86.0 : 61.0)
        let current = Double(speed) / 3.6
        let next = current + (target - current) * min(1, dt * (braking ? 3.0 : 1.0))
        playerDistance += next * dt
        if nitroOn && nitro > 0 && !braking { nitro = max(0, nitro - Int(dt * 16)) }
        else { nitro = min(100, nitro + Int(dt * 4)) }
        lane += (max(-1, min(1, steering)) * 6 - lane) * min(1, dt * 3)
        placePlayer()
        for i in bots.indices {
            botDistances[i] += botSpeeds[i] * dt
            let t = Float(botDistances[i] / length * 2 * Double.pi)
            bots[i].position = SCNVector3((rx + Float(i % 3 - 1) * 2) * cos(t), 0, (rz + Float(i % 3 - 1) * 1.5) * sin(t))
            bots[i].eulerAngles.y = yaw(t)
        }
        let newSpeed = Int(next * 3.6)
        let newPosition = 1 + botDistances.filter { $0 > playerDistance }.count
        let newLap = min(3, Int(playerDistance / length) + 1)
        let done = playerDistance >= length * 3
        if time - lastUIUpdate > 0.15 {
            lastUIUpdate = time
            DispatchQueue.main.async {
                self.speed = newSpeed
                self.position = newPosition
                self.lap = newLap
                self.finished = done
            }
        }
    }

    func restart() {
        playerDistance = 0
        speed = 0; lap = 1; position = 8; nitro = 100; finished = false
        nitroOn = false; braking = false; lane = 0
        countdownTime = 3; countdown = 3
        botDistances = (0..<7).map { Double(20 + $0 * 24) }
        botSpeeds = [48, 52, 48, 54, 49, 53, 50]
        placeCars()
    }

    private func asphaltTexture() -> UIImage {
        let size = CGSize(width: 512, height: 512)
        let rendererFormat = UIGraphicsImageRendererFormat()
        rendererFormat.scale = 1
        let imageRenderer = UIGraphicsImageRenderer(size: size, format: rendererFormat)
        let image = imageRenderer.image { imageContext in
            let cg = imageContext.cgContext
            cg.setFillColor(UIColor(red: 0.10, green: 0.115, blue: 0.13, alpha: 1).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            for index in 0..<7000 {
                let xValue = (index * 73 + index * index * 7) % 512
                let yValue = (index * 191 + index * 11) % 512
                let grey: CGFloat = index.isMultiple(of: 2) ? 0.9 : 0.02
                cg.setFillColor(UIColor(white: grey, alpha: 0.025).cgColor)
                cg.fill(CGRect(x: CGFloat(xValue), y: CGFloat(yValue), width: 1.3, height: 1.3))
            }
        }
        return image
    }

    private func environmentMap() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 512, height: 256)).image { ctx in
            let colors = [UIColor(red: 0.35, green: 0.52, blue: 0.67, alpha: 1).cgColor, UIColor(red: 0.8, green: 0.82, blue: 0.8, alpha: 1).cgColor, UIColor(red: 0.2, green: 0.28, blue: 0.36, alpha: 1).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
                ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
            }
        }
    }
}

struct SceneHost: UIViewRepresentable {
    @ObservedObject var engine: RaceEngine
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = engine.scene
        view.delegate = engine
        view.isPlaying = true
        view.rendersContinuously = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling4X
        view.allowsCameraControl = false
        view.backgroundColor = .black
        return view
    }
    func updateUIView(_ uiView: SCNView, context: Context) {}
}

struct RaceView: View {
    @StateObject private var engine = RaceEngine()
    @StateObject private var activity = RaceActivityBridge()
    @State private var showSettings = false
    @State private var started = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SceneHost(engine: engine).ignoresSafeArea()
                LinearGradient(colors: [.black.opacity(0.3), .clear, .clear, .black.opacity(0.3)], startPoint: .top, endPoint: .bottom).ignoresSafeArea().allowsHitTesting(false)
                hud
                if engine.countdown > 0 { Text("\(engine.countdown)").font(.system(size: 76, weight: .black, design: .rounded)).foregroundStyle(.white).shadow(color: .cyan, radius: 22).allowsHitTesting(false) }
                if engine.finished { finishCard }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .background(.black)
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .onAppear { if !started { started = true; activity.start() } }
        .onChange(of: engine.speed) { _ in
            activity.update(speed: engine.speed, position: engine.position, lap: engine.lap, nitro: engine.nitro, finished: engine.finished)
        }
        .sheet(isPresented: $showSettings) {
            VStack(spacing: 14) {
                Text("AJUSTES DE CONDUCCIÓN").font(.headline.weight(.black))
                Text("Inclina el iPhone a izquierda o derecha para cambiar de carril. El coche acelera automáticamente.")
                    .multilineTextAlignment(.center).foregroundStyle(.secondary)
                Button("REINICIAR CARRERA") { engine.restart(); showSettings = false }.buttonStyle(.borderedProminent)
            }.padding(28).presentationDetents([.medium])
        }
    }

    private var hud: some View {
        VStack {
            HStack(spacing: 10) {
                panel {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("APEX RUSH").font(.system(size: 12, weight: .black, design: .rounded)).tracking(2)
                        Text("CIRCUIT CUP · RACE 01").font(.system(size: 8, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
                panel {
                    HStack(spacing: 18) {
                        metric("POS", "\(engine.position)/8", .yellow)
                        metric("VUELTA", "\(engine.lap)/3", .white)
                        metric("GIRO", engine.gyroActive ? "ON" : "OFF", engine.gyroActive ? .green : .orange)
                    }
                }
                Button { showSettings = true } label: {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 42, height: 42).background(.ultraThinMaterial, in: Circle()).overlay(Circle().stroke(.white.opacity(0.2)))
                }
            }
            Spacer()
            HStack(alignment: .bottom) {
                panel {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("NITRO").font(.system(size: 9, weight: .black, design: .rounded)).tracking(2).foregroundStyle(.cyan)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.16))
                                Capsule().fill(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing)).frame(width: g.size.width * CGFloat(engine.nitro) / 100)
                            }
                        }.frame(width: 132, height: 7)
                        Text("INCLINA EL IPHONE PARA GIRAR").font(.system(size: 8, weight: .bold, design: .rounded)).foregroundStyle(.white.opacity(0.65))
                    }
                }
                Spacer()
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(engine.speed)").font(.system(size: 45, weight: .black, design: .rounded).monospacedDigit())
                        Text("KM/H").font(.system(size: 9, weight: .black, design: .rounded)).foregroundStyle(.white.opacity(0.7))
                    }.shadow(color: .black.opacity(0.5), radius: 8)
                }
                Spacer()
                Button { engine.toggleBrake() } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "brake.signal").font(.system(size: 20, weight: .bold))
                        Text("FRENO").font(.system(size: 9, weight: .black, design: .rounded))
                    }.foregroundStyle(engine.braking ? .black : .white).frame(width: 64, height: 64)
                        .background(engine.braking ? Color.white : Color.white.opacity(0.16), in: Circle()).overlay(Circle().stroke(.white.opacity(0.3)))
                }
                Button { engine.toggleNitro() } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "flame.fill").font(.system(size: 23, weight: .black))
                        Text("NITRO").font(.system(size: 9, weight: .black, design: .rounded))
                    }.foregroundStyle(engine.nitroOn ? .black : .white).frame(width: 68, height: 68)
                        .background(engine.nitroOn ? Color.cyan : Color.blue.opacity(0.78), in: Circle()).overlay(Circle().stroke(.white.opacity(0.4)))
                }
            }
        }.padding(.horizontal, 22).padding(.vertical, 16)
    }

    private var finishCard: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("CARRERA FINALIZADA").font(.system(size: 12, weight: .black, design: .rounded)).tracking(3).foregroundStyle(.cyan)
                Text(engine.position == 1 ? "¡VICTORIA!" : "PUESTO \(engine.position)").font(.system(size: 38, weight: .black, design: .rounded))
                Button { engine.restart() } label: {
                    Label("VOLVER A CORRER", systemImage: "arrow.clockwise").font(.system(size: 12, weight: .black, design: .rounded))
                        .padding(.horizontal, 22).padding(.vertical, 14).background(.cyan, in: Capsule()).foregroundStyle(.black)
                }
            }.padding(35).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26)).overlay(RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(0.2)))
        }
    }

    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().padding(.horizontal, 15).padding(.vertical, 11)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.2)))
    }

    private func metric(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 8, weight: .black, design: .rounded)).foregroundStyle(.white.opacity(0.55))
            Text(value).font(.system(size: 16, weight: .black, design: .rounded).monospacedDigit()).foregroundStyle(color)
        }
    }
}
