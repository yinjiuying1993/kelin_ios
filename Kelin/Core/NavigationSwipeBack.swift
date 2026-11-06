import ObjectiveC
import UIKit

/// 自定义顶栏会隐藏系统返回按钮，UIKit 因此关掉侧滑返回。
/// 这里把系统的边缘返回手势重新接上，并避免在根页面触发。
@MainActor
enum NavigationSwipeBack {
    static func install() {
        Hook.install()
    }

    fileprivate static func callOriginalAppear(_ controller: UIViewController, animated: Bool) {
        Hook.originalAppear?(controller, #selector(UIViewController.viewDidAppear(_:)), animated)
    }

    fileprivate static func callOriginalLayout(_ navigation: UINavigationController) {
        Hook.originalLayout?(navigation, #selector(UINavigationController.viewDidLayoutSubviews))
    }

    private typealias AppearIMP = @convention(c) (UIViewController, Selector, Bool) -> Void
    private typealias LayoutIMP = @convention(c) (UINavigationController, Selector) -> Void

    @MainActor
    private enum Hook {
        static var originalAppear: AppearIMP?
        static var originalLayout: LayoutIMP?
        static var didInstall = false

        static func install() {
            guard !didInstall else { return }
            didInstall = true
            swizzleAppear()
            swizzleLayout()
        }

        private static func swizzleAppear() {
            let controllerClass: AnyClass = UIViewController.self
            let originalSelector = #selector(UIViewController.viewDidAppear(_:))
            let swizzledSelector = #selector(UIViewController.kelin_viewDidAppear(_:))
            guard
                let originalMethod = class_getInstanceMethod(controllerClass, originalSelector),
                let swizzledMethod = class_getInstanceMethod(controllerClass, swizzledSelector)
            else { return }
            originalAppear = unsafeBitCast(method_getImplementation(originalMethod), to: AppearIMP.self)
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }

        private static func swizzleLayout() {
            let controllerClass: AnyClass = UINavigationController.self
            let originalSelector = #selector(UINavigationController.viewDidLayoutSubviews)
            let swizzledSelector = #selector(UINavigationController.kelin_viewDidLayoutSubviews)
            guard
                let originalMethod = class_getInstanceMethod(controllerClass, originalSelector),
                let swizzledMethod = class_getInstanceMethod(controllerClass, swizzledSelector)
            else { return }
            originalLayout = unsafeBitCast(method_getImplementation(originalMethod), to: LayoutIMP.self)
            method_exchangeImplementations(originalMethod, swizzledMethod)
        }
    }
}

extension UIViewController {
    @objc func kelin_viewDidAppear(_ animated: Bool) {
        NavigationSwipeBack.callOriginalAppear(self, animated: animated)
        guard let navigationController else { return }
        navigationController.kelin_enableInteractivePop()
        Task { @MainActor in
            navigationController.kelin_enableInteractivePop()
        }
    }
}

extension UINavigationController {
    @objc func kelin_viewDidLayoutSubviews() {
        NavigationSwipeBack.callOriginalLayout(self)
        kelin_enableInteractivePop()
    }

    func kelin_enableInteractivePop() {
        guard let gesture = interactivePopGestureRecognizer else { return }
        switch gesture.state {
        case .began, .changed:
            return
        default:
            break
        }

        let proxy = NavigationPopGestureProxy.shared
        if gesture.delegate !== proxy {
            proxy.retainOriginal(gesture.delegate, for: self)
            gesture.delegate = proxy
        }
        let canPop = viewControllers.count > 1
        if gesture.isEnabled != canPop {
            gesture.isEnabled = canPop
        }
    }
}

@MainActor
final class NavigationPopGestureProxy: NSObject, UIGestureRecognizerDelegate {
    static let shared = NavigationPopGestureProxy()

    private let originals = NSMapTable<UINavigationController, AnyObject>.weakToStrongObjects()

    func retainOriginal(_ delegate: (any UIGestureRecognizerDelegate)?, for navigation: UINavigationController) {
        guard let delegate else { return }
        let object = delegate as AnyObject
        guard object !== self else { return }
        originals.setObject(object, forKey: navigation)
    }

    nonisolated func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        MainActor.assumeIsolated {
            beginAllowed(gestureRecognizer)
        }
    }

    private func beginAllowed(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigation = navigationController(from: gestureRecognizer) else { return false }
        guard navigation.viewControllers.count > 1, navigation.transitionCoordinator == nil else {
            return false
        }

        if let original = originals.object(forKey: navigation) as? any UIGestureRecognizerDelegate,
           original.gestureRecognizerShouldBegin?(gestureRecognizer) == true {
            return true
        }

        let top = navigation.topViewController
        let hidesSystemBack = top?.navigationItem.hidesBackButton == true || navigation.isNavigationBarHidden
        return hidesSystemBack
    }

    private func navigationController(from gestureRecognizer: UIGestureRecognizer) -> UINavigationController? {
        var responder: UIResponder? = gestureRecognizer.view
        while let current = responder {
            if let navigation = current as? UINavigationController {
                return navigation
            }
            responder = current.next
        }
        return nil
    }
}
