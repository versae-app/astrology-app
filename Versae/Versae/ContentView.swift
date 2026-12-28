//
//  ContentView.swift
//  Versae
//
//  Created by Luke Han on 12/27/26.
//

import SwiftUI

struct ContentView: View {
    @State private var birthday = Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? .now

    private var sign: ZodiacSign { ZodiacSign.sign(for: birthday) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Your birthday") {
                    DatePicker("Birthday", selection: $birthday, in: ...Date.now, displayedComponents: .date)
                }

                Section("Your sign") {
                    VStack(spacing: 8) {
                        Text(sign.symbol)
                            .font(.system(size: 72))
                        Text(sign.name)
                            .font(.largeTitle.bold())
                        Text(sign.dateRange)
                            .foregroundStyle(.secondary)
                        Label(sign.element.name, systemImage: "sparkles")
                            .font(.headline)
                            .foregroundStyle(.tint)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                }
            }
            .navigationTitle("Versae")
        }
    }
}

#Preview {
    ContentView()
}
