import 'package:flutter/material.dart';

/// ============================================================================
/// 三分法构图网格覆盖层 (CustomPainter)
///
/// 在图片上绘制两条水平线和两条垂直线，将画面分成 9 宫格，
/// 交点即为视觉黄金点。同时用圆圈标出推测的视觉焦点位置。
/// ============================================================================
class RuleOfThirdsPainter extends CustomPainter {
  /// 焦点归一化坐标 (0~1)，为 null 时不绘制焦点标记
  final Offset? focalPoint;

  RuleOfThirdsPainter({this.focalPoint});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;



    // ---- 垂直线 ----
    // 左 1/3 竖线
    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      paint,
    );
    // 右 1/3 竖线
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      paint,
    );

    // ---- 水平线 ----
    // 上 1/3 横线
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      paint,
    );
    // 下 1/3 横线
    canvas.drawLine(
      Offset(0, size.height * 2 / 3),
      Offset(size.width, size.height * 2 / 3),
      paint,
    );

    // ---- 焦点标记 ----
    if (focalPoint != null) {
      final fx = focalPoint!.dx * size.width;
      final fy = focalPoint!.dy * size.height;

      // 外圈：半透明红色圆
      canvas.drawCircle(
        Offset(fx, fy),
        20,
        Paint()
          ..color = Colors.red.withOpacity(0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      // 中心十字
      canvas.drawLine(
        Offset(fx - 8, fy),
        Offset(fx + 8, fy),
        Paint()
          ..color = Colors.red.withOpacity(0.8)
          ..strokeWidth = 2,
      );
      canvas.drawLine(
        Offset(fx, fy - 8),
        Offset(fx, fy + 8),
        Paint()
          ..color = Colors.red.withOpacity(0.8)
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RuleOfThirdsPainter oldDelegate) {
    return oldDelegate.focalPoint != focalPoint;
  }
}
