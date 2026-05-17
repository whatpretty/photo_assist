import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../analyzers/image_analyzer.dart';
import '../widgets/grid_painter.dart';

/// ============================================================================
/// 主页面
///
/// 流程：
///   1. 点击按钮 → 从相册选取一张图片
///   2. 显示图片 + 三分线网格覆盖层
///   3. 纯 Dart 图像分析 → 显示分析结果文字
/// ============================================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();

  /// 用户选取的图片文件路径
  File? _imageFile;

  /// 解码后的 Flutter 图像对象（用于像素级分析）
  ui.Image? _decodedImage;

  /// 分析结果
  ImageAnalysisResult? _analysisResult;

  /// 是否正在分析中
  bool _isAnalyzing = false;

  /// 错误信息
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('摄影助手'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ---- 选择图片按钮 ----
            ElevatedButton.icon(
              onPressed: _isAnalyzing ? null : _pickAndAnalyze,
              icon: const Icon(Icons.photo_library),
              label: const Text('从相册选取图片'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
            ),

            const SizedBox(height: 16),

            // ---- 图片显示区 ----
            if (_imageFile != null) ...[
              _buildImageView(),
              const SizedBox(height: 16),
            ],

            // ---- 加载中 ----
            if (_isAnalyzing)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('正在分析图片…'),
                  ],
                ),
              ),

            // ---- 错误提示 ----
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
              ),

            // ---- 分析结果 ----
            if (_analysisResult != null && !_isAnalyzing) ...[
              _buildResultCard(),
            ],

            // ---- 使用提示 ----
            if (_imageFile == null && _analysisResult == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  '点击上方按钮，从相册中选择一张照片\n'
                  '应用将自动分析构图并给出建议',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建带三分线网格的图片视图
  Widget _buildImageView() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: [
          // 原始图片
          Image.file(
            _imageFile!,
            width: double.infinity,
            fit: BoxFit.contain,
          ),

          // 三分线网格覆盖层
          if (_analysisResult != null)
            Positioned.fill(
              child: CustomPaint(
                painter: RuleOfThirdsPainter(
                  focalPoint: Offset(
                    _analysisResult!.focalPointX,
                    _analysisResult!.focalPointY,
                  ),
                ),
              ),
            )
          else
            // 未分析时也显示空网格
            Positioned.fill(
              child: CustomPaint(
                painter: RuleOfThirdsPainter(),
              ),
            ),
        ],
      ),
    );
  }

  /// 构建分析结果卡片
  Widget _buildResultCard() {
    final r = _analysisResult!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueGrey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '分析结果',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(),
          _resultRow('场景类型', r.sceneType),
          _resultRow('平均亮度', r.averageBrightness.toStringAsFixed(1)),
          _resultRow(
              '暖/冷比', r.warmCoolRatio.isFinite ? r.warmCoolRatio.toStringAsFixed(2) : '—'),
          _resultRow('焦点区域',
              '(${(r.focalPointX * 100).toStringAsFixed(0)}%, ${(r.focalPointY * 100).toStringAsFixed(0)}%)'),
          _resultRow('最近交点', r.nearestIntersection),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              r.advice,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 结果中的一行
  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  /// 选取图片 → 解码 → 分析
  Future<void> _pickAndAnalyze() async {
    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
      _analysisResult = null;
    });

    try {
      // ---- 第 1 步：从相册选取图片 ----
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920, // 限制最大尺寸，提高处理速度
        maxHeight: 1920,
      );

      if (pickedFile == null) {
        setState(() => _isAnalyzing = false);
        return;
      }

      final file = File(pickedFile.path);
      final bytes = await file.readAsBytes();

      // ---- 第 2 步：解码为 ui.Image ----
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 800, // 缩小到 800px 宽度以加速分析
      );
      final frame = await codec.getNextFrame();
      final decodedImage = frame.image;

      // ---- 第 3 步：纯 Dart 图像分析 ----
      final result = await ImageAnalyzer.analyze(decodedImage);

      setState(() {
        _imageFile = file;
        _decodedImage = decodedImage;
        _analysisResult = result;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _isAnalyzing = false;
        _errorMessage = '分析出错：$e';
      });
    }
  }
}
