import SwiftUI
import AVFoundation
import UIKit

struct RunMediaPreviewView: View {
    let run: SensorRun

    var body: some View {
        if run.mediaType == "image" {
            imagePreview
        } else if run.mediaType == "audio" {
            audioPreview
        } else {
            EmptyView()
        }
    }

    private var imagePreview: some View {
        Group {
            if let url = MediaFileManager.url(for: run.mediaFileName),
               let data = try? Data(contentsOf: url),
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                Text("No se pudo cargar la imagen guardada.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var audioPreview: some View {
        Group {
            if let url = MediaFileManager.url(for: run.mediaFileName) {
                AudioPlaybackView(url: url)
            } else {
                Text("No se pudo cargar el audio guardado.")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct AudioPlaybackView: View {
    let url: URL

    @State private var player: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "waveform")
                    .font(.title2)

                VStack(alignment: .leading) {
                    Text("Audio grabado")
                        .font(.headline)
                    Text(url.lastPathComponent)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Button {
                togglePlayback()
            } label: {
                Label(isPlaying ? "Pausar" : "Reproducir", systemImage: isPlaying ? "pause.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .onDisappear {
            player?.stop()
            isPlaying = false
        }
    }

    private func togglePlayback() {
        do {
            if player == nil {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default)
                try session.setActive(true)
                player = try AVAudioPlayer(contentsOf: url)
                player?.prepareToPlay()
            }

            if isPlaying {
                player?.pause()
                isPlaying = false
            } else {
                player?.play()
                isPlaying = true
            }
        } catch {
            errorMessage = "No se pudo reproducir el audio: \(error.localizedDescription)"
        }
    }
}
