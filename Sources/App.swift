import SwiftUI
import RealityKit
import ARKit
import Combine

struct Food {
    let file: String
    let name: String
    let widthCm: Float?   // real width; nil keeps the model's own (scanned) size
    let round: Bool

    static let known: [String: (String, Float, Bool)] = [
        "burger": ("Zinger Burger", 12, true), "pizza": ("Pizza", 30, true),
        "fries": ("Fries", 10, false), "drink": ("Drink", 8, true)]

    static var all: [Food] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "usdz", subdirectory: nil) ?? []
        return urls.map { $0.deletingPathExtension().lastPathComponent }.sorted().map { f in
            if let k = known[f] { return Food(file: f, name: k.0, widthCm: k.1, round: k.2) }
            return Food(file: f, name: f.capitalized, widthCm: nil, round: false)
        }
    }
}

@main
struct OmniARApp: App {
    var body: some SwiftUI.Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    let foods = Food.all
    @State private var selected = 0
    @State private var info = "Phone table par ghumayen, phir tap karen"

    var body: some View {
        ZStack(alignment: .bottom) {
            ARContainer(food: foods[selected], info: $info).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(info).multilineTextAlignment(.center).padding(12)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(foods.indices, id: \.self) { i in
                            Button(foods[i].name) { selected = i }
                                .buttonStyle(.borderedProminent)
                                .tint(i == selected ? .orange : .gray)
                        }
                    }.padding(.horizontal)
                }
            }.padding(.bottom)
        }
    }
}

struct ARContainer: UIViewRepresentable {
    let food: Food
    @Binding var info: String

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero)
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal]
        config.environmentTexturing = .automatic
        view.session.run(config)

        let coach = ARCoachingOverlayView()
        coach.session = view.session
        coach.goal = .horizontalPlane
        coach.frame = view.bounds
        coach.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(coach)

        let c = context.coordinator
        view.addGestureRecognizer(UITapGestureRecognizer(target: c, action: #selector(Coordinator.tap(_:))))
        c.view = view
        c.updates = view.scene.subscribe(to: SceneEvents.Update.self) { [weak c] _ in c?.faceCamera() }
        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        let c = context.coordinator
        if c.food.file != food.file {
            c.food = food
            DispatchQueue.main.async { c.show() }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(food: food, info: $info) }

    final class Coordinator: NSObject {
        weak var view: ARView?
        var food: Food
        var anchor: AnchorEntity?
        var labels: [Entity] = []
        var updates: Cancellable?
        @Binding var info: String
        init(food: Food, info: Binding<String>) { self.food = food; _info = info }

        @objc func tap(_ g: UITapGestureRecognizer) {
            guard let view, let hit = view.raycast(from: g.location(in: view),
                    allowing: .estimatedPlane, alignment: .horizontal).first else { return }
            if let anchor {
                anchor.setTransformMatrix(hit.worldTransform, relativeTo: nil)
                return
            }
            let a = AnchorEntity(world: hit.worldTransform)
            view.scene.addAnchor(a)
            anchor = a
            show()
        }

        func show() {
            guard let view, let anchor else { return }
            anchor.children.removeAll()
            labels = []
            guard let url = Bundle.main.url(forResource: food.file, withExtension: "usdz"),
                  let model = try? Entity.load(contentsOf: url) else {
                info = "\(food.name): model load nahi hua"
                return
            }
            let wrap = Entity()
            wrap.addChild(model)
            var b = wrap.visualBounds(relativeTo: nil)
            if let cm = food.widthCm {
                wrap.scale = SIMD3(repeating: (cm / 100) / max(b.extents.x, b.extents.z))
                b = wrap.visualBounds(relativeTo: nil)
            }
            wrap.position = [-b.center.x, -b.min.y, -b.center.z]
            let s = b.extents

            let holder = ModelEntity()
            holder.addChild(wrap)
            addBox(to: holder, size: s)
            holder.collision = CollisionComponent(shapes: [
                .generateBox(size: s).offsetBy(translation: [0, s.y / 2, 0])])
            view.installGestures([.translation, .rotation], for: holder)
            anchor.addChild(holder)

            let w = s.x * 100, h = s.y * 100, d = s.z * 100
            let volume = (food.round ? Float.pi / 4 : 1) * w * d * h
            info = String(format: "%@\nW %.1f x D %.1f x H %.1f cm\nVolume approx %.0f ml", food.name, w, d, h, volume)
        }

        func addBox(to root: Entity, size s: SIMD3<Float>) {
            let mat = UnlitMaterial(color: .yellow)
            let t: Float = 0.0012
            func line(_ size: SIMD3<Float>, _ pos: SIMD3<Float>) {
                let e = ModelEntity(mesh: .generateBox(size: size), materials: [mat])
                e.position = pos
                root.addChild(e)
            }
            let x = s.x / 2, z = s.z / 2
            for y in [Float(0), s.y] {
                for dz in [-z, z] { line([s.x, t, t], [0, y, dz]) }
                for dx in [-x, x] { line([t, t, s.z], [dx, y, 0]) }
            }
            for dx in [-x, x] { for dz in [-z, z] { line([t, s.y, t], [dx, s.y / 2, dz]) } }

            func label(_ cm: Float, _ pos: SIMD3<Float>) {
                let mesh = MeshResource.generateText(String(format: "%.1f cm", cm * 100),
                    extrusionDepth: 0.0005, font: .boldSystemFont(ofSize: 0.012))
                let text = ModelEntity(mesh: mesh, materials: [mat])
                text.position = [-mesh.bounds.center.x, 0, 0]
                let pivot = Entity()
                pivot.addChild(text)
                pivot.position = pos
                root.addChild(pivot)
                labels.append(pivot)
            }
            label(s.x, [0, 0.003, z + 0.012])
            label(s.z, [x + 0.025, 0.003, 0])
            label(s.y, [-x - 0.025, s.y / 2, z])
        }

        func faceCamera() {
            guard let view else { return }
            let cam = view.cameraTransform.translation
            for l in labels {
                let p = l.position(relativeTo: nil)
                l.look(at: [2 * p.x - cam.x, p.y, 2 * p.z - cam.z], from: p, relativeTo: nil)
            }
        }
    }
}
