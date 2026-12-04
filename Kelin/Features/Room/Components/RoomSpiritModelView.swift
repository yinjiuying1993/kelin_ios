import SceneKit
import SwiftUI
import UIKit

final class RoomSpiritSceneView: SCNView {
    var onLayout: (() -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        applyTransparentBackdrop()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applyTransparentBackdrop()
        onLayout?()
    }

    func applyTransparentBackdrop() {
        backgroundColor = .clear
        isOpaque = false
        layer.isOpaque = false
        clipsToBounds = true
    }
}

enum SpiritModelResource {
    /// 三个阶段共用这一只静态模型。资源缺失时房间继续用阶段图。
    static var bundleURL: URL? {
        Bundle.main.url(forResource: "Spirit", withExtension: "usdz")
            ?? Bundle.main.url(forResource: "Spirit", withExtension: "usdz", subdirectory: "Models")
    }
}

/// 房间中央精灵的非 AR 展示。点击由外层按钮处理。
struct RoomSpiritModelView: UIViewRepresentable {
    var onLoaded: () -> Void
    var onFailed: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> RoomSpiritSceneView {
        let view = RoomSpiritSceneView(frame: .zero)
        view.isAccessibilityElement = false
        view.backgroundColor = .clear
        view.isOpaque = false
        view.scene = SCNScene()
        view.scene?.background.contents = UIColor.clear
        view.allowsCameraControl = false
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = .multisampling4X
        view.applyTransparentBackdrop()
        view.onLayout = { [weak coordinator = context.coordinator] in
            coordinator?.reframeIfNeeded()
        }
        context.coordinator.attach(view)
        return view
    }

    func updateUIView(_ uiView: RoomSpiritSceneView, context: Context) {
        context.coordinator.onLoaded = onLoaded
        context.coordinator.onFailed = onFailed
        uiView.onLayout = { [weak coordinator = context.coordinator] in
            coordinator?.reframeIfNeeded()
        }
    }

    @MainActor
    final class Coordinator {
        var onLoaded: () -> Void = {}
        var onFailed: () -> Void = {}

        private weak var view: RoomSpiritSceneView?
        private weak var camera: SCNNode?
        private weak var model: SCNNode?
        private var modelExtents = SCNVector3Zero
        private var lastViewSize: CGSize = .zero
        private var didReport = false
        private var didStartLoad = false

        func attach(_ view: RoomSpiritSceneView) {
            self.view = view
            guard !didStartLoad else { return }
            didStartLoad = true
            guard let url = SpiritModelResource.bundleURL else {
                reportFailure()
                return
            }
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    self?.loadSynchronously(url)
                }
            }
        }

        func reframeIfNeeded() {
            guard let view, model != nil, camera != nil else { return }
            let size = view.bounds.size
            guard size.width > 1, size.height > 1 else { return }
            guard abs(size.width - lastViewSize.width) > 0.5
                    || abs(size.height - lastViewSize.height) > 0.5 else {
                return
            }
            lastViewSize = size
            applyCameraFraming(in: view)
        }

        private func loadSynchronously(_ url: URL) {
            guard let view else { return }
            do {
                let scene = try SCNScene(url: url, options: nil)
                install(scene, in: view)
                reportLoaded()
            } catch {
                reportFailure()
            }
        }

        private func install(_ sourceScene: SCNScene, in view: RoomSpiritSceneView) {
            let targetScene = SCNScene()
            targetScene.background.contents = UIColor.clear
            view.scene = targetScene

            let model = SCNNode()
            for child in sourceScene.rootNode.childNodes {
                model.addChildNode(child)
            }
            center(model)
            targetScene.rootNode.addChildNode(model)
            self.model = model

            let camera = SCNNode()
            camera.camera = SCNCamera()
            camera.camera?.fieldOfView = 35
            targetScene.rootNode.addChildNode(camera)
            targetScene.rootNode.camera = camera.camera
            view.pointOfView = camera
            self.camera = camera

            let key = SCNNode()
            key.light = SCNLight()
            key.light?.type = .directional
            key.light?.intensity = 1_000
            key.light?.color = UIColor(red: 140.0 / 255.0, green: 124.0 / 255.0, blue: 1, alpha: 1)
            key.position = SCNVector3(modelExtents.x, modelExtents.y, max(modelExtents.y, 1) * 2)
            key.look(at: SCNVector3(0, 0, 0))
            targetScene.rootNode.addChildNode(key)

            let ambient = SCNNode()
            ambient.light = SCNLight()
            ambient.light?.type = .ambient
            ambient.light?.intensity = 350
            ambient.light?.color = UIColor.white
            targetScene.rootNode.addChildNode(ambient)

            lastViewSize = .zero
            reframeIfNeeded()
        }

        private func center(_ node: SCNNode) {
            let bounds = node.boundingBox
            let center = SCNVector3(
                (bounds.min.x + bounds.max.x) * 0.5,
                (bounds.min.y + bounds.max.y) * 0.5,
                (bounds.min.z + bounds.max.z) * 0.5
            )
            modelExtents = SCNVector3(
                bounds.max.x - bounds.min.x,
                bounds.max.y - bounds.min.y,
                bounds.max.z - bounds.min.z
            )
            node.position = SCNVector3(-center.x, -center.y, -center.z)
        }

        private func applyCameraFraming(in view: RoomSpiritSceneView) {
            guard let camera else { return }
            let fieldOfView: CGFloat = 35
            camera.camera?.fieldOfView = fieldOfView
            let fov = Float(fieldOfView) * .pi / 180
            let width = max(view.bounds.width, 1)
            let height = max(view.bounds.height, 1)
            let viewAspect = Float(width / height)
            // 多留一点边，避免头脚贴边。
            let padding: Float = 1.28
            let halfHeight = max(modelExtents.y * 0.5 * padding, 0.01)
            let halfWidth = max(modelExtents.x * 0.5 * padding, 0.01)
            let distanceForHeight = halfHeight / tan(fov / 2)
            let distanceForWidth = halfWidth / (tan(fov / 2) * max(viewAspect, 0.01))
            let distance = max(distanceForHeight, distanceForWidth)
            camera.position = SCNVector3(0, -modelExtents.y * 0.02, distance)
            camera.look(at: SCNVector3(0, -modelExtents.y * 0.02, 0))
        }

        private func reportLoaded() {
            guard !didReport else { return }
            didReport = true
            onLoaded()
        }

        private func reportFailure() {
            guard !didReport else { return }
            didReport = true
            onFailed()
        }
    }
}
