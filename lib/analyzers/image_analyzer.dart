import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// 图像分析结果模型
class ImageAnalysisResult {
  /// 场景类型： "白天户外" | "室内" | "弱光"
  final String sceneType;

  /// 平均亮度 (0~255)
  final double averageBrightness;

  /// 暖色/冷色像素比例
  final double warmCoolRatio;

  /// 推测的视觉焦点坐标 (归一化 0~1)
  final double focalPointX;
  final double focalPointY;

  /// 距离焦点最近的三分线交点描述： "左上" | "右上" | "左下" | "右下" | "中心"
  final String nearestIntersection;

  /// 最终构图建议文案
  final String advice;

  ImageAnalysisResult({
    required this.sceneType,
    required this.averageBrightness,
    required this.warmCoolRatio,
    required this.focalPointX,
    required this.focalPointY,
    required this.nearestIntersection,
    required this.advice,
  });
}

/// ============================================================================
/// 纯 Dart 图像分析器
///
/// 功能：
///   1. 计算平均亮度与色彩分布 → 判断场景 (白天户外 / 室内 / 弱光)
///   2. Sobel 边缘检测 → 找出高对比度区域 → 推测视觉焦点
///   3. 判断焦点离哪个三分线交点最近 → 生成构图建议
///
/// 不依赖任何深度学习模型或第三方图像处理库。
/// ============================================================================
class ImageAnalyzer {
  /// 对 Flutter ui.Image 执行完整分析，返回分析结果。
  static Future<ImageAnalysisResult> analyze(ui.Image image) async {
    // ---------- 第 1 步：获取原始像素数据 ----------
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) {
      throw Exception('无法读取图像像素数据');
    }

    final pixels = byteData.buffer.asUint8List();
    final w = image.width;
    final h = image.height;

    // ---------- 第 2 步：计算亮度与色彩分布 ----------
    double totalLuminance = 0;
    int warmCount = 0;
    int coolCount = 0;
    final int totalPixels = w * h;

    // 亮度数组，供后续边缘检测使用
    final luminance = Float64List(totalPixels);

    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final idx = (y * w + x) * 4;
        final r = pixels[idx];
        final g = pixels[idx + 1];
        final b = pixels[idx + 2];

        // 计算亮度 (符合 ITU-R BT.601 标准)
        // Y = 0.299 R + 0.587 G + 0.114 B
        final lum = 0.299 * r + 0.587 * g + 0.114 * b;
        luminance[y * w + x] = lum;
        totalLuminance += lum;

        // 判断色温：R 明显高于 B 为暖色，B 明显高于 R 为冷色
        if (r > b + 20) {
          warmCount++;
        } else if (b > r + 20) {
          coolCount++;
        }
      }
    }

    final avgBrightness = totalLuminance / totalPixels;
    final warmCoolRatio =
        coolCount > 0 ? warmCount / coolCount : double.infinity;

    // ---------- 第 3 步：场景判断 ----------
    String sceneType;
    if (avgBrightness < 80) {
      sceneType = '弱光';
    } else if (avgBrightness < 170) {
      // 中等亮度：暖色多 → 室内灯光；冷色多 → 户外自然光
      sceneType = (warmCoolRatio > 1.5) ? '室内' : '白天户外';
    } else {
      sceneType = '白天户外';
    }

    // ---------- 第 4 步：Sobel 边缘检测 ----------
    // 将图像分成 gridSize × gridSize 的区块，统计每个区块的边缘强度
    const int gridSize = 10;
    final regionEdges = List.generate(
      gridSize,
      (_) => Float64List(gridSize),
    );

    // Sobel 算子计算
    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        // 3×3 邻域的亮度值
        final tl = luminance[(y - 1) * w + (x - 1)];
        final tc = luminance[(y - 1) * w + x];
        final tr = luminance[(y - 1) * w + (x + 1)];
        final ml = luminance[y * w + (x - 1)];
        final mr = luminance[y * w + (x + 1)];
        final bl = luminance[(y + 1) * w + (x - 1)];
        final bc = luminance[(y + 1) * w + x];
        final br = luminance[(y + 1) * w + (x + 1)];

        // 水平梯度 Gx
        final gx = (tr + 2 * mr + br) - (tl + 2 * ml + bl);
        // 垂直梯度 Gy
        final gy = (tl + 2 * tc + tr) - (bl + 2 * bc + br);

        // 梯度幅值 (近似计算，避免 sqrt)
        final magnitude = gx.abs() + gy.abs();

        // 累加到对应的区块中
        final regionX = (x * gridSize ~/ w).clamp(0, gridSize - 1);
        final regionY = (y * gridSize ~/ h).clamp(0, gridSize - 1);
        regionEdges[regionY][regionX] += magnitude;
      }
    }

    // ---------- 第 5 步：找出边缘最强的区块（推测为视觉焦点） ----------
    double maxEdge = 0;
    int peakRegionX = gridSize ~/ 2;
    int peakRegionY = gridSize ~/ 2;

    for (int ry = 0; ry < gridSize; ry++) {
      for (int rx = 0; rx < gridSize; rx++) {
        // 归一化：除以每个区块的像素数量
        final pixelsPerRegion =
            (w / gridSize).ceil() * (h / gridSize).ceil();
        final normalized = regionEdges[ry][rx] / pixelsPerRegion;

        if (normalized > maxEdge) {
          maxEdge = normalized;
          peakRegionX = rx;
          peakRegionY = ry;
        }
      }
    }

    // 焦点归一化坐标 (区块中心)
    final focalX =
        (peakRegionX.toDouble() + 0.5) / gridSize;
    final focalY =
        (peakRegionY.toDouble() + 0.5) / gridSize;

    // ---------- 第 6 步：判断最近的三分线交点 ----------
    // 三分法的 4 个交点 (归一化坐标)
    const intersections = <_Intersection>[
      _Intersection('左上', 1 / 3, 1 / 3),
      _Intersection('右上', 2 / 3, 1 / 3),
      _Intersection('左下', 1 / 3, 2 / 3),
      _Intersection('右下', 2 / 3, 2 / 3),
    ];
    // 额外加入中心点，防止焦点恰好在正中间
    const centerPoint = _Intersection('中心', 0.5, 0.5);

    double minDist = double.infinity;
    String nearest = '中心';

    for (final pt in [...intersections, centerPoint]) {
      final dx = focalX - pt.x;
      final dy = focalY - pt.y;
      final dist = sqrt(dx * dx + dy * dy);
      if (dist < minDist) {
        minDist = dist;
        nearest = pt.label;
      }
    }

    // ---------- 第 7 步：生成建议文案 ----------
    String advice = _generateAdvice(sceneType, nearest, warmCoolRatio);

    return ImageAnalysisResult(
      sceneType: sceneType,
      averageBrightness: avgBrightness,
      warmCoolRatio: warmCoolRatio,
      focalPointX: focalX,
      focalPointY: focalY,
      nearestIntersection: nearest,
      advice: advice,
    );
  }

  /// 根据场景和主体位置生成中文构图建议。
  static String _generateAdvice(
      String scene, String nearestIntersection, double warmCoolRatio) {
    final buffer = StringBuffer();

    // 曝光建议
    if (scene == '弱光') {
      buffer.write('弱光场景，建议增加曝光补偿或使用三脚架；');
    } else if (scene == '室内') {
      if (warmCoolRatio > 2.0) {
        buffer.write('室内暖光环境，可适当降低色温让肤色更自然；');
      } else {
        buffer.write('室内场景，注意白平衡设置；');
      }
    } else {
      buffer.write('白天户外，光线充足；');
    }

    // 构图建议
    buffer.write('主体偏离${nearestIntersection}交点，');
    switch (nearestIntersection) {
      case '左上':
        buffer.write('可向右下移动手机。');
        break;
      case '右上':
        buffer.write('可向左下移动手机。');
        break;
      case '左下':
        buffer.write('可向右上移动手机。');
        break;
      case '右下':
        buffer.write('可向左上移动手机。');
        break;
      case '中心':
        buffer.write('建议将主体放在三分线交点位置。');
        break;
    }

    return buffer.toString();
  }
}

/// 三分线交点辅助结构
class _Intersection {
  final String label;
  final double x;
  final double y;
  const _Intersection(this.label, this.x, this.y);
}
