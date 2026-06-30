import Testing
import Foundation
@testable import CryptoService

struct CryptoServiceTests {

    struct MockRandomProvider: RandomProvider {
        private let value: UInt8
        init(value: UInt8) {
            self.value = value
        }

        func generateRandomBytes(length: Int) -> Data? {
            Data(repeating: value, count: length)
        }
    }

    @Test func sessionKeyGeneration() async throws {
        //: given
        let randomProvider = MockRandomProvider(value: 0xfa)
        let service = CryptoService(randomProvider: randomProvider)
        let password = "Dummy password".data(using: .utf8)!
        let salt = "Dummy Salt".data(using: .utf8)!
        let v = service.generateVerifier(password: password, salt: salt)

        //: when
        let a = service.generateSmallA()
        let A = service.generateBigA(from: a)

        let b = service.generateSmallA()
        let B = service.generateBigB(with: b, verifier: v)

        let clientSession = service.generateSessionKey(clientPrivateKey: a, serverOpenKey: B, salt: salt, password: password)
        let serverSession = service.generateSessionKey(serverPrivateKey: b, clientOpenKey: A, verifier: v)

        //: when
        #expect(clientSession == serverSession)
    }

}
