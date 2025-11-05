///
//  PhotoLoader.swift
//  NavAid
//
//  Service to load demo photos from POC_DEMO directory
//

import Foundation

class PhotoLoader {
    private let basePath = "/Users/prabhavsingh/Documents/CLASSES/Fall2025/NAVAID/POC_DEMO/demo_data/photos"

    // MARK: - Trip Photos

    func getTripPhoto(index: Int) -> String? {
        // Use simple numbering: trip_image_1.png, trip_image_2.png, etc.
        let photoNumber = index + 1

        // Try PNG first (actual format), then JPG as fallback
        let pngPath = "\(basePath)/trip_sequence/trip_photo_\(photoNumber).png"
        let jpgPath = "\(basePath)/trip_sequence/trip_photo_\(photoNumber).jpg"

        if FileManager.default.fileExists(atPath: pngPath) {
            print("✅ Loading trip photo: trip_photo_\(photoNumber).png")
            return pngPath
        }

        if FileManager.default.fileExists(atPath: jpgPath) {
            print("✅ Loading trip photo: trip_photo_\(photoNumber).jpg")
            return jpgPath
        }

        print("⚠️ Trip photo not found: trip_photo_\(photoNumber) (.png or .jpg)")
        return nil
    }

    // MARK: - Scene Understanding Photos

    func getScenePhoto() -> String? {
        // Get random scene photo
        let sceneDir = "\(basePath)/scene_understanding"

        guard let files = try? FileManager.default.contentsOfDirectory(atPath: sceneDir) else {
            print("⚠️ Scene understanding directory not found")
            return nil
        }

        let jpgFiles = files.filter { $0.hasSuffix(".jpg") || $0.hasSuffix(".jpeg") || $0.hasSuffix(".png") }

        guard !jpgFiles.isEmpty else {
            print("⚠️ No scene photos found")
            return nil
        }

        let randomFile = jpgFiles.randomElement()!
        return "\(sceneDir)/\(randomFile)"
    }

    // MARK: - Traffic Light Photos

    func getTrafficLightPhoto() -> String? {
        // Get random traffic light photo
        let trafficDir = "\(basePath)/traffic_lights"

        guard let files = try? FileManager.default.contentsOfDirectory(atPath: trafficDir) else {
            print("⚠️ Traffic lights directory not found")
            return nil
        }

        let jpgFiles = files.filter { $0.hasSuffix(".jpg") || $0.hasSuffix(".jpeg") || $0.hasSuffix(".png") }

        guard !jpgFiles.isEmpty else {
            print("⚠️ No traffic light photos found")
            return nil
        }

        let randomFile = jpgFiles.randomElement()!
        return "\(trafficDir)/\(randomFile)"
    }
}
