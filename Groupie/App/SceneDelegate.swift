//
//  SceneDelegate.swift
//  Groupie
//
//  Created by boran barut on 18.10.2025.
//

import UIKit
import Photos

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let winScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: winScene)

        // Services + VM
        let library = PhotoLibraryService()
        let scanner = ScannerService()
        let persistence = PersistenceService()
        let homeVM = HomeViewModel(library: library, scanner: scanner, persistence: persistence)

        // VC
        let homeVC = HomeViewController()
        homeVC.configure(with: homeVM)

        let nav = UINavigationController(rootViewController: homeVC)
        nav.navigationBar.prefersLargeTitles = true
        
        // Configure navigation bar appearance
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .systemBackground
        appearance.titleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 17, weight: .semibold),
            .foregroundColor: UIColor.label
        ]
        appearance.largeTitleTextAttributes = [
            .font: UIFont.systemFont(ofSize: 34, weight: .bold),
            .foregroundColor: UIColor.label
        ]
        
        nav.navigationBar.standardAppearance = appearance
        nav.navigationBar.scrollEdgeAppearance = appearance
        nav.navigationBar.compactAppearance = appearance
        
        window.rootViewController = nav
        window.makeKeyAndVisible()
        self.window = window
    }
}
