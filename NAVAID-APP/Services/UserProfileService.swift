///
//  UserProfileService.swift
//  NavAid
//
//  Service for saving and loading user profile
//

import Foundation

class UserProfileService {
    private let fileURL: URL = {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent("user_profile.json")
    }()

    // Check if profile exists
    func profileExists() -> Bool {
        return FileManager.default.fileExists(atPath: fileURL.path)
    }

    // Save profile to JSON
    func saveProfile(_ profile: UserProfile) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let data = try encoder.encode(profile)
        try data.write(to: fileURL)
        print("✅ User profile saved to: \(fileURL.path)")
    }

    // Load profile from JSON
    func loadProfile() throws -> UserProfile {
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        return try decoder.decode(UserProfile.self, from: data)
    }

    // Get profile as formatted string for prompt injection
    func getProfileForPrompt() -> String {
        guard let profile = try? loadProfile() else {
            return "No user profile available."
        }

        return """
        ## User Profile:
        - Name: \(profile.name)
        - Age: \(profile.age)
        - Vision Problems: \(profile.visionProblems)
        - Assistive Devices: \(profile.assistiveDevices)
        - Other Vision Defects: \(profile.otherVisionDefects)
        - Primary Environments: \(profile.primaryNavigationEnvironments)
        - Navigation Challenges: \(profile.navigationChallenges)
        - Emergency Contact: \(profile.emergencyContact)
        """
    }
}
