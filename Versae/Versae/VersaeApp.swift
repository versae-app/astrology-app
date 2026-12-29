//
//  VersaeApp.swift
//  Versae
//
//  Created by Luke Han on 12/27/26.
//

import SwiftUI

@main
struct VersaeApp: App {
    @State private var model: AppModel = {
        let client = SupabaseConfig.makeClient()
        return AppModel(auth: SupabaseAuthService(client: client), profiles: SupabaseProfileStore(client: client))
    }()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
                .task { await model.start() }
                .onOpenURL { url in
                    Task { await model.openSignInLink(url) }
                }
        }
    }
}
