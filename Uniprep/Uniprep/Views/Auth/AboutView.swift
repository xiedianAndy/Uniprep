//
//  AboutView.swift
//  Uniprep
//

import SwiftUI

/// 关于页（占位页）
struct AboutView: View {
    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "-"
        return "\(version) (\(build))"
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Uniprep")
                            .font(.headline)
                        Text("版本 \(versionText)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }

            Section(header: Text("协议")) {
                NavigationLink {
                    Text("隐私政策（占位页）")
                        .foregroundColor(.secondary)
                        .navigationTitle("隐私政策")
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Text("隐私政策")
                }

                NavigationLink {
                    Text("用户协议（占位页）")
                        .foregroundColor(.secondary)
                        .navigationTitle("用户协议")
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Text("用户协议")
                }
            }
        }
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationView { AboutView() }
}

