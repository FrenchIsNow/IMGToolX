import SwiftUI

struct CropProposalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppViewModel.self) private var vm
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Mismatched Image Dimensions")
                .font(.headline)
            
            Text("You are mapping \(vm.pendingCropMappings.count) image(s) where the replacement image has different dimensions than the original project image. How would you like to handle this?")
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Options:")
                    .font(.subheadline.bold())
                
                Button {
                    vm.applyCropDecisions(mode: .keepOriginal)
                } label: {
                    VStack(alignment: .leading) {
                        Text("Keep Original (Stretch / Resize)")
                            .font(.body.bold())
                        Text("The replacement image will be resized to fit the original dimensions, potentially distorting it.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                }
                .buttonStyle(.bordered)
                
                Button {
                    vm.applyCropDecisions(mode: .centerCrop)
                } label: {
                    VStack(alignment: .leading) {
                        Text("Center Crop (Same Crop)")
                            .font(.body.bold())
                        Text("The replacement image will be center-cropped to strictly match the original aspect ratio and dimensions.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                }
                .buttonStyle(.bordered)
                
                // Manual crop stub
                Button {
                    // Start manual crop flow or just cancel mappings and ask user to use image editor
                    dismiss()
                } label: {
                    VStack(alignment: .leading) {
                        Text("Cancel")
                            .font(.body.bold())
                        Text("Cancel matching these images and do not add them to the mappings.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            
            HStack {
                Spacer()
                Button("Discard Mappings") {
                    vm.pendingCropMappings.removeAll()
                    vm.showCropProposalSheet = false
                }
            }
        }
        .padding()
        .frame(width: 450)
    }
}
