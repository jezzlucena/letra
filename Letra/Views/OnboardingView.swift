import SwiftUI

/// Shown on first launch to request Apple Music authorization.
struct OnboardingView: View {
    @ObservedObject var musicPlayer: MusicPlayerService

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "music.quarternote.3")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
                .symbolEffect(.pulse, options: .repeating)

            VStack(spacing: 12) {
                Text("Letra")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Time-synced lyrics for Apple Music, right on your car display.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Spacer()

            VStack(spacing: 16) {
                featureRow(
                    icon: "text.quote",
                    title: "Synced Lyrics",
                    description: "See lyrics scroll in real time with your music"
                )
                featureRow(
                    icon: "car.fill",
                    title: "CarPlay Support",
                    description: "Lyrics displayed right on your car screen"
                )
                featureRow(
                    icon: "lock.shield.fill",
                    title: "Privacy First",
                    description: "Only reads what's currently playing"
                )
            }
            .padding(.horizontal, 24)

            Spacer()

            Button {
                Task {
                    await musicPlayer.requestAuthorization()
                }
            } label: {
                Text("Allow Apple Music Access")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 24)

            Text("Letra needs access to see what's playing so it can fetch lyrics.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 16)
        }
    }

    private func featureRow(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}
