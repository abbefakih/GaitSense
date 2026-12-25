import SwiftUI
import SceneKit
import UIKit

private enum LearningTopic: String, CaseIterable, Identifiable {
    case gps = "GPS route"
    case elevation = "Elevation"
    case motion = "Motion"
    case cadence = "Cadence"

    var id: String { rawValue }
    var explanation: String {
        switch self {
        case .gps: return "GNSS signals help the phone estimate its position. CoreLocation provides position, speed and accuracy estimates, but iOS does not expose a dependable list of individual satellites or their signal strengths to this app. Satellites do not detect walking; the phone estimates movement from successive locations, while motion sensors measure acceleration and rotation."
        case .elevation: return "GPS altitude is noisy. GaitSense uses a short median filter and a 2 m change deadband to reduce isolated fluctuations. The profile is relative to the first usable sample; missing altitude is unknown, not flat."
        case .motion: return "The accelerometer measures acceleration along three device axes. Orientation and phone placement affect the signal, so repeatable placement matters when comparing sessions."
        case .cadence: return "Cadence is steps per minute. In this prototype, candidate step events come from phone-motion peaks; they are not verified foot contacts. Interpret cadence only for walking sessions with consistent phone placement."
        }
    }
}

struct InteractiveLearningView: View {
    @State private var topic: LearningTopic = .gps
    @State private var isWalkingSequencePlaying = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("THE GAITSENSE LAB")
                        .font(.caption.bold()).tracking(2).foregroundStyle(GaitTheme.mint)
                    Text("Explore movement in 3D")
                        .font(.largeTitle.bold()).foregroundStyle(GaitTheme.primaryText)
                    Text("Choose a sensor concept and play the walking sequence. The camera moves closer while the walker moves, making it easier to follow how phone motion, step timing and route estimates relate. This is a teaching model, not a replay of a real recording.")
                        .font(.subheadline).foregroundStyle(GaitTheme.muted)
                }

                SceneKitLearningView(topic: topic, isWalking: isWalkingSequencePlaying)
                    .frame(height: 310)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(alignment: .topLeading) {
                        Label(isWalkingSequencePlaying ? "Walking sequence · camera focused" : "Concept model · paused",
                              systemImage: isWalkingSequencePlaying ? "figure.walk.motion" : "cube.transparent")
                            .font(.caption2.bold())
                            .padding(9)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(12)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Label("Drag to orbit · Pinch to zoom", systemImage: "hand.draw")
                            .font(.caption2.bold())
                            .padding(9)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(12)
                    }

                HStack(spacing: 10) {
                    Button {
                        isWalkingSequencePlaying.toggle()
                    } label: {
                        Label(isWalkingSequencePlaying ? "Pause sequence" : "Play walking sequence",
                              systemImage: isWalkingSequencePlaying ? "pause.fill" : "play.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .foregroundStyle(GaitTheme.background)
                            .background(GaitTheme.mint, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    Button {
                        isWalkingSequencePlaying = false
                        topic = .gps
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.subheadline.bold())
                            .padding(12)
                            .foregroundStyle(GaitTheme.primaryText)
                            .background(GaitTheme.surface, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reset 3D demonstration")
                }

                HStack(spacing: 8) {
                    ForEach(LearningTopic.allCases) { item in
                        Button {
                            withAnimation(.spring(response: 0.35)) { topic = item }
                        } label: {
                            Text(item.rawValue)
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .foregroundStyle(topic == item ? GaitTheme.background : GaitTheme.primaryText)
                                .background(topic == item ? GaitTheme.mint : GaitTheme.surface,
                                            in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(topic.rawValue, systemImage: topic == .gps ? "location" : topic == .elevation ? "mountain.2" : topic == .motion ? "gyroscope" : "metronome")
                            .font(.title3.bold()).foregroundStyle(GaitTheme.mint)
                        Text(topic.explanation)
                            .font(.subheadline).foregroundStyle(GaitTheme.primaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 9) {
                        Label("What actually measures movement?", systemImage: "sensor")
                            .font(.headline).foregroundStyle(GaitTheme.mint)
                        Text("Accelerometer and gyroscope measure the phone's motion. GNSS helps estimate where the phone is and how its position changes. The app combines these sources; GPS does not count steps.")
                            .font(.subheadline).foregroundStyle(GaitTheme.primaryText)
                        Text("Satellite detail is intentionally not shown: the public iOS location interface used here does not provide reliable per-satellite identity or signal-strength readings.")
                            .font(.caption).foregroundStyle(GaitTheme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Try this", systemImage: "lightbulb")
                            .font(.headline).foregroundStyle(GaitTheme.amber)
                        Text("Rotate the scene and switch between the four concepts. Notice how the same route can be described through location, height, movement and step timing. These measurements complement one another; none alone tells the whole story.")
                            .font(.subheadline).foregroundStyle(GaitTheme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(18)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(GaitTheme.background.ignoresSafeArea())
        .navigationTitle("Interactive 3D lab")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SceneKitLearningView: UIViewRepresentable {
    let topic: LearningTopic
    let isWalking: Bool
    @ObservedObject private var themeStore = GaitThemeStore.shared

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = makeScene(isWalking: isWalking)
        view.autoenablesDefaultLighting = true
        view.allowsCameraControl = true
        view.antialiasingMode = .multisampling4X
        view.isPlaying = true
        view.defaultCameraController.interactionMode = .orbitTurntable
        view.defaultCameraController.inertiaEnabled = true
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.scene = makeScene(isWalking: isWalking)
    }

    private var accent: UIColor {
        UIColor(GaitTheme.mint)
    }

    private var sceneBackground: UIColor {
        UIColor(GaitTheme.background)
    }

    private var surface: UIColor {
        UIColor(GaitTheme.surface)
    }

    private var primary: UIColor {
        UIColor(GaitTheme.primaryText)
    }

    private func makeScene(isWalking: Bool) -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = sceneBackground

        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = isWalking ? 36 : 48
        camera.position = isWalking ? SCNVector3(0, 2.9, 6.2) : SCNVector3(0, 4.0, 8.5)
        camera.look(at: SCNVector3(0, 0.05, -0.15))
        scene.rootNode.addChildNode(camera)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .omni
        key.light?.intensity = 900
        key.position = SCNVector3(3, 6, 5)
        scene.rootNode.addChildNode(key)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .ambient
        fill.light?.intensity = 420
        scene.rootNode.addChildNode(fill)

        let ground = SCNBox(width: 8, height: 0.12, length: 5, chamferRadius: 0.08)
        ground.firstMaterial?.diffuse.contents = surface
        let groundNode = SCNNode(geometry: ground)
        groundNode.position = SCNVector3(0, -1.05, 0)
        scene.rootNode.addChildNode(groundNode)

        // Each topic gets its own scene composition. Avoid placing a moving
        // avatar through the elevation profile: it confused the terrain model.
        switch topic {
        case .gps:
            addPhone(to: scene)
            addGPSModel(to: scene, animated: isWalking)
        case .elevation:
            addElevationModel(to: scene, animated: isWalking)
        case .motion:
            addPhone(to: scene)
            addMotionModel(to: scene, animated: isWalking)
        case .cadence:
            addWalker(to: scene, animated: isWalking)
            addCadenceModel(to: scene, animated: isWalking)
        }

        return scene
    }

    private func addPhone(to scene: SCNScene) {
        let body = SCNBox(width: 0.88, height: 1.55, length: 0.14, chamferRadius: 0.13)
        body.firstMaterial?.diffuse.contents = UIColor(white: 0.58, alpha: 1)
        let phone = SCNNode(geometry: body)
        phone.position = SCNVector3(0, 0.0, 0.55)
        phone.eulerAngles.x = -0.10
        scene.rootNode.addChildNode(phone)

        let screen = SCNPlane(width: 0.76, height: 1.38)
        screen.firstMaterial?.diffuse.contents = sceneBackground
        let screenNode = SCNNode(geometry: screen)
        screenNode.position = SCNVector3(0, 0, 0.078)
        phone.addChildNode(screenNode)

        let chip = SCNBox(width: 0.28, height: 0.28, length: 0.035, chamferRadius: 0.035)
        chip.firstMaterial?.diffuse.contents = accent
        chip.firstMaterial?.emission.contents = accent
        let chipNode = SCNNode(geometry: chip)
        chipNode.position = SCNVector3(0, 0, 0.105)
        phone.addChildNode(chipNode)
        let glow = SCNAction.sequence([
            .fadeOpacity(to: 0.45, duration: 0.42),
            .fadeOpacity(to: 1.0, duration: 0.42)
        ])
        chipNode.runAction(.repeatForever(glow))
    }

    /// A deliberately simplified moving figure connects phone motion to a walking event.
    /// It is an explanatory animation, not a biomechanical or live-data avatar.
    private func addWalker(to scene: SCNScene, animated: Bool) {
        let walker = SCNNode()
        walker.position = SCNVector3(-2.8, -0.55, -0.9)
        scene.rootNode.addChildNode(walker)

        let torso = SCNCapsule(capRadius: 0.17, height: 0.62)
        torso.firstMaterial?.diffuse.contents = accent
        let torsoNode = SCNNode(geometry: torso)
        torsoNode.position = SCNVector3(0, 0.48, 0)
        walker.addChildNode(torsoNode)

        let head = SCNSphere(radius: 0.16)
        head.firstMaterial?.diffuse.contents = primary
        let headNode = SCNNode(geometry: head)
        headNode.position = SCNVector3(0, 0.94, 0)
        walker.addChildNode(headNode)

        func limb(_ position: SCNVector3, length: CGFloat, radius: CGFloat,
                  color: UIColor, phase: Double) {
            let pivot = SCNNode()
            pivot.position = position
            let shape = SCNCapsule(capRadius: radius, height: length)
            shape.firstMaterial?.diffuse.contents = color
            let segment = SCNNode(geometry: shape)
            segment.position = SCNVector3(0, -length / 2, 0)
            pivot.addChildNode(segment)
            walker.addChildNode(pivot)

            if animated {
                let forward = SCNAction.rotateTo(x: 0, y: 0, z: 0.42, duration: 0.38)
                let backward = SCNAction.rotateTo(x: 0, y: 0, z: -0.42, duration: 0.38)
                let cycle = SCNAction.sequence([forward, backward])
                pivot.runAction(.repeatForever(.sequence([
                    .wait(duration: phase), cycle
                ])))
            }
        }

        limb(SCNVector3(-0.23, 0.68, 0), length: 0.48, radius: 0.07,
             color: primary, phase: 0.0)
        limb(SCNVector3(0.23, 0.68, 0), length: 0.48, radius: 0.07,
             color: primary, phase: 0.38)
        limb(SCNVector3(-0.12, 0.20, 0), length: 0.58, radius: 0.085,
             color: accent, phase: 0.0)
        limb(SCNVector3(0.12, 0.20, 0), length: 0.58, radius: 0.085,
             color: accent, phase: 0.38)

        if animated {
            let forward = SCNAction.move(to: SCNVector3(2.8, -0.55, -0.9), duration: 4.0)
            forward.timingMode = .easeInEaseOut
            let backward = SCNAction.move(to: SCNVector3(-2.8, -0.55, -0.9), duration: 4.0)
            backward.timingMode = .easeInEaseOut
            walker.runAction(.repeatForever(.sequence([forward, backward])))
            let bobUp = SCNAction.moveBy(x: 0, y: 0.06, z: 0, duration: 0.38)
            let bobDown = SCNAction.moveBy(x: 0, y: -0.06, z: 0, duration: 0.38)
            walker.runAction(.repeatForever(.sequence([bobUp, bobDown])))
        }
    }

    private func addGPSModel(to scene: SCNScene, animated: Bool) {
        // Schematic GNSS teaching model. Satellites are fixed for clarity;
        // animated signal pulses travel toward the phone receiver.
        let satellitePositions: [SCNVector3] = [
            SCNVector3(-3.0, 2.2, -0.8), SCNVector3(-1.0, 2.8, -1.2),
            SCNVector3(1.4, 2.5, -1.0), SCNVector3(3.0, 1.8, -0.5)
        ]
        let receiver = SCNVector3(0, 0.18, 0.70)
        for (index, point) in satellitePositions.enumerated() {
            let satellite = SCNBox(width: 0.42, height: 0.10, length: 0.16, chamferRadius: 0.025)
            satellite.firstMaterial?.diffuse.contents = accent
            let node = SCNNode(geometry: satellite)
            node.position = point
            scene.rootNode.addChildNode(node)

            let panel = SCNBox(width: 0.22, height: 0.05, length: 0.32, chamferRadius: 0.01)
            panel.firstMaterial?.diffuse.contents = UIColor.systemBlue
            let leftPanel = SCNNode(geometry: panel)
            leftPanel.position = SCNVector3(-0.31, 0, 0)
            node.addChildNode(leftPanel)
            let rightPanel = SCNNode(geometry: panel)
            rightPanel.position = SCNVector3(0.31, 0, 0)
            node.addChildNode(rightPanel)

            addBeam(from: point, to: receiver, color: accent.withAlphaComponent(0.30), in: scene)
            let pulseGeometry = SCNSphere(radius: 0.075)
            pulseGeometry.firstMaterial?.diffuse.contents = accent
            pulseGeometry.firstMaterial?.emission.contents = accent
            let pulseNode = SCNNode(geometry: pulseGeometry)
            pulseNode.position = point
            scene.rootNode.addChildNode(pulseNode)
            if animated {
                let travel = SCNAction.move(to: receiver, duration: 1.1 + Double(index) * 0.18)
                let reset = SCNAction.move(to: point, duration: 0.01)
                pulseNode.runAction(.repeatForever(.sequence([travel, .wait(duration: 0.12), reset])))
            }
        }
        addLabelDot(at: receiver, color: accent, in: scene)

        // A route trace and a moving position marker explain that successive
        // fixes create a route; the route is not a step detector.
        let routePoints: [SCNVector3] = [
            SCNVector3(-2.8, -0.96, 1.0), SCNVector3(-1.8, -0.96, 0.7),
            SCNVector3(-0.7, -0.96, 1.15), SCNVector3(0.5, -0.96, 0.72),
            SCNVector3(1.6, -0.96, 1.05), SCNVector3(2.7, -0.96, 0.68)
        ]
        for index in 0..<(routePoints.count - 1) {
            addBeam(from: routePoints[index], to: routePoints[index + 1],
                    color: UIColor.systemBlue.withAlphaComponent(0.75), in: scene)
        }
        let markerGeometry = SCNSphere(radius: 0.11)
        markerGeometry.firstMaterial?.diffuse.contents = UIColor.systemBlue
        markerGeometry.firstMaterial?.emission.contents = UIColor.systemBlue
        let marker = SCNNode(geometry: markerGeometry)
        marker.position = routePoints[0]
        scene.rootNode.addChildNode(marker)
        if animated {
            let moves = routePoints.dropFirst().map { SCNAction.move(to: $0, duration: 0.65) }
            marker.runAction(.repeatForever(.sequence(moves + [SCNAction.move(to: routePoints[0], duration: 0.01)])))
        }
    }

    private func addElevationModel(to scene: SCNScene, animated: Bool) {
        // A relative elevation profile: the start is explicitly the 0 m baseline.
        // The moving marker follows the profile; no avatar intersects the terrain.
        let relativeHeights: [Float] = [0.0, 0.12, 0.28, 0.20, 0.42, 0.30, 0.08]
        let xPositions: [Float] = [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0]
        let baselineY: Float = -0.82
        let z: Float = -0.45

        let baselineStart = SCNVector3(-3.35, baselineY, z)
        let baselineEnd = SCNVector3(3.35, baselineY, z)
        addBeam(from: baselineStart, to: baselineEnd,
                color: UIColor.systemGray.withAlphaComponent(0.85), in: scene)
        // Vertical zero marker at the beginning of the profile.
        addBeam(from: SCNVector3(-3.25, baselineY, z),
                to: SCNVector3(-3.25, baselineY + 1.05, z), color: accent, in: scene)
        addLabelDot(at: SCNVector3(-3.25, baselineY, z), color: accent, in: scene)

        var profilePoints: [SCNVector3] = []
        for index in relativeHeights.indices {
            let point = SCNVector3(xPositions[index], baselineY + relativeHeights[index], z)
            profilePoints.append(point)
            let stemTop = SCNVector3(xPositions[index], point.y, z)
            addBeam(from: SCNVector3(xPositions[index], baselineY, z), to: stemTop,
                    color: UIColor.systemGray.withAlphaComponent(0.45), in: scene)
            let markerGeometry = SCNSphere(radius: 0.075)
            markerGeometry.firstMaterial?.diffuse.contents = accent
            markerGeometry.firstMaterial?.emission.contents = accent
            let sample = SCNNode(geometry: markerGeometry)
            sample.position = point
            scene.rootNode.addChildNode(sample)
        }
        for index in 0..<(profilePoints.count - 1) {
            addBeam(from: profilePoints[index], to: profilePoints[index + 1], color: accent, in: scene)
        }

        let cursorGeometry = SCNSphere(radius: 0.13)
        cursorGeometry.firstMaterial?.diffuse.contents = UIColor.systemBlue
        cursorGeometry.firstMaterial?.emission.contents = UIColor.systemBlue
        let cursor = SCNNode(geometry: cursorGeometry)
        cursor.position = profilePoints[0]
        scene.rootNode.addChildNode(cursor)
        if animated {
            let moves = profilePoints.dropFirst().map { SCNAction.move(to: $0, duration: 0.8) }
            cursor.runAction(.repeatForever(.sequence(moves + [SCNAction.move(to: profilePoints[0], duration: 0.01)])))
        }
    }

    private func addMotionModel(to scene: SCNScene, animated: Bool) {
        // Three orthogonal axes represent the accelerometer's X, Y and Z measurements.
        addAxis(from: SCNVector3(-2.25, 0.05, 0.55), to: SCNVector3(2.35, 0.05, 0.55),
                color: UIColor.systemRed, in: scene)
        addAxis(from: SCNVector3(0, -1.0, 0.55), to: SCNVector3(0, 2.0, 0.55),
                color: UIColor.systemGreen, in: scene)
        addAxis(from: SCNVector3(0, 0.05, -1.9), to: SCNVector3(0, 0.05, 2.0),
                color: UIColor.systemBlue, in: scene)
        addLabelDot(at: SCNVector3(2.45, 0.05, 0.55), color: UIColor.systemRed, in: scene)
        addLabelDot(at: SCNVector3(0, 2.1, 0.55), color: UIColor.systemGreen, in: scene)
        addLabelDot(at: SCNVector3(0, 0.05, 2.1), color: UIColor.systemBlue, in: scene)
        if animated {
            let sensorPulse = SCNSphere(radius: 0.12)
            sensorPulse.firstMaterial?.diffuse.contents = accent
            sensorPulse.firstMaterial?.emission.contents = accent
            let pulse = SCNNode(geometry: sensorPulse)
            pulse.position = SCNVector3(0, 0, 0.55)
            scene.rootNode.addChildNode(pulse)
            pulse.runAction(.repeatForever(.sequence([
                .scale(to: 1.8, duration: 0.45), .scale(to: 0.8, duration: 0.45)
            ])))
        }
    }

    private func addCadenceModel(to scene: SCNScene, animated: Bool) {
        // Alternating footfall pads and pulse rings illustrate step timing, not anatomy.
        for index in 0..<8 {
            let x = Float(index) * 0.82 - 2.85
            let z: Float = index.isMultiple(of: 2) ? 1.35 : 2.05
            let pad = SCNBox(width: 0.48, height: 0.10, length: 0.72, chamferRadius: 0.12)
            pad.firstMaterial?.diffuse.contents = index.isMultiple(of: 2) ? accent : UIColor.systemBlue
            let node = SCNNode(geometry: pad)
            node.position = SCNVector3(x, -0.86, z)
            scene.rootNode.addChildNode(node)

            let ring = SCNTorus(ringRadius: 0.28, pipeRadius: 0.025)
            ring.firstMaterial?.diffuse.contents = index.isMultiple(of: 2) ? accent : UIColor.systemBlue
            ring.firstMaterial?.emission.contents = ring.firstMaterial?.diffuse.contents
            let ringNode = SCNNode(geometry: ring)
            ringNode.position = SCNVector3(x, -0.76, z)
            scene.rootNode.addChildNode(ringNode)
            if animated {
                let delay = Double(index) * 0.12
                ringNode.runAction(.repeatForever(.sequence([
                    .wait(duration: delay),
                    .scale(to: 1.35, duration: 0.45),
                    .scale(to: 0.82, duration: 0.45)
                ])))
            }
        }
    }

    private func addBeam(from start: SCNVector3, to end: SCNVector3, color: UIColor, in scene: SCNScene) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let dz = end.z - start.z
        let length = sqrt(dx * dx + dy * dy + dz * dz)
        let cylinder = SCNCylinder(radius: 0.018, height: CGFloat(length))
        cylinder.firstMaterial?.diffuse.contents = color
        cylinder.firstMaterial?.emission.contents = color
        let node = SCNNode(geometry: cylinder)
        node.position = SCNVector3((start.x + end.x) / 2, (start.y + end.y) / 2, (start.z + end.z) / 2)
        node.look(at: end, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0))
        scene.rootNode.addChildNode(node)
    }

    private func addAxis(from start: SCNVector3, to end: SCNVector3, color: UIColor, in scene: SCNScene) {
        addBeam(from: start, to: end, color: color, in: scene)
        addLabelDot(at: end, color: color, in: scene)
    }

    private func addLabelDot(at position: SCNVector3, color: UIColor, in scene: SCNScene) {
        let sphere = SCNSphere(radius: 0.09)
        sphere.firstMaterial?.diffuse.contents = color
        sphere.firstMaterial?.emission.contents = color
        let node = SCNNode(geometry: sphere)
        node.position = position
        scene.rootNode.addChildNode(node)
    }
}

struct UserGuideView: View {
    private let steps: [(String, String, String)] = [
        ("1. Prepare your phone", "Allow Motion & Fitness and Location access when prompted. Keep the phone in a consistent pocket or position for comparable walking sessions.", "iphone"),
        ("2. Choose a suitable activity", "GaitSense focuses on walking analysis. Cycling and other activities can produce speed and GPS data, but step cadence and step-interval CV may be irrelevant.", "figure.walk"),
        ("3. Start recording", "Open Record, review the live GPS preview, then start a session. Walk outdoors for a stable GPS signal. You can pause and resume if needed.", "record.circle"),
        ("4. Finish and save", "Stop the session and confirm saving. Open History to check that the walk, route and calculated metrics were stored.", "checkmark.circle"),
        ("5. Explore your route", "Use Map to inspect saved routes. You can zoom, pan and select a session to review its route and pauses.", "map"),
        ("6. Understand the charts", "Open Insights and tap a bar or point to inspect the exact session. Compare trends across walks rather than treating one result as a diagnosis.", "chart.xyaxis.line"),
        ("7. Review data quality", "GPS accuracy, altitude noise, phone placement and short sessions affect estimates. Repeat a route under similar conditions for a fair comparison.", "checkmark.seal")
    ]

    var body: some View {
        List {
            Section {
                Text("A quick walkthrough of the main GaitSense workflow, from permissions to interpreting your results.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Section("Getting started") {
                ForEach(steps, id: \.0) { step in
                    HStack(alignment: .top, spacing: 13) {
                        Image(systemName: step.2)
                            .font(.title3)
                            .foregroundStyle(GaitTheme.mint)
                            .frame(width: 30)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(step.0).font(.headline)
                            Text(step.1).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            Section("A note about interpretation") {
                Text("GaitSense is a learning and activity-analysis prototype. Its measurements are estimates and should not be used for medical decisions. Step-based metrics are intended for walking sessions with reliable step detection.")
                    .font(.subheadline)
            }
        }
        .navigationTitle("User guide")
        .navigationBarTitleDisplayMode(.inline)
    }
}
