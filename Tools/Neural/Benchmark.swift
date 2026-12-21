import CoreML
import Foundation

private func label(_ device: MLComputeDevice) -> String {
    switch device {
    case .cpu: return "CPU"
    case .gpu: return "GPU"
    case .neuralEngine: return "ANE"
    @unknown default: return "unknown"
    }
}

private func predictedDevices(_ plan: MLComputePlan) -> String {
    switch plan.modelStructure {
    case .neuralNetwork(let network):
        return network.layers.map { layer in
            let name = plan.deviceUsage(for: layer).map { label($0.preferred) } ?? "unknown"
            return "\(layer.name)=\(name)"
        }.joined(separator: " ")
    case .program(let program):
        let operations = program.functions.values.flatMap { $0.block.operations }
        return operations.compactMap { op in
            plan.deviceUsage(for: op).map { "\(op.operatorName)=\(label($0.preferred))" }
        }.joined(separator: " ")
    default: return "unavailable"
    }
}

private struct Network {
    let model: MLModel
    let array: MLMultiArray
    let input: MLFeatureProvider
    let w: Int, h: Int

    init(model: MLModel, frame: Frame) throws {
        self.model = model
        w = frame.width
        h = frame.height
        array = try MLMultiArray(shape: [1, NSNumber(value: h), NSNumber(value: w)], dataType: .float32)
        input = try MLDictionaryFeatureProvider(dictionary: ["luma": MLFeatureValue(multiArray: array)])
    }

    func infer(_ values: [Float]) throws -> [Float] {
        try autoreleasepool {
            guard values.count == array.count, array.strides.suffix(2) == [NSNumber(value: w), 1] else {
                throw Failure("Unexpected input layout.")
            }
            array.dataPointer.copyMemory(from: values, byteCount: values.count*4)
            let prediction = try model.prediction(from: input)
            guard let a = prediction.featureValue(for: "delta")?.multiArrayValue,
                  a.dataType == .float32, a.count == values.count,
                  a.shape.suffix(2) == [NSNumber(value: h), NSNumber(value: w)] else {
                throw Failure("Unexpected output shape or type.")
            }
            let p = a.dataPointer.assumingMemoryBound(to: Float.self)
            let sx = a.strides.last!.intValue, sy = a.strides[a.strides.count-2].intValue
            if sx == 1 && sy == w { return Array(UnsafeBufferPointer(start: p, count: values.count)) }
            return (0..<values.count).map { p[($0/w)*sy + ($0%w)*sx] }
        }
    }
}

private func measure<T>(_ name: String, _ iterations: Int, _ work: () throws -> T) throws -> T {
    var result = try work()
    if iterations == 0 { return result }
    for _ in 0..<4 { result = try work() }
    var times = [Double]()
    for _ in 0..<iterations {
        let start = DispatchTime.now().uptimeNanoseconds
        result = try work()
        times.append(Double(DispatchTime.now().uptimeNanoseconds - start) * 1e-6)
    }
    times.sort()
    print(name, String(format: "median=%.3f p95=%.3f ms", times[(iterations-1)/2], times[(iterations*95-1)/100]))
    return result
}

func benchmark(root: URL, frame: Frame, iterations: Int) async throws {
    let engine = try MetalDetail(frame: frame, root: root)
    let luma = frame.luma
    print("Size", frame.name, "iterations", iterations, "devices", MLComputeDevice.allComputeDevices.map(label))
    let reference = try measure("Metal network", iterations) { try engine.infer(luma) }
    let output = try measure("Metal full", iterations) { try engine.render(frame) }
    try validate(frame, output)
    guard reference.allSatisfy({ $0.isFinite }) else { throw Failure("Invalid Metal output.") }
    let original = root.appendingPathComponent("detail\(frame.name).mlmodel")
    let compiled = try await MLModel.compileModel(at: original)
    defer { try? FileManager.default.removeItem(at: compiled) }
    let configs: [(String, MLComputeUnits)] = [("CPU", .cpuOnly), ("CPU+GPU", .cpuAndGPU),
                                              ("CPU+ANE", .cpuAndNeuralEngine), ("All", .all)]
    for (label, units) in configs {
        let config = MLModelConfiguration()
        config.computeUnits = units
        let plan = try await MLComputePlan.load(contentsOf: compiled, configuration: config)
        print(label, "preferred", predictedDevices(plan))
        let model = try await MLModel.load(contentsOf: compiled, configuration: config)
        let network = try Network(model: model, frame: frame)
        let raw = try measure(label + " network", iterations) { try network.infer(luma) }
        let rendered = try measure(label + " full", iterations) {
            try engine.render(frame, delta: network.infer(frame.luma))
        }
        var worst: Float = 0
        for i in raw.indices {
            guard raw[i].isFinite else { throw Failure("Nonfinite prediction.") }
            worst = max(worst, abs(reference[i]-raw[i]))
        }
        let difference = maxChannelChange(output, rendered)
        print(label, "max residual error", worst, "max RGB difference", difference)
        guard worst < 0.005 && difference <= 2 else { throw Failure("Backend mismatch in \(label).") }
    }
}
