import UIKit

/// Image helpers: normalize orientation, downscale for the API, JPEG-encode, and crop a
/// normalized box to a card portrait. Kept dependency-free (UIKit/CoreGraphics only).
enum ImageWork {
    /// Redraw an image upright (strip EXIF orientation) so the normalized boxes the model
    /// returns line up with what we draw — the model sees pixels, not orientation metadata.
    static func upright(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    /// Downscale so the longest edge is at most `maxEdge`, preserving aspect. Returns the
    /// resized image (or the original if already small enough).
    static func downscaled(_ image: UIImage, maxEdge: CGFloat = 1280) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxEdge else { return image }
        let scale = maxEdge / longest
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Encode JPEG at a quality good enough for vision but light on the wire.
    static func jpeg(_ image: UIImage, quality: CGFloat = 0.82) -> Data? {
        image.jpegData(compressionQuality: quality)
    }

    /// Crop a normalized box from an (already-upright) image, with a little breathing room
    /// around it, and return a JPEG for the bestiary card portrait.
    static func cropJPEG(_ image: UIImage, box: NormalizedRect, pad: CGFloat = 0.10, quality: CGFloat = 0.85) -> Data? {
        guard let cg = image.cgImage else { return image.jpegData(compressionQuality: quality) }
        let w = CGFloat(cg.width)
        let h = CGFloat(cg.height)
        let c = box.clamped

        // Expand the box by `pad` (as a fraction of the box), clamped to the image.
        let padW = c.w * pad
        let padH = c.h * pad
        var x = (c.x - padW) * w
        var y = (c.y - padH) * h
        var rw = (c.w + 2 * padW) * w
        var rh = (c.h + 2 * padH) * h
        x = max(0, x); y = max(0, y)
        rw = min(rw, w - x); rh = min(rh, h - y)
        guard rw > 1, rh > 1, let cropped = cg.cropping(to: CGRect(x: x, y: y, width: rw, height: rh)) else {
            return image.jpegData(compressionQuality: quality)
        }
        return UIImage(cgImage: cropped).jpegData(compressionQuality: quality)
    }
}
