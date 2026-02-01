//
//  FocusSession.swift
//  Uniprep
//
//  专注记录模型
//

import Foundation

struct FocusSession: Codable, Identifiable {
    let id: UUID
    let date: Date
    let durationMinutes: Int
    let focusItem: String

    init(id: UUID = UUID(), date: Date = Date(), durationMinutes: Int, focusItem: String) {
        self.id = id
        self.date = date
        self.durationMinutes = durationMinutes
        self.focusItem = focusItem
    }
}
