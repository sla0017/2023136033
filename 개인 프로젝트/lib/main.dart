import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/meal.dart';
import 'providers/meal_provider.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(MealAdapter());

  final mealProvider = MealProvider();
  await mealProvider.initHive();

  runApp(
    ChangeNotifierProvider<MealProvider>.value(
      value: mealProvider,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryBrown = Color(0xFF8B4513);

    return MaterialApp(
      title: '캠퍼스 밥집 & 학식 결정기',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: primaryBrown,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBrown,
          primary: primaryBrown,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          centerTitle: true,
        ),
      ),
      builder: (context, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            // 실제 스마트폰 기기에서는 목업 테두리 없이 전체 화면 그대로 실행
            if (constraints.maxWidth <= 480) {
              return child ?? const SizedBox.shrink();
            }

            return _GalaxyMockupFrame(
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
      home: const SplashScreen(),
    );
  }
}

/// PC · 웹 화면에서 갤럭시 스마트폰 하드웨어 외관을 그려주는 목업 프레임 위젯
class _GalaxyMockupFrame extends StatelessWidget {
  final Widget child;

  const _GalaxyMockupFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    const double screenWidth = 392.0;
    const double screenHeight = 824.0;
    const double statusBarHeight = 32.0;
    const double navBarHeight = 18.0;
    const double bezelThickness = 9.0;

    final mediaQuery = MediaQuery.of(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE8ECF4),
            Color(0xFFD5DCE8),
          ],
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: screenWidth + (bezelThickness * 2) + 6,
          height: screenHeight + (bezelThickness * 2),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 1. 갤럭시 고유 우측 물리 버튼 배치 (상단 볼륨 통합키 + 하단 측면 전원 버튼)
              Positioned(
                right: 0,
                top: 155,
                child: Column(
                  children: [
                    _buildSideButton(height: 86),
                    const SizedBox(height: 20),
                    _buildSideButton(height: 46),
                  ],
                ),
              ),

              // 2. 갤럭시 아머 알루미늄/티타늄 프레임 + 초슬림 균일 베젤
              Container(
                width: screenWidth + (bezelThickness * 2),
                height: screenHeight + (bezelThickness * 2),
                padding: const EdgeInsets.all(bezelThickness),
                decoration: BoxDecoration(
                  color: const Color(0xFF14161A),
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: const Color(0xFF565B66),
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(75),
                      blurRadius: 36,
                      offset: const Offset(0, 18),
                    ),
                    BoxShadow(
                      color: Colors.white.withAlpha(110),
                      blurRadius: 2,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                // 3. 갤럭시 엣지 라운드 디스플레이 영역
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(27),
                  child: Container(
                    color: Colors.white,
                    child: Column(
                      children: [
                        // 상단 One UI 상태 표시줄 + 중앙 인피니티-O 펀치홀 카메라
                        _buildGalaxyStatusBar(statusBarHeight),

                        // 실제 앱 화면
                        Expanded(
                          child: MediaQuery(
                            data: mediaQuery.copyWith(
                              size: const Size(
                                screenWidth,
                                screenHeight - statusBarHeight - navBarHeight,
                              ),
                              padding: EdgeInsets.zero,
                              viewPadding: EdgeInsets.zero,
                            ),
                            child: child,
                          ),
                        ),

                        // 하단 One UI 제스처 내비게이션 바
                        _buildGalaxyNavBar(navBarHeight),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSideButton({required double height}) {
    return Container(
      width: 4,
      height: height,
      decoration: const BoxDecoration(
        color: Color(0xFF454A54),
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(3),
        ),
      ),
    );
  }

  Widget _buildGalaxyStatusBar(double height) {
    final now = DateTime.now();
    final timeText =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Container(
      height: height,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 좌측 One UI 시계 (우측 영역과 동일한 96px로 대칭 유지)
          SizedBox(
            width: 96,
            child: Text(
              timeText,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                decoration: TextDecoration.none,
              ),
            ),
          ),

          // 중앙 인피니티-O 원형 펀치홀 전면 카메라
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: const Color(0xFF0C0E12),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF2B303B),
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 4.5,
              height: 4.5,
              decoration: const BoxDecoration(
                color: Color(0xFF1E3250),
                shape: BoxShape.circle,
              ),
            ),
          ),

          // 우측 One UI 상태 아이콘 (오버플로우 방지를 위해 96px 확보)
          const SizedBox(
            width: 96,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.wifi_rounded, size: 14, color: Colors.black87),
                SizedBox(width: 4),
                Icon(Icons.signal_cellular_alt_rounded,
                    size: 14, color: Colors.black87),
                SizedBox(width: 3),
                Text(
                  '100%',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    decoration: TextDecoration.none,
                  ),
                ),
                SizedBox(width: 2),
                Icon(Icons.battery_full_rounded,
                    size: 15, color: Colors.black87),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGalaxyNavBar(double height) {
    return Container(
      height: height,
      color: Colors.white,
      alignment: Alignment.center,
      child: Container(
        width: 108,
        height: 3.5,
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(140),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
