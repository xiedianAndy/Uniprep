//
//  FocusSessionViewModel.swift
//  Uniprep
//
//  专注记录持久化
//

import Foundation
import Combine

final class FocusSessionViewModel: ObservableObject {
    @Published private(set) var sessions: [FocusSession] = []

    private let storageKey = "focusSessions_v1"

    init() {
        load()
    }

    func addSession(durationMinutes: Int, focusItem: String) {
        let session = FocusSession(durationMinutes: durationMinutes, focusItem: focusItem)
        sessions.insert(session, at: 0)
        save()
    }

    func recentSessions(limit: Int = 5) -> [FocusSession] {
        Array(sessions.prefix(limit))
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([FocusSession].self, from: data) else {
            sessions = []
            return
        }
        sessions = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(sessions) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
