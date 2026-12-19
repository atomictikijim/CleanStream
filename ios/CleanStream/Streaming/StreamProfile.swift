import Foundation
import VideoToolbox

struct StreamProfile: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let detail: String
    let width: Int
    let height: Int
    let bitRate: Int
    let keyFrameIntervalSeconds: Int32
    let profileLevel: String

    var frameRate: Double { 30 }

    static let allCases: [StreamProfile] = [.match1080p, .practice720p, .lowBandwidth360p]

    static let match1080p = StreamProfile(
        id: "match1080p",
        title: "Match 1080p",
        detail: "1920 × 1080, 30 fps, 6 Mbps. Default for a dedicated Wi-Fi or wired network.",
        width: 1_920,
        height: 1_080,
        bitRate: 6_000_000,
        keyFrameIntervalSeconds: 2,
        profileLevel: kVTProfileLevel_H264_High_4_0 as String
    )

    static let practice720p = StreamProfile(
        id: "practice720p",
        title: "Practice 720p",
        detail: "1280 × 720, 30 fps, 2.5 Mbps. Use on weaker Wi-Fi or for a quick test.",
        width: 1_280,
        height: 720,
        bitRate: 2_500_000,
        keyFrameIntervalSeconds: 2,
        profileLevel: kVTProfileLevel_H264_High_4_0 as String
    )

    static let lowBandwidth360p = StreamProfile(
        id: "lowBandwidth360p",
        title: "Low data 360p",
        detail: "640 × 360, 30 fps, 800 kbps. Last resort for a poor network.",
        width: 640,
        height: 360,
        bitRate: 800_000,
        keyFrameIntervalSeconds: 1,
        profileLevel: kVTProfileLevel_H264_Baseline_3_1 as String
    )
}
