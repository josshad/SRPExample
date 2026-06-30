import SwiftUI

struct ContentView: View {
    @State private var viewModel = ContentViewModel()
    @State private var passcode: String = ""
    @State private var login: String = ""

    var body: some View {
        Group {
            switch viewModel.status {
            case .unknown:
                welcomeView
            case .setPasscode:
                setPasscodeView
            case .enterPasscode:
                passwordView
            case .loggedIn:
                authorizedView
            }
        }
        .alert(
            viewModel.error ?? "",
            isPresented: .init(
                get: { viewModel.error != nil },
                set: { _ in viewModel.error = nil }
            ),
            actions: {

            }
        )
    }

    private var welcomeView: some View {
        VStack {
            Spacer()
            Text("Welcome, stranger. Enter your login")
                .padding()

            TextField("Login", text: $login)
                .textFieldStyle(.roundedBorder)
                .padding()

            Spacer()
            makeButton("Start") {
                if !login.isEmpty {
                    viewModel.authenticate(name: login)
                }
                login = ""
            }
        }
    }

    private var setPasscodeView: some View {
        VStack {
            Spacer()
            Text("Setup your password")
                .padding()

            SecureField("Password", text: $passcode)
                .padding()
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)

            Spacer()
            makeButton("Register") {
                if !passcode.isEmpty {
                    viewModel.setPasscode(passcode: passcode)
                }
                passcode = ""
            }
        }
    }

    private var passwordView: some View {
        VStack {
            Spacer()
            Text("Hello, user")
                .foregroundStyle(.brown)
                .padding()

            TextField("Login", text: $login)
                .textFieldStyle(.roundedBorder)
                .padding()

            SecureField("Password", text: $passcode)
                .padding()
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    viewModel.login(login: login, passcode: passcode)
                    passcode = ""
                }

            Spacer()

            makeButton("Login") {
                viewModel.login(login: login, passcode: passcode)
            }

            makeButton("Logout") {
                viewModel.logout()
                login = ""
                passcode = ""
            }
        }
    }

    private var authorizedView: some View {
        VStack {
            makeButton("Logout") {
                viewModel.logout()
                login = ""
                passcode = ""
            }

            Spacer()
            Text("🍾")
                .font(.system(size: 80))
            Spacer()
        }
    }

    private func makeButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title) {
            action()
        }
        .padding()
        .background(Color.blue)
        .foregroundColor(.white)
        .cornerRadius(10)
    }
}

#Preview {
    ContentView()
}
