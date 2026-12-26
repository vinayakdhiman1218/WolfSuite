import Foundation
import Combine
import IOKit.ps
import IOKit.pwr_mgt

@MainActor
final class SystemMonitor: ObservableObject {
    @Published var cpuUsage: Double = 0
    @Published var memoryUsedGB: Double = 0
    @Published var memoryTotalGB: Double = 0
    @Published var diskFreeGB: Double = 0
    @Published var diskTotalGB: Double = 0
    @Published var batteryPercent: Int = 100
    @Published var isCharging: Bool = false
    @Published var keepAwake: Bool = false {
        didSet { updateKeepAwake() }
    }

    private var timer: Timer?
    private var prevCPUInfo: host_cpu_load_info_data_t?
    private var sleepAssertionID: IOPMAssertionID = 0
    private var hasAssertion = false

    init() {
        memoryTotalGB = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    deinit {
        timer?.invalidate()
        if hasAssertion {
            IOPMAssertionRelease(sleepAssertionID)
        }
    }

    func refresh() {
        cpuUsage = readCPUUsage()
        memoryUsedGB = readMemoryUsedGB()
        let disk = readDiskUsage()
        diskFreeGB = disk.free
        diskTotalGB = disk.total
        let battery = readBattery()
        batteryPercent = battery.percent
        isCharging = battery.charging
    }

    private func updateKeepAwake() {
        if keepAwake && !hasAssertion {
            let reason = "WolfSuite Keep Awake" as CFString
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypeNoDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                reason,
                &sleepAssertionID
            )
            hasAssertion = (result == kIOReturnSuccess)
        } else if !keepAwake && hasAssertion {
            IOPMAssertionRelease(sleepAssertionID)
            hasAssertion = false
        }
    }

    private func readCPUUsage() -> Double {
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        var cpuInfo = host_cpu_load_info_data_t()
        let result = withUnsafeMutablePointer(to: &cpuInfo) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return cpuUsage }

        defer { prevCPUInfo = cpuInfo }
        guard let prev = prevCPUInfo else { return 0 }

        let userDiff = Double(cpuInfo.cpu_ticks.0 - prev.cpu_ticks.0)
        let sysDiff = Double(cpuInfo.cpu_ticks.1 - prev.cpu_ticks.1)
        let idleDiff = Double(cpuInfo.cpu_ticks.2 - prev.cpu_ticks.2)
        let niceDiff = Double(cpuInfo.cpu_ticks.3 - prev.cpu_ticks.3)
        let total = userDiff + sysDiff + idleDiff + niceDiff
        guard total > 0 else { return 0 }
        return ((userDiff + sysDiff + niceDiff) / total) * 100.0
    }

    private func readMemoryUsedGB() -> Double {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_STATISTICS64, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return memoryUsedGB }
        let pageSize = Double(vm_kernel_page_size)
        let active = Double(stats.active_count) * pageSize
        let wired = Double(stats.wire_count) * pageSize
        let compressed = Double(stats.compressor_page_count) * pageSize
        return (active + wired + compressed) / 1_073_741_824.0
    }

    private func readDiskUsage() -> (free: Double, total: Double) {
        let url = URL(fileURLWithPath: "/")
        do {
            let values = try url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey])
            let free = Double(values.volumeAvailableCapacityForImportantUsage ?? 0) / 1_073_741_824.0
            let total = Double(values.volumeTotalCapacity ?? 0) / 1_073_741_824.0
            return (free, total)
        } catch {
            return (diskFreeGB, diskTotalGB)
        }
    }

    private func readBattery() -> (percent: Int, charging: Bool) {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              let first = sources.first,
              let info = IOPSGetPowerSourceDescription(snapshot, first)?.takeUnretainedValue() as? [String: Any] else {
            return (100, false)
        }
        let current = info[kIOPSCurrentCapacityKey] as? Int ?? 100
        let maxCap = info[kIOPSMaxCapacityKey] as? Int ?? 100
        let charging = (info[kIOPSIsChargingKey] as? Bool) ?? false
        let pct = maxCap > 0 ? Int((Double(current) / Double(maxCap)) * 100.0) : 100
        return (pct, charging)
    }
}
