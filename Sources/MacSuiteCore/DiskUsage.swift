import Foundation

/// Hızlı disk kullanımı ölçümü: `/usr/bin/du -sk` ile (C fts(3) hızıyla) KiB cinsinden boyut döner.
/// Swift FileManager enumerator'ına göre büyük dizinlerde (Xcode.app, Android SDK) 5-10 kat daha hızlıdır.
public enum DiskUsage {
    public static func bytes(at url: URL) -> Int64? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/du")
        process.arguments = ["-sk", url.path]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = Pipe()
        do {
            try process.run()
        } catch {
            return nil
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let text = String(data: data, encoding: .utf8),
              let line = text.split(separator: "\n").first else {
            return nil
        }
        // Biçim: "12345\t/path" (bazı ortamlarda boşlukla ayrılmış olabilir)
        let token = line.split(whereSeparator: { $0 == "\t" || $0 == " " }).first ?? ""
        guard let kilobytes = Int64(token) else { return nil }
        return kilobytes * 1024
    }
}
