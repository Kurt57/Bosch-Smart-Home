// ev_textscan – liest den Text eines E-Auto-Angebots (PDF oder Bild) rein lokal auf dem Mac.
// PDFs: eingebetteter Text über PDFKit; Seiten ohne Text sowie Bilder (Screenshots, Fotos)
// über die Texterkennung von Vision (Deutsch/Englisch). Kein Netzwerkzugriff, keine Cloud.
//
// Aufruf: ev_textscan <datei>
// Ausgabe (stdout): {"text": "...", "source": "pdf" | "ocr" | "pdf+ocr", "pages": n}
//
// Die Bridge (evdocs.py) übersetzt diese Datei beim ersten Gebrauch mit `swiftc -O`
// (dafür braucht der Mac die Xcode-Befehlszeilenwerkzeuge) und legt das Programm in
// ~/Library/Caches/bosch-energie ab.

import AppKit
import Foundation
import ImageIO
import PDFKit
import Vision

struct Piece {
    let x: CGFloat
    let y: CGFloat
    let h: CGFloat
    let text: String
}

// Texterkennung in einem Bild; Wörter auf gleicher Höhe werden zu einer Zeile
// zusammengesetzt (links nach rechts), damit „Monatliche Rate … 299,00 €“ zusammenbleibt.
func recognize(_ image: CGImage, _ orientation: CGImagePropertyOrientation) -> String {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = ["de-DE", "en-US"]
    let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    do {
        try handler.perform([request])
    } catch {
        return ""
    }
    guard let results = request.results as? [VNRecognizedTextObservation] else { return "" }
    var pieces: [Piece] = []
    for observation in results {
        guard let best = observation.topCandidates(1).first else { continue }
        let box = observation.boundingBox
        pieces.append(Piece(x: box.minX, y: box.midY, h: box.height, text: best.string))
    }
    pieces.sort { $0.y > $1.y }
    var lines: [[Piece]] = []
    for piece in pieces {
        if let first = lines.last?.first, abs(first.y - piece.y) < max(first.h, piece.h) * 0.5 {
            lines[lines.count - 1].append(piece)
        } else {
            lines.append([piece])
        }
    }
    return lines.map { line in
        line.sorted { $0.x < $1.x }.map { $0.text }.joined(separator: "  ")
    }.joined(separator: "\n")
}

func loadImage(_ url: URL) -> (CGImage, CGImagePropertyOrientation)? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
    var orientation = CGImagePropertyOrientation.up
    if let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
       let raw = props[kCGImagePropertyOrientation] as? UInt32,
       let value = CGImagePropertyOrientation(rawValue: raw) {
        orientation = value
    }
    return (image, orientation)
}

// PDF: Text jeder Seite; eine Seite ohne Text (Scan) wird gerendert und erkannt.
func readPDF(_ url: URL) -> (String, String, Int)? {
    guard let document = PDFDocument(url: url) else { return nil }
    if document.isLocked {
        _ = document.unlock(withPassword: "")
    }
    var parts: [String] = []
    var usedText = false
    var usedOCR = false
    let count = min(document.pageCount, 40)
    for index in 0..<count {
        guard let page = document.page(at: index) else { continue }
        let text = (page.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if text.count >= 20 {
            parts.append(text)
            usedText = true
            continue
        }
        let bounds = page.bounds(for: .mediaBox)
        let scale: CGFloat = 2.5
        let size = NSSize(width: bounds.width * scale, height: bounds.height * scale)
        let thumbnail = page.thumbnail(of: size, for: .mediaBox)
        var rect = NSRect(origin: .zero, size: thumbnail.size)
        if let cgImage = thumbnail.cgImage(forProposedRect: &rect, context: nil, hints: nil) {
            let recognized = recognize(cgImage, .up)
            if !recognized.isEmpty {
                parts.append(recognized)
                usedOCR = true
            }
        }
    }
    let source = usedText && usedOCR ? "pdf+ocr" : (usedOCR ? "ocr" : "pdf")
    return (parts.joined(separator: "\n\n"), source, count)
}

func emit(_ object: [String: Any]) {
    if let data = try? JSONSerialization.data(withJSONObject: object, options: []) {
        FileHandle.standardOutput.write(data)
    }
}

let arguments = CommandLine.arguments
if arguments.count < 2 {
    FileHandle.standardError.write("Aufruf: ev_textscan <datei>\n".data(using: .utf8)!)
    exit(2)
}
let url = URL(fileURLWithPath: arguments[1])
if url.pathExtension.lowercased() == "pdf" {
    if let result = readPDF(url) {
        emit(["text": result.0, "source": result.1, "pages": result.2])
    } else {
        emit(["text": "", "source": "pdf", "error": "PDF ließ sich nicht öffnen."])
    }
} else if let loaded = loadImage(url) {
    emit(["text": recognize(loaded.0, loaded.1), "source": "ocr", "pages": 1])
} else {
    emit(["text": "", "source": "ocr", "error": "Bild ließ sich nicht öffnen."])
}
