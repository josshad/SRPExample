//
//  ContentView.swift
//  SRPServer
//
//  Created by Danila Gusev on 29.09.2025.
//

import SwiftUI

struct ContentView: View {
    @State var viewModel = ContentViewModel()
    
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(
                    {
                        switch viewModel.status {
                        case .idle: Color.gray
                        case .started: Color.green
                        case .failure: Color.red
                        }
                    }()
                )

            Text(viewModel.statusText)
                .multilineTextAlignment(.center)
                .padding()

            if viewModel.status == .started {
                ScrollView(.vertical) {
                    LazyVStack(
                        alignment: .leading,
                        spacing: 1,
                        pinnedViews: .sectionHeaders
                    ) {
                        Section(
                            content: {
                                ForEach(Array(viewModel.acceptedRequests.enumerated()), id: \.offset) { offset, value in
                                    makeRow("\(offset)", value.0, value.1)
                                }
                            },
                            header: {
                                makeRow("#", "METOD", "PATH")
                                    .background(Color.black)
                            }
                        )
                    }
                }
                .background(Color.black)
            }
            Spacer(minLength: 32)

            Button(viewModel.status == .started ? "Stop" : "Start", action: {
                viewModel.toggleConnection()
            })
        }
        .padding()
    }

    private func makeRow(_ t1: String, _ t2: String, _ t3: String) -> some View {
        HStack(alignment: .center, spacing: 5) {
            Text(t1)
                .frame(width: 20)
            Text(t2)
                .frame(width: 50)

            Text(t3)

            Spacer()
        }
    }
}

#Preview {
    ContentView()
}
