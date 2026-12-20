//
//  SceneDelegate.swift
//  Patna Metro
//
//  The app's UI is built in code now:
//  Splash (animated)  →  Language picker (first launch only)  →  Tabs.
//  Changing the language rebuilds the tabs so every screen updates.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.tintColor = Theme.navy
        window.overrideUserInterfaceStyle = .light   // colours are designed for light mode
        self.window = window

        let splash = SplashVC()
        splash.onFinish = { [weak self] in self?.showNextAfterSplash() }
        window.rootViewController = splash
        window.makeKeyAndVisible()

        NotificationCenter.default.addObserver(self, selector: #selector(languageChanged),
                                               name: .languageDidChange, object: nil)
    }

    private func showNextAfterSplash() {
        if LanguageManager.shared.hasChosenLanguage {
            setRoot(MainTabBarController())
        } else {
            let language = LanguageVC()
            language.onContinue = { [weak self] in self?.setRoot(MainTabBarController()) }
            setRoot(language)
        }
    }

    /// Rebuild the tabs in the new language, keeping the selected tab.
    @objc private func languageChanged() {
        guard let tabs = window?.rootViewController as? MainTabBarController else { return }
        let selected = tabs.selectedIndex
        let fresh = MainTabBarController()
        fresh.loadViewIfNeeded()
        fresh.selectedIndex = selected
        setRoot(fresh)
    }

    private func setRoot(_ vc: UIViewController) {
        guard let window else { return }
        window.rootViewController = vc
        UIView.transition(with: window, duration: 0.35, options: .transitionCrossDissolve, animations: nil)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Refresh station status when the app comes back to the foreground.
        Task { @MainActor in
            await StationRepository.shared.refresh()
            await PlaceRepository.shared.refresh()
        }
    }
}
