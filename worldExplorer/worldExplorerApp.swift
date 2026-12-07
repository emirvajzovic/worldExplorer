//
//  worldExplorerApp.swift
//  worldExplorer
//
//  Created by Emir Vajzović on 7. 12. 2026..
//

import SwiftUI
import CoreData

@main
struct worldExplorerApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
