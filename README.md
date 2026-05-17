# 摄影助手 (Photo Assist)

Flutter 原型应用，从相册选取图片后自动分析构图并提供拍摄建议。

## 功能

1. **相册选图** — 从系统相册选取一张图片
2. **三分法网格** — 在图片上绘制半透明三分线，标出视觉焦点
3. **纯 Dart 图像分析**（不依赖深度学习模型）：
   - 计算平均亮度与色彩分布 → 判断场景（白天户外 / 室内 / 弱光）
   - Sobel 边缘检测 → 找出高对比度区域 → 推测视觉焦点
   - 判断焦点离哪个三分线交点最近
4. **显示建议**：如 "弱光场景，建议增加曝光；主体偏离右下交点，可向左上移动手机。"

## 运行方式

```bash
# 1. 先用 flutter create 生成平台模板（android/、ios/ 等）
flutter create --project-name photo_assist ./photo_assist_temp

# 2. 将本目录下的 lib/、pubspec.yaml 等文件覆盖到生成的项目中
#    （或者直接把下面这些文件复制过去）
cp -r lib/    ./photo_assist_temp/lib/
cp pubspec.yaml ./photo_assist_temp/
cp analysis_options.yaml ./photo_assist_temp/

# 3. 安装依赖并运行
cd photo_assist_temp
flutter pub get
flutter run
```

或者直接运行 `bash setup.sh`（会自动完成以上步骤）。

## 项目结构

```
photo_assist/
├── lib/
│   ├── main.dart                    # App 入口
│   ├── screens/
│   │   └── home_screen.dart         # 主页面（选图 + 显示结果）
│   ├── widgets/
│   │   └── grid_painter.dart        # 三分法网格 CustomPainter
│   └── analyzers/
│       └── image_analyzer.dart      # 纯 Dart 图像分析核心
├── test/
│   └── widget_test.dart
├── pubspec.yaml
├── setup.sh                         # 一键初始化脚本
└── README.md
```

## 图像分析算法说明

| 步骤 | 方法 |
|------|------|
| 场景判断 | 平均亮度 + 暖/冷色像素比 |
| 边缘检测 | Sobel 算子 (3×3 卷积核) |
| 焦点定位 | 10×10 区块网格统计最高边缘强度 |
| 三分法 | 计算焦点到 4 个交点 + 中心的欧氏距离 |

## 注意事项

- 需要真机或模拟器运行（相册访问需要设备）
- iOS 需在 Info.plist 添加 `NSPhotoLibraryUsageDescription`
- Android 需在 AndroidManifest.xml 添加相册读取权限（Flutter 插件通常自动处理）
