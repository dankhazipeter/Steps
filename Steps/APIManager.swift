//
//  APIManager.swift
//  Steps
//
//  Created by Dankházi Péter on 2025. 08. 04..
//

import Foundation

struct StepSubmissionRequest: Codable {
    let email: String
    let date: String
    let steps: Int
    let password: String
}

struct StepSubmissionResponse: Codable {
    let success: Bool
    let message: String
    let data: StepSubmissionData?
    let error: String?
}

struct StepSubmissionData: Codable {
    let userId: String
    let date: String
    let steps: Int
    let points: Int
    let wasUpdated: Bool
}

struct LeaderboardResponse: Codable {
    let success: Bool
    let message: String
    let data: [LeaderboardEntry]
}

struct LeaderboardEntry: Codable {
    let name: String
    let points: Int
}

class APIManager: ObservableObject {
    static let shared = APIManager()
    private let baseURL = "https://lepes.dgm.hu"
    
    private init() {}
    
    // Submit step data to API
    func submitStepData(email: String, date: String, steps: Int) async throws -> StepSubmissionResponse {
        guard let url = URL(string: "\(baseURL)/api/steps") else {
            throw APIError.invalidURL
        }
        
        // Get API password from UserDefaults
        guard let apiPassword = UserDefaults.standard.string(forKey: "profile_api_password"),
              !apiPassword.isEmpty else {
            throw APIError.missingPassword
        }
        
        let request = StepSubmissionRequest(email: email, date: date, steps: steps, password: apiPassword)
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiPassword)", forHTTPHeaderField: "Authorization")
        
        do {
            urlRequest.httpBody = try JSONEncoder().encode(request)
        } catch {
            throw APIError.encodingError
        }
        
        do {
            let (data, response) = try await URLSession.shared.data(for: urlRequest)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            
            // Parse response regardless of status code to get error details
            let stepResponse = try JSONDecoder().decode(StepSubmissionResponse.self, from: data)
            
            // Check if the request was successful
            if httpResponse.statusCode == 200 {
                return stepResponse
            } else {
                // Return the parsed error response
                throw APIError.serverError(stepResponse.message, stepResponse.error)
            }
            
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }
    }
    
    // Submit today's and yesterday's step data
    func submitTodayAndYesterdayStepData(todaySteps: Int, yesterdaySteps: Int) async {
        guard let email = UserDefaults.standard.string(forKey: "profile_email"),
              !email.isEmpty else {
            print("No email configured, skipping API sync")
            return
        }
        
        guard let apiPassword = UserDefaults.standard.string(forKey: "profile_api_password"),
              !apiPassword.isEmpty else {
            print("No API password configured, skipping API sync")
            return
        }
        
        let today = getTodayDateString()
        let yesterday = getYesterdayDateString()
        
        // Submit today's data
        do {
            let todayResponse = try await submitStepData(email: email, date: today, steps: todaySteps)
            print("Successfully synced today's step data to API: \(todaySteps) steps for \(today)")
            if let data = todayResponse.data {
                print("Points earned: \(data.points), Was updated: \(data.wasUpdated)")
            }
        } catch {
            print("Error syncing today's step data to API: \(error)")
        }
        
        // Submit yesterday's data
        do {
            let yesterdayResponse = try await submitStepData(email: email, date: yesterday, steps: yesterdaySteps)
            print("Successfully synced yesterday's step data to API: \(yesterdaySteps) steps for \(yesterday)")
            if let data = yesterdayResponse.data {
                print("Points earned: \(data.points), Was updated: \(data.wasUpdated)")
            }
        } catch {
            print("Error syncing yesterday's step data to API: \(error)")
        }
    }
    
    // Get today's date in YYYY-MM-DD format
    private func getTodayDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    // Get yesterday's date in YYYY-MM-DD format
    private func getYesterdayDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        return formatter.string(from: yesterday)
    }
    
    // Fetch leaderboard data from API
    func fetchLeaderboard() async throws -> LeaderboardResponse {
        guard let url = URL(string: "\(baseURL)/api/leaderboard") else {
            throw APIError.invalidURL
        }
        
        // Get API password from UserDefaults
        guard let apiPassword = UserDefaults.standard.string(forKey: "profile_api_password"),
              !apiPassword.isEmpty else {
            throw APIError.missingPassword
        }
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "GET"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiPassword)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: urlRequest)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }
            
            if httpResponse.statusCode == 200 {
                let leaderboardResponse = try JSONDecoder().decode(LeaderboardResponse.self, from: data)
                return leaderboardResponse
            } else {
                throw APIError.serverError("Hiba a ranglista lekérésénél", nil)
            }
            
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }
    }
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case encodingError
    case invalidResponse
    case networkError(String)
    case serverError(String, String?)
    case missingPassword
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Érvénytelen URL"
        case .encodingError:
            return "Adatok kódolási hiba"
        case .invalidResponse:
            return "Érvénytelen válasz a szervertől"
        case .networkError(let message):
            return "Hálózati hiba: \(message)"
        case .serverError(let message, let error):
            if let error = error {
                return "\(message): \(error)"
            } else {
                return message
            }
        case .missingPassword:
            return "API jelszó nincs beállítva. Kérlek add meg a profilban."
        }
    }
}