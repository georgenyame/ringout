import CoreGraphics
import Foundation
import SpriteKit

enum ControlKind {
    case arp
    case swing
}

/// The result of hit-testing a tap on the main screen.
enum RingoutHit {
    case brick(Int)
    case innerArea(CGPoint) // scene coordinates
    case arpControl(Int)
    case swingControl(Int)
    case none
}

final class RingoutScene: SKScene {
    weak var musicEngine: MusicEngine?
    var settings: SessionSettings?

    // Layout
    private var playCenter: CGPoint = .zero
    private var outerRadius: CGFloat = 0
    private var ringThickness: CGFloat = 9
    private var innerRadius: CGFloat = 0
    private var controlRadius: CGFloat = 0
    private let segmentSpan: CGFloat = (.pi * 2) / CGFloat(GameConfig.segmentCount)

    // Nodes
    private let contentNode = SKNode()
    private var segmentNodes: [SKShapeNode] = []
    private let innerCircleNode = SKShapeNode()
    private let ball = SKShapeNode(circleOfRadius: 4)
    private var brickNodes: [SKShapeNode] = []
    private var brickPositions: [CGPoint] = []

    // Controls: one arpeggio icon + one swing % per chord, spread under the ring.
    private var arpBars: [[SKShapeNode]] = []
    private var arpCenters: [CGPoint] = []
    private var arpFocusRings: [SKShapeNode] = []
    private var swingLabels: [SKLabelNode] = []
    private var swingCenters: [CGPoint] = []
    private var swingFocusRings: [SKShapeNode] = []

    // Ball motion
    private let ballRadius: CGFloat = 4
    private var prevAngle: CGFloat = .pi / 2
    private var targetAngle: CGFloat = -.pi / 2

    // Focus
    private var focusSlot: Int?
    private var focusKind: ControlKind?

    private var didSetup = false

    // MARK: - Lifecycle

    override func sceneDidLoad() {
        super.sceneDidLoad()
        backgroundColor = Palette.background
        scaleMode = .aspectFit
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size != .zero else { return }
        if !didSetup {
            didSetup = true
            buildScene()
        } else {
            rebuildLayout()
        }
    }

    override func update(_ currentTime: TimeInterval) {
        guard didSetup else { return }
        musicEngine?.tick(currentTime)
        updateBallPosition()
        checkBrickCollisions()
        refreshSegments()
        refreshControls()
    }

    // MARK: - Beat callback (wired from AppModel)

    func handleBeat(segment: Int) {
        prevAngle = targetAngle
        targetAngle = randomAngle(awayFrom: prevAngle)
        pulseBall()
        pulseSegment(segment)
    }

    // MARK: - Build

    private func buildScene() {
        layout()
        if contentNode.parent == nil {
            addChild(contentNode)
        }
        contentNode.position = playCenter
        buildSegments()
        buildInnerCircle()
        buildControls()
        configureBall()
    }

    private func rebuildLayout() {
        layout()
        contentNode.position = playCenter
        segmentNodes.forEach { $0.removeFromParent() }
        segmentNodes.removeAll()
        arpBars.flatMap { $0 }.forEach { $0.parent?.removeFromParent() }
        arpBars.removeAll()
        arpCenters.removeAll()
        arpFocusRings.removeAll()
        swingLabels.forEach { $0.removeFromParent() }
        swingLabels.removeAll()
        swingCenters.removeAll()
        swingFocusRings.forEach { $0.removeFromParent() }
        swingFocusRings.removeAll()
        buildSegments()
        buildInnerCircle()
        buildControls()
    }

    private func layout() {
        playCenter = .zero
        let side = min(size.width, size.height)
        outerRadius = side * 0.46
        innerRadius = outerRadius * 0.5
        controlRadius = (innerRadius + (outerRadius - ringThickness)) / 2
    }

    private func segmentCenterAngle(_ index: Int) -> CGFloat {
        // Segment 0 centered at the top, advancing clockwise.
        (.pi / 2) - CGFloat(index) * segmentSpan
    }

    private func buildSegments() {
        let gap: CGFloat = 0.07
        let midRadius = outerRadius - ringThickness / 2

        for i in 0..<GameConfig.segmentCount {
            let centerAngle = segmentCenterAngle(i)
            let half = segmentSpan / 2 - gap

            let path = CGMutablePath()
            path.addArc(
                center: .zero,
                radius: midRadius,
                startAngle: centerAngle - half,
                endAngle: centerAngle + half,
                clockwise: false
            )

            let node = SKShapeNode(path: path)
            node.lineWidth = ringThickness
            node.lineCap = .round
            node.strokeColor = Palette.segmentInactive
            node.zPosition = 1
            contentNode.addChild(node)
            segmentNodes.append(node)
        }
    }

    private func buildInnerCircle() {
        innerCircleNode.removeFromParent()
        let path = CGMutablePath()
        path.addArc(
            center: .zero,
            radius: innerRadius,
            startAngle: 0,
            endAngle: .pi * 2,
            clockwise: false
        )
        innerCircleNode.path = path
        innerCircleNode.position = .zero
        innerCircleNode.strokeColor = Palette.innerCircle
        innerCircleNode.lineWidth = 1.5
        innerCircleNode.fillColor = .clear
        innerCircleNode.zPosition = 0
        contentNode.addChild(innerCircleNode)
    }

    private func configureBall() {
        ball.removeFromParent()
        ball.fillColor = Palette.ball
        ball.strokeColor = .clear
        ball.zPosition = 6
        ball.position = PolarMath.point(angle: prevAngle, radius: innerRadius - ballRadius, center: .zero)
        contentNode.addChild(ball)
    }

    private func makeFocusRing() -> SKShapeNode {
        let ring = SKShapeNode(circleOfRadius: 14)
        ring.strokeColor = Palette.focus
        ring.lineWidth = 1.5
        ring.fillColor = .clear
        ring.alpha = 0
        ring.zPosition = 3
        return ring
    }

    private func buildControls() {
        for slot in 0..<GameConfig.chordCount {
            // Arp icon sits under the chord's first segment, swing % under the second.
            let arpCenter = PolarMath.point(angle: segmentCenterAngle(slot * 2), radius: controlRadius, center: .zero)
            let swingCenter = PolarMath.point(angle: segmentCenterAngle(slot * 2 + 1), radius: controlRadius, center: .zero)

            let container = SKNode()
            container.position = arpCenter
            container.zPosition = 4

            var bars: [SKShapeNode] = []
            for _ in 0..<4 {
                let bar = SKShapeNode()
                bar.fillColor = Palette.arpBar
                bar.strokeColor = .clear
                container.addChild(bar)
                bars.append(bar)
            }
            contentNode.addChild(container)

            let arpRing = makeFocusRing()
            arpRing.position = arpCenter
            contentNode.addChild(arpRing)

            let label = SKLabelNode(fontNamed: "Menlo")
            label.fontSize = 11
            label.fontColor = Palette.controlText
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.position = swingCenter
            label.zPosition = 4
            label.text = "0%"
            contentNode.addChild(label)

            let swingRing = makeFocusRing()
            swingRing.position = swingCenter
            contentNode.addChild(swingRing)

            arpBars.append(bars)
            arpCenters.append(arpCenter)
            arpFocusRings.append(arpRing)
            swingLabels.append(label)
            swingCenters.append(swingCenter)
            swingFocusRings.append(swingRing)
        }
    }

    // MARK: - Per-frame updates

    private func updateBallPosition() {
        let phase = CGFloat(musicEngine?.beatPhase ?? 0)
        let radius = innerRadius - ballRadius - 1
        let p0 = PolarMath.point(angle: prevAngle, radius: radius, center: .zero)
        let p1 = PolarMath.point(angle: targetAngle, radius: radius, center: .zero)
        ball.position = CGPoint(
            x: p0.x + (p1.x - p0.x) * phase,
            y: p0.y + (p1.y - p0.y) * phase
        )
    }

    private func checkBrickCollisions() {
        guard !brickNodes.isEmpty else { return }
        let hitDistance = ballRadius + 7
        for index in stride(from: brickNodes.count - 1, through: 0, by: -1) {
            let bp = brickPositions[index]
            if hypot(ball.position.x - bp.x, ball.position.y - bp.y) <= hitDistance {
                musicEngine?.kickAccent()
                consumeBrick(at: index)
            }
        }
    }

    private func refreshSegments() {
        let active = musicEngine?.currentSegment ?? 0
        for (i, node) in segmentNodes.enumerated() {
            if i == active {
                node.strokeColor = Palette.segmentActive
                node.lineWidth = ringThickness + 2
            } else {
                node.strokeColor = Palette.segmentInactive
                node.lineWidth = ringThickness
            }
        }
    }

    private func refreshControls() {
        guard let settings else { return }
        for slot in 0..<arpBars.count {
            let presetIndex = min(ArpeggioPreset.all.count - 1, max(0, settings.arpOrderIndex[slot]))
            let order = ArpeggioPreset.all[presetIndex].order
            let isFocusedArp = focusSlot == slot && focusKind == .arp
            let isFocusedSwing = focusSlot == slot && focusKind == .swing

            let barWidth: CGFloat = 3
            let spacing: CGFloat = 5
            let baseY: CGFloat = -8
            for (k, bar) in arpBars[slot].enumerated() {
                let level = CGFloat(order[k] + 1) // 1...4
                let height = 3 + level * 3
                let x = (CGFloat(k) - 1.5) * spacing
                bar.path = CGPath(
                    rect: CGRect(x: x - barWidth / 2, y: baseY, width: barWidth, height: height),
                    transform: nil
                )
                bar.fillColor = isFocusedArp ? Palette.focus : Palette.arpBar
            }
            arpFocusRings[slot].alpha = isFocusedArp ? 1 : 0

            swingLabels[slot].text = "\(settings.swingPercent[slot])%"
            swingLabels[slot].fontColor = isFocusedSwing ? Palette.focus : Palette.controlText
            swingFocusRings[slot].alpha = isFocusedSwing ? 1 : 0
        }
    }

    // MARK: - Ball helpers

    private func randomAngle(awayFrom angle: CGFloat) -> CGFloat {
        var candidate = CGFloat.random(in: 0..<(.pi * 2))
        var tries = 0
        while PolarMath.angularDistance(from: angle, to: candidate) < GameConfig.minTargetSeparation, tries < 8 {
            candidate = CGFloat.random(in: 0..<(.pi * 2))
            tries += 1
        }
        return candidate
    }

    private func pulseBall() {
        ball.removeAllActions()
        ball.setScale(1)
        ball.run(.sequence([
            .scale(to: 1.9, duration: 0.05),
            .scale(to: 1.0, duration: 0.18),
        ]))
    }

    private func pulseSegment(_ index: Int) {
        guard segmentNodes.indices.contains(index) else { return }
        let node = segmentNodes[index]
        node.removeAllActions()
        node.run(.sequence([
            .scale(to: 1.07, duration: 0.05),
            .scale(to: 1.0, duration: 0.15),
        ]))
    }

    // MARK: - Bricks

    func addBrick(at scenePoint: CGPoint) {
        guard brickNodes.count < GameConfig.maxBricks else { return }

        var point = scenePoint
        let radius = PolarMath.radius(for: scenePoint, center: .zero)
        let maxRadius = innerRadius - 12
        if radius > maxRadius {
            let angle = PolarMath.angle(for: scenePoint, center: .zero)
            point = PolarMath.point(angle: angle, radius: maxRadius, center: .zero)
        }

        let node = SKShapeNode(rectOf: CGSize(width: 16, height: 9), cornerRadius: 3)
        node.fillColor = Palette.brickColors[brickNodes.count % Palette.brickColors.count]
        node.strokeColor = .clear
        node.position = point
        node.zPosition = 3
        node.setScale(0.1)
        node.run(.scale(to: 1.0, duration: 0.12))
        contentNode.addChild(node)

        brickNodes.append(node)
        brickPositions.append(point)
    }

    func removeBrick(_ index: Int) {
        guard brickNodes.indices.contains(index) else { return }
        let node = brickNodes[index]
        node.run(.sequence([.fadeOut(withDuration: 0.1), .removeFromParent()]))
        brickNodes.remove(at: index)
        brickPositions.remove(at: index)
    }

    private func consumeBrick(at index: Int) {
        guard brickNodes.indices.contains(index) else { return }
        let node = brickNodes[index]
        node.run(.sequence([
            .scale(to: 1.3, duration: 0.05),
            .group([.fadeOut(withDuration: 0.08), .scale(to: 0.1, duration: 0.08)]),
            .removeFromParent(),
        ]))
        brickNodes.remove(at: index)
        brickPositions.remove(at: index)
    }

    // MARK: - Focus / hit-testing

    func setFocus(slot: Int?, kind: ControlKind?) {
        focusSlot = slot
        focusKind = kind
    }

    func hitTest(viewPoint: CGPoint, viewSize: CGSize) -> RingoutHit {
        let scenePoint = convertToScene(viewPoint, viewSize: viewSize)

        for (index, bp) in brickPositions.enumerated() {
            if hypot(scenePoint.x - bp.x, scenePoint.y - bp.y) <= 15 {
                return .brick(index)
            }
        }

        let controlTapRadius: CGFloat = 20
        for slot in 0..<arpCenters.count {
            if hypot(scenePoint.x - arpCenters[slot].x, scenePoint.y - arpCenters[slot].y) <= controlTapRadius {
                return .arpControl(slot)
            }
            if hypot(scenePoint.x - swingCenters[slot].x, scenePoint.y - swingCenters[slot].y) <= controlTapRadius {
                return .swingControl(slot)
            }
        }

        if PolarMath.radius(for: scenePoint, center: .zero) <= innerRadius {
            return .innerArea(scenePoint)
        }

        return .none
    }

    private func convertToScene(_ viewPoint: CGPoint, viewSize: CGSize) -> CGPoint {
        CGPoint(
            x: viewPoint.x - viewSize.width / 2,
            y: viewSize.height / 2 - viewPoint.y
        )
    }
}
