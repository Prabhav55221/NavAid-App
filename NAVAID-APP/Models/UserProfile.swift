///
//  UserProfile.swift
//  NavAid
//
//  User profile data collected during onboarding survey
//

import Foundation

struct UserProfile: Codable {
    var name: String
    var age: String
    var visionProblems: String
    var assistiveDevices: String
    var otherVisionDefects: String
    var primaryNavigationEnvironments: String
    var navigationChallenges: String
    var emergencyContact: String

    // Metadata
    var completedAt: Date
    var version: String

    static let empty = UserProfile(
        name: "",
        age: "",
        visionProblems: "",
        assistiveDevices: "",
        otherVisionDefects: "",
        primaryNavigationEnvironments: "",
        navigationChallenges: "",
        emergencyContact: "",
        completedAt: Date(),
        version: "1.0"
    )
}

// Questions for the survey
struct SurveyQuestion {
    let id: Int
    let question: String
    let key: String

    static let questions: [SurveyQuestion] = [
        SurveyQuestion(id: 1, question: "What is your name?", key: "name"),
        SurveyQuestion(id: 2, question: "State your age?", key: "age"),
        SurveyQuestion(id: 3, question: "What type of vision problems do you have? Feel free to describe in detail.", key: "visionProblems"),
        SurveyQuestion(id: 4, question: "Do you carry any other devices to help you navigate surroundings? Mention in detail.", key: "assistiveDevices"),
        SurveyQuestion(id: 5, question: "Mention any other vision defects. Are you color blind, have light sensitivity, or other conditions?", key: "otherVisionDefects"),
        SurveyQuestion(id: 6, question: "What are your primary navigation environments? For example, urban streets, indoor buildings, rural areas, or others?", key: "primaryNavigationEnvironments"),
        SurveyQuestion(id: 7, question: "What specific navigation challenges do you face most often? For example, crossing streets, detecting obstacles at knee height, stairs, or others?", key: "navigationChallenges"),
        SurveyQuestion(id: 8, question: "Please provide emergency contact information. Include name and phone number.", key: "emergencyContact")
    ]
}
