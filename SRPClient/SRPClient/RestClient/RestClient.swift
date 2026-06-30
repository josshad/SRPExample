import Foundation
import Combine

protocol RestClient {
  func get<T: Decodable>(_ path: String) -> AnyPublisher<T, Error>
  func post<T: Encodable, U: Decodable>(_ path: String, body: T) -> AnyPublisher<U, Error>
}

final class RestClientImpl: RestClient {
  private enum Method: String {
    case get = "GET"
    case post = "POST"
  }

  private let baseURL: URL
  private let session: URLSession

  init(baseURL: URL = URL(string: "http://localhost:51235")!, session: URLSession = .shared) {
    self.baseURL = baseURL
    self.session = session
  }

  func get<T: Decodable>(_ path: String) -> AnyPublisher<T, Error> {
    let url = baseURL.appendingPathComponent(path)
    var request = URLRequest(url: url)
    request.httpMethod = Method.get.rawValue

    return session.dataTaskPublisher(for: request)
      .tryMap { output in
        try RestClientImpl.validate(output.response)
        return output.data
      }
      .decode(type: T.self, decoder: JSONDecoder())
      .receive(on: DispatchQueue.main)
      .eraseToAnyPublisher()
  }

  func post<T: Encodable, U: Decodable>(_ path: String, body: T) -> AnyPublisher<U, Error> {
    let url = baseURL.appendingPathComponent(path)
    var request = URLRequest(url: url)
    request.httpMethod = Method.post.rawValue
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    do {
      request.httpBody = try JSONEncoder().encode(body)
    } catch {
      return Fail(error: error).eraseToAnyPublisher()
    }

    return session.dataTaskPublisher(for: request)
      .tryMap { output in
        try RestClientImpl.validate(output.response)
        return output.data
      }
      .decode(type: U.self, decoder: JSONDecoder())
      .receive(on: DispatchQueue.main)
      .eraseToAnyPublisher()
  }

  private static func validate(_ response: URLResponse) throws {
    guard let httpResponse = response as? HTTPURLResponse,
          (200..<300).contains(httpResponse.statusCode) else {
      throw URLError(.badServerResponse)
    }
  }
}
