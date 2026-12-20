//
//  AppDelegate.swift
//  Patna Metro
//
//  Created by Rohit on 20/09/25.
//

import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Watch connectivity; refresh stations whenever we come back online.
        NetworkMonitor.shared.start()
        NotificationCenter.default.addObserver(forName: .networkStatusChanged, object: nil, queue: .main) { note in
            guard (note.object as? Bool) == true else { return }
            Task { @MainActor in await StationRepository.shared.refresh() }
        }

        // Load live station + places data in the background. App works offline with bundled data meanwhile.
        Task { @MainActor in
            await StationRepository.shared.refresh()
            await PlaceRepository.shared.refresh()
        }
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }


}
extension UIApplication {
    func topMostViewController(base: UIViewController? = nil) -> UIViewController? {
        let baseVC = base ?? connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController
        
        if let nav = baseVC as? UINavigationController {
            return topMostViewController(base: nav.visibleViewController)
        } else if let tab = baseVC as? UITabBarController {
            return topMostViewController(base: tab.selectedViewController)
        } else if let presented = baseVC?.presentedViewController {
            return topMostViewController(base: presented)
        }
        return baseVC
    }
}
