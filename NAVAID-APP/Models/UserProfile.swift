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

    // Detailed default answers for quick setup
    static let defaultAnswers: [String: String] = [
        "name": "John Doe",
        "age": "32",
        "visionProblems": "I have complete blindness in both eyes. I lost my vision gradually over the past 5 years due to retinitis pigmentosa. I rely entirely on auditory cues and tactile feedback for navigation.",
        "assistiveDevices": "I use a white cane for detecting obstacles at ground level. I also have a guide dog named Max who helps me navigate outdoor environments. I carry a talking GPS device as a backup.",
        "otherVisionDefects": "I have no color blindness since I have complete vision loss. Before losing my vision, I experienced significant light sensitivity and tunnel vision.",
        "primaryNavigationEnvironments": "I primarily navigate urban streets in downtown areas with heavy pedestrian traffic. I also frequently use public transportation including buses and subway systems. Occasionally I navigate indoor spaces like shopping malls and office buildings.",
        "navigationChallenges": "My biggest challenges are crossing busy intersections safely, especially when traffic lights don't have audio signals. I also struggle with detecting obstacles at chest or head height like tree branches and construction barriers. Uneven sidewalks and unexpected road work are particularly difficult.",
        "emergencyContact": "Sarah Doe, Wife, (555) 123-4567"
    ]
}
