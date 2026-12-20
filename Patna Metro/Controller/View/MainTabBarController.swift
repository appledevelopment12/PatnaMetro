//
//  MainTabBarController.swift
//  Patna Metro
//
//  Five tabs: Home · Plan · Map · Stations · Settings
//

import UIKit

final class MainTabBarController: UITabBarController {

    enum Tab: Int { case home, plan, explore, map, settings }

    override func viewDidLoad() {
        super.viewDidLoad()

        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundColor = .white
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
        tabBar.tintColor = Theme.navy
        tabBar.unselectedItemTintColor = Theme.textMuted

        viewControllers = [
            wrap(HomeVC(), title: L.s("tab.home"), symbol: "house"),
            wrap(PlanYourJournyVC(), title: L.s("tab.plan"), symbol: "point.topleft.down.to.point.bottomright.curvepath"),
            wrap(ExploreVC(), title: L.s("tab.explore"), symbol: "safari"),
            wrap(MetroMapVC(), title: L.s("tab.map"), symbol: "map"),
            wrap(SettingsVC(), title: L.s("tab.settings"), symbol: "gearshape")
        ]
    }

    private func wrap(_ vc: UIViewController, title: String, symbol: String) -> UINavigationController {
        let nav = PMNavigationController(rootViewController: vc)
        nav.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), selectedImage: UIImage(systemName: symbol + ".fill") ?? UIImage(systemName: symbol))
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Theme.background
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: Theme.navy, .font: Theme.font(17, .semibold, rounded: true)]
        appearance.largeTitleTextAttributes = [.foregroundColor: Theme.navy, .font: Theme.font(30, .bold, rounded: true)]
        nav.navigationBar.standardAppearance = appearance
        nav.navigationBar.scrollEdgeAppearance = appearance
        nav.navigationBar.tintColor = Theme.navy
        return nav
    }

    /// Switch tab, and optionally get its root view controller to configure it.
    func selectTab(_ tab: Tab) {
        selectedIndex = tab.rawValue
        (selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
    }

    func root<T: UIViewController>(of tab: Tab, as type: T.Type) -> T? {
        (viewControllers?[tab.rawValue] as? UINavigationController)?.viewControllers.first as? T
    }
}

/// Lets each screen choose its own status bar colour (white text on navy headers).
final class PMNavigationController: UINavigationController {
    override var childForStatusBarStyle: UIViewController? { topViewController }
}
