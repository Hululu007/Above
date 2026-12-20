import Foundation

/// Turns what a plugin author actually ships — a `.zip` / `.mdp` archive, or
/// an already assembled bundle JSON — into the JSON bundle the core accepts at
/// `POST /api/v1/plugins`. ZIP members are raw-DEFLATE inflated in `above_zip.c`
/// because the core's HTTP install only understands JSON, not archives.
enum PluginBundleBuilder {

    enum BuildError: LocalizedError {
        case message(String)

        var errorDescription: String? {
            switch self {
            case .message(let text): return text
            }
        }
    }

    static let maxArchiveBytes = 24 << 20
    static let maxFileBytes = 8 << 20

    static func bundleData(from data: Data) throws -> Data {
        guard !data.isEmpty else { throw BuildError.message("文件是空的") }
        guard data.count <= maxArchiveBytes else {
            throw BuildError.message("插件包超过 24 MB，装不下")
        }
        if data.count >= 4, data[data.startIndex] == 0x50, data[data.startIndex + 1] == 0x4B {
            return try bundleFromZip(data)
        }
        let trimmed = String(decoding: data.prefix(64), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("{") {
            guard let parsed = try? JSONSerialization.jsonObject(with: data),
                  let object = parsed as? [String: Any] else {
                throw BuildError.message("JSON 插件包解析失败")
            }
            if IDJPluginConverter.looksLikeIDJ(object) {
                return try IDJPluginConverter.bundleData(from: object)
            }
            if object["manifestJson"] != nil {
                return data
            }
            throw BuildError.message("这只是 manifest.json，缺少脚本文件；请选 .zip / .mdp / .idjplugin 插件包")
        }
        throw BuildError.message("认不出这个文件：需要 .zip / .mdp 插件包或插件 bundle JSON")
    }

    // MARK: - ZIP

    private struct ZipEntry {
        let name: String
        let method: UInt16
        let compressedSize: Int
        let uncompressedSize: Int
        let localOffset: Int
    }

    private static func bundleFromZip(_ data: Data) throws -> Data {
        let bytes = [UInt8](data)
        let entries = try readCentralDirectory(bytes)
        guard !entries.isEmpty else { throw BuildError.message("压缩包里没有文件") }

        var files: [String: Data] = [:]
        for entry in entries {
            var name = entry.name.replacingOccurrences(of: "\\", with: "/")
            while name.hasPrefix("./") { name.removeFirst(2) }
            guard !name.isEmpty, !name.hasSuffix("/") else { continue }
            guard !name.hasPrefix("__MACOSX/"), !name.hasPrefix(".") else { continue }
            guard !name.contains("..") else { continue }
            if entry.uncompressedSize > maxFileBytes {
                throw BuildError.message("\(name) 超过 8 MB")
            }
            let payload = try extract(entry, from: bytes)
            files[name] = payload
        }

        // Market `.mdp` packages wrap everything in one folder (`cctv/…`);
        // flatten that folder so the bundle looks like the core's own layout.
        if files["manifest.json"] == nil,
           let nested = files.keys.filter({ $0.hasSuffix("/manifest.json") }).min(by: { $0.count < $1.count }) {
            let prefix = String(nested.dropLast("manifest.json".count))
            var flattened: [String: Data] = [:]
            for (name, payload) in files where name.hasPrefix(prefix) {
                let short = String(name.dropFirst(prefix.count))
                if !short.isEmpty { flattened[short] = payload }
            }
            files = flattened
        }

        guard let manifestData = files["manifest.json"] else {
            throw BuildError.message("插件包根目录缺少 manifest.json")
        }
        guard let manifestObject = try? JSONSerialization.jsonObject(with: manifestData),
              let manifest = manifestObject as? [String: Any] else {
            throw BuildError.message("manifest.json 不是合法 JSON")
        }
        guard let id = (manifest["id"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !id.isEmpty else {
            throw BuildError.message("manifest.json 缺少 id")
        }
        files.removeValue(forKey: "manifest.json")

        let encodedFiles = files.mapValues { $0.base64EncodedString() }
        let bundle: [String: Any] = [
            "id": id,
            "manifestJson": manifestObject,
            "files": encodedFiles
        ]
        return try JSONSerialization.data(withJSONObject: bundle, options: [])
    }

    private static func readCentralDirectory(_ bytes: [UInt8]) throws -> [ZipEntry] {
        guard bytes.count > 22 else { throw BuildError.message("压缩包不完整") }
        let lowest = max(0, bytes.count - 66_000)
        var eocd = -1
        var cursor = bytes.count - 22
        while cursor >= lowest {
            if bytes[cursor] == 0x50, bytes[cursor + 1] == 0x4B,
               bytes[cursor + 2] == 0x05, bytes[cursor + 3] == 0x06 {
                eocd = cursor
                break
            }
            cursor -= 1
        }
        guard eocd >= 0 else { throw BuildError.message("不是有效的 zip 压缩包") }

        let total = u16(bytes, eocd + 10)
        let directoryOffset = u32(bytes, eocd + 16)
        guard directoryOffset > 0, directoryOffset < bytes.count, total > 0 else {
            throw BuildError.message("压缩包目录为空")
        }

        var entries: [ZipEntry] = []
        var pointer = directoryOffset
        for _ in 0..<total {
            guard pointer + 46 <= bytes.count, u32(bytes, pointer) == 0x0201_4B50 else {
                throw BuildError.message("压缩包目录损坏")
            }
            let method = UInt16(u16(bytes, pointer + 10))
            let compressed = u32(bytes, pointer + 20)
            let uncompressed = u32(bytes, pointer + 24)
            let nameLength = u16(bytes, pointer + 28)
            let extraLength = u16(bytes, pointer + 30)
            let commentLength = u16(bytes, pointer + 32)
            let localOffset = u32(bytes, pointer + 42)
            guard pointer + 46 + nameLength <= bytes.count else {
                throw BuildError.message("压缩包目录损坏")
            }
            let nameBytes = bytes[(pointer + 46)..<(pointer + 46 + nameLength)]
            let name = String(decoding: nameBytes, as: UTF8.self)
            entries.append(ZipEntry(name: name,
                                    method: method,
                                    compressedSize: compressed,
                                    uncompressedSize: uncompressed,
                                    localOffset: localOffset))
            pointer += 46 + nameLength + extraLength + commentLength
        }
        return entries
    }

    private static func extract(_ entry: ZipEntry, from bytes: [UInt8]) throws -> Data {
        let local = entry.localOffset
        guard local >= 0, local + 30 <= bytes.count, u32(bytes, local) == 0x0403_4B50 else {
            throw BuildError.message("\(entry.name) 的本地头损坏")
        }
        let nameLength = u16(bytes, local + 26)
        let extraLength = u16(bytes, local + 28)
        let start = local + 30 + nameLength + extraLength
        let end = start + entry.compressedSize
        guard start >= 0, end <= bytes.count else {
            throw BuildError.message("\(entry.name) 数据截断")
        }
        let raw = Array(bytes[start..<end])
        if entry.method == 0 {
            guard raw.count <= maxFileBytes else { throw BuildError.message("\(entry.name) 超过 8 MB") }
            return Data(raw)
        }
        guard entry.method == 8 else {
            throw BuildError.message("\(entry.name) 使用了不支持的压缩方式")
        }
        let expected = entry.uncompressedSize
        guard expected > 0, expected <= maxFileBytes else {
            throw BuildError.message("\(entry.name) 解压后大小异常")
        }
        var output = [UInt8](repeating: 0, count: expected)
        let written = raw.withUnsafeBufferPointer { source in
            output.withUnsafeMutableBufferPointer { target in
                above_inflate_raw(source.baseAddress, source.count, target.baseAddress, target.count)
            }
        }
        guard written >= 0, Int(written) == expected else {
            throw BuildError.message("\(entry.name) 解压失败")
        }
        return Data(output)
    }

    // MARK: - Little endian

    private static func u16(_ bytes: [UInt8], _ offset: Int) -> Int {
        guard offset >= 0, offset + 1 < bytes.count else { return 0 }
        return Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8)
    }

    private static func u32(_ bytes: [UInt8], _ offset: Int) -> Int {
        guard offset >= 0, offset + 3 < bytes.count else { return 0 }
        let value = UInt32(bytes[offset])
            | (UInt32(bytes[offset + 1]) << 8)
            | (UInt32(bytes[offset + 2]) << 16)
            | (UInt32(bytes[offset + 3]) << 24)
        return Int(value)
    }
}
