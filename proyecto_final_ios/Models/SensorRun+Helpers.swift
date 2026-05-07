import Foundation

extension SensorRun {
    var sensorType: SensorType {
        get { SensorType(rawValue: sensorTypeRaw) ?? .accelerometer }
        set { sensorTypeRaw = newValue.rawValue }
    }

    var status: RunStatus {
        get { RunStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    var duration: TimeInterval? {
        guard let endedAt else { return nil }
        return endedAt.timeIntervalSince(startedAt)
    }

    func finish(
        status: RunStatus = .completed,
        notes: String? = nil,
        summaryJSON: String? = nil
    ) {
        self.endedAt = .now
        self.status = status
        if let notes { self.notes = notes }
        if let summaryJSON { self.summaryJSON = summaryJSON }
        self.sampleCount = samples.count
    }
}
