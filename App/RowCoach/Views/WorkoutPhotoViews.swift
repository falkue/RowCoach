import SwiftUI
import UIKit

/// Kleiner runder Kameraknopf im Kopf der Zusammenfassung direkt nach der Fahrt (nur mit Kamera)
struct WorkoutPhotoButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "camera.fill")
                .font(.title3)
                .foregroundStyle(Theme.text)
                .frame(width: 48, height: 48)
                .background(Theme.card, in: Circle())
                .overlay(Circle().strokeBorder(Theme.cardStroke))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Selfie zum Training aufnehmen"))
    }
}

/// Foto zur Fahrt in der Zusammenfassung (direkt danach und im Verlauf); Tipp öffnet es gross.
/// Menü: neu aufnehmen (nur direkt nach der Fahrt) und löschen.
struct WorkoutPhotoCard: View {
    let image: UIImage
    var onRetake: (() -> Void)?
    let onDelete: () -> Void
    @State private var showFull = false
    @State private var confirmDelete = false

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous).strokeBorder(Theme.cardStroke))
            .overlay(alignment: .topTrailing) {
                Menu {
                    if let onRetake {
                        Button { onRetake() } label: { Label("Neu aufnehmen", systemImage: "camera") }
                    }
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Label("Foto löschen", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .padding(DS.Space.s)
                .accessibilityLabel(Text("Foto bearbeiten"))
            }
            .contentShape(Rectangle())
            .onTapGesture { showFull = true }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Foto zum Training"))
            .fullScreenCover(isPresented: $showFull) {
                ZStack(alignment: .topTrailing) {
                    Color.black.ignoresSafeArea()
                    Image(uiImage: image).resizable().scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    Button { showFull = false } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.2), in: Circle())
                    }
                    .padding()
                    .accessibilityLabel(Text("Schliessen"))
                }
                .onTapGesture { showFull = false }
            }
            .alert(String(localized: "Foto löschen?"), isPresented: $confirmDelete) {
                Button(String(localized: "Löschen"), role: .destructive) { onDelete() }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Die Fahrt bleibt erhalten.")
            }
    }
}

/// Systemkamera, vorne (Selfie). Liefert das Bild oder nil (abgebrochen).
struct SelfieCamera: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        if UIImagePickerController.isCameraDeviceAvailable(.front) { picker.cameraDevice = .front }
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void
        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onFinish(nil) }
    }
}
