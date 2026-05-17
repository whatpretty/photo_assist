import 'package:flutter_test/flutter_test.dart';
import 'package:photo_assist/main.dart';

void main() {
  testWidgets('App 启动测试', (WidgetTester tester) async {
    await tester.pumpWidget(const PhotoAssistApp());

    // 验证标题存在
    expect(find.text('摄影助手'), findsOneWidget);

    // 验证选取按钮存在
    expect(find.text('从相册选取图片'), findsOneWidget);

    // 验证初始提示存在
    expect(find.textContaining('点击上方按钮'), findsOneWidget);
  });
}
