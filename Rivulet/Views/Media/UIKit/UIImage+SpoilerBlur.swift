// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit

extension UIImage {
    /// The picture as Hide Spoilers shows it. Nil rather than the picture itself when it can't be drawn.
    var spoilerBlurred: UIImage? { cgImage.flatMap(Spoilers.blurred).map(UIImage.init(cgImage:)) }
}
