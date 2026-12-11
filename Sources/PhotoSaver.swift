import Foundation
import Photos
import UIKit

enum PhotoSaver {
    static func requestAccess() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                continuation.resume(returning: status)
            }
        }
    }

    static func save(url: URL, isVideo: Bool) async throws {
        let status = await requestAccess()
        guard status == .authorized || status == .limited else {
            throw APIError.message("没有相册写入权限：到 设置 → 隔空桥 → 照片 里打开")
        }

        guard isVideo else {
            guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else {
                throw APIError.message("图片读取失败")
            }
            try await perform {
                _ = PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            return
        }

        try await perform {
            _ = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
        }
    }

    private static func perform(_ changes: @escaping () -> Void) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges(changes) { success, error in
                if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: error ?? APIError.message("保存到相册失败"))
                }
            }
        }
    }
}
