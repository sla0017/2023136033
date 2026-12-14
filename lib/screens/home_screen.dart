import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/meal.dart';
import '../providers/meal_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _spinController;
  late Animation<double> _spinAnimation;

  double _currentAngle = 0.0;
  bool _isSpinning = false;
  Meal? _selectedMeal;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );

    _spinAnimation = CurvedAnimation(
      parent: _spinController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  void _spinRoulette(List<Meal> meals) {
    if (_isSpinning || meals.isEmpty) return;

    setState(() {
      _isSpinning = true;
      _selectedMeal = null;
    });

    final random = Random();
    final extraSpins = (5 + random.nextInt(4)) * 2 * pi;
    final randomOffset = random.nextDouble() * 2 * pi;
    final startAngle = _currentAngle;
    final targetAngle = startAngle + extraSpins + randomOffset;

    _spinAnimation = Tween<double>(
      begin: startAngle,
      end: targetAngle,
    ).animate(CurvedAnimation(
      parent: _spinController,
      curve: Curves.easeOutQuart,
    ));

    _spinController.forward(from: 0.0).then((_) {
      setState(() {
        _isSpinning = false;
        _currentAngle = targetAngle % (2 * pi);

        final sliceAngle = (2 * pi) / meals.length;
        double normalizedAngle = (-pi / 2 - _currentAngle) % (2 * pi);
        if (normalizedAngle < 0) normalizedAngle += 2 * pi;

        final winningIndex =
            (normalizedAngle / sliceAngle).floor() % meals.length;
        _selectedMeal = meals[winningIndex];
      });

      if (_selectedMeal != null && mounted) {
        _showResultDialog(_selectedMeal!);
      }
    });
  }

  // 나만의 식당 직접 추가 다이얼로그
  Future<void> _showAddMealDialog(
    BuildContext context,
    MealProvider provider,
  ) async {
    final nameController = TextEditingController();
    final priceController = TextEditingController(text: '8000');
    final addCategories = ['한식', '중식', '일식', '양식', '분식', '학식'];
    String selectedCategory = '한식';
    double selectedDistance = 5.0;

    final createdMeal = await showDialog<Meal>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                '🍽️ 나만의 식당 추가',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: '식당 이름',
                        hintText: '예: 신구대 앞 김치찌개',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      '카테고리',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: addCategories.map((cat) {
                        final isSelected = selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          visualDensity: VisualDensity.compact,
                          selected: isSelected,
                          selectedColor: Theme.of(context).primaryColor,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setDialogState(() {
                              selectedCategory = cat;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: '대표 가격 (원)',
                        hintText: '예: 8000',
                        suffixText: '원',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '도보 이동 시간',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '도보 ${selectedDistance.toInt()}분',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: selectedDistance,
                      min: 2,
                      max: 20,
                      divisions: 18,
                      activeColor: Theme.of(context).primaryColor,
                      onChanged: (val) {
                        setDialogState(() {
                          selectedDistance = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('취소', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('식당 이름을 입력해 주세요.')),
                      );
                      return;
                    }

                    final parsedPrice =
                        int.tryParse(priceController.text.trim()) ?? 8000;

                    final newMeal = Meal(
                      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                      name: name,
                      category: selectedCategory,
                      price: parsedPrice > 0 ? parsedPrice : 8000,
                      distance: selectedDistance,
                      mapUrl:
                          'https://m.map.naver.com/search2/search.naver?query=${Uri.encodeComponent(name)}',
                      isFavorite: true,
                    );

                    Navigator.pop(dialogContext, newMeal);
                  },
                  child: const Text('추가하기'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    priceController.dispose();

    if (createdMeal != null) {
      await provider.addMeal(createdMeal);
      if (mounted) {
        setState(() {
          _currentAngle = 0.0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('\'${createdMeal.name}\'이(가) 룰렛 후보와 저장 목록에 추가되었습니다!'),
          ),
        );
      }
    }
  }

  // 모바일(네이버 지도 앱 우선 실행 -> 미설치 시 웹 브라우저 전환) 및 PC 웹 호환 실행
  Future<void> _openNaverMap(Meal meal) async {
    String query = meal.name;

    try {
      final safeRawUrl = Uri.encodeFull(Uri.decodeFull(meal.mapUrl.trim()));
      final parsed = Uri.tryParse(safeRawUrl);

      if (parsed != null &&
          parsed.queryParameters.containsKey('query') &&
          parsed.queryParameters['query']!.trim().isNotEmpty) {
        query = parsed.queryParameters['query']!.trim();
      } else if (parsed != null &&
          parsed.hasScheme &&
          !meal.mapUrl.contains('map.naver.com')) {
        await launchUrl(parsed, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {
      query = meal.name;
    }

    // 1단계: 모바일 기기에서는 네이버 지도 앱(nmap://) 직접 실행 시도
    if (!kIsWeb) {
      final appUri = Uri.parse(
        'nmap://search?query=${Uri.encodeComponent(query)}&appname=com.shingu.mealpicker',
      );
      try {
        final openedApp = await launchUrl(
          appUri,
          mode: LaunchMode.externalApplication,
        );
        if (openedApp) return;
      } catch (_) {
        // 네이버 지도 앱이 설치되어 있지 않으면 2단계 웹 브라우저로 자동 전환
      }
    }

    // 2단계: UTF-8 자동 인코딩이 보장되는 Uri.https로 모바일 웹 지도 열기
    final webUri = Uri.https(
      'm.map.naver.com',
      '/search2/search.naver',
      {'query': query},
    );

    try {
      final openedWeb = await launchUrl(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      if (!openedWeb) {
        await launchUrl(webUri, mode: LaunchMode.inAppBrowserView);
      }
    } catch (_) {
      try {
        await launchUrl(webUri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('네이버 지도를 열 수 없습니다. 네트워크 상태를 확인해주세요.'),
            ),
          );
        }
      }
    }
  }

  void _showResultDialog(Meal meal) {
    final provider = Provider.of<MealProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Center(
          child: Text(
            '🎉 오늘의 점심 당첨!',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(
              label: Text(
                meal.category,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
              backgroundColor: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: 12),
            Text(
              meal.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.payments_outlined,
                    size: 18, color: Colors.grey[700]),
                const SizedBox(width: 4),
                Text('${meal.price}원',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(width: 16),
                Icon(Icons.directions_walk, size: 18, color: Colors.grey[700]),
                const SizedBox(width: 4),
                Text('도보 ${meal.distance.toInt()}분',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF03C75A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _openNaverMap(meal),
                icon: const Icon(Icons.map_outlined),
                label: const Text('네이버 지도로 위치 보기',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).primaryColor,
                      side: BorderSide(color: Theme.of(context).primaryColor),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _spinRoulette(provider.filteredMeals);
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('다시 돌리기',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (!provider.isMealSaved(meal.id)) {
                        provider.toggleFavorite(meal);
                      }
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('\'${meal.name}\' 저장 목록에 추가되었습니다!')),
                      );
                    },
                    icon: const Icon(Icons.bookmark_add, size: 18),
                    label: const Text('이 밥집 저장',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MealProvider>(context);
    final filteredMeals = provider.filteredMeals;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text('🎓 캠퍼스 밥집 & 학식 결정기',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        centerTitle: true,
        toolbarHeight: 48,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            tooltip: '나만의 식당 추가',
            onPressed: _isSpinning
                ? null
                : () => _showAddMealDialog(context, provider),
            icon: Icon(
              Icons.add_business_rounded,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;

          if (isWide) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24.0, vertical: 16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildRouletteSection(
                          context,
                          filteredMeals,
                          wheelSize: 250,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 5,
                        child: _buildUnifiedFilterCard(
                          context,
                          provider,
                          isCompact: false,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          } else {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 10.0),
                  child: Column(
                    children: [
                      _buildRouletteSection(
                        context,
                        filteredMeals,
                        wheelSize: 185,
                      ),
                      const SizedBox(height: 10),
                      _buildUnifiedFilterCard(
                        context,
                        provider,
                        isCompact: true,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildRouletteSection(
    BuildContext context,
    List<Meal> meals, {
    required double wheelSize,
  }) {
    return Container(
      padding: EdgeInsets.all(wheelSize > 200 ? 20 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '실시간 점심 룰렛 🎡',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '후보 ${meals.length}곳',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: wheelSize > 200 ? 14 : 8),
          if (meals.isEmpty)
            SizedBox(
              height: wheelSize + 16,
              child: const Center(
                child: Text(
                  '조건에 맞는 식당이 없습니다.\n예산이나 이동 시간을 늘려보세요!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
              ),
            )
          else
            SizedBox(
              height: wheelSize + 18,
              width: wheelSize + 18,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _spinController,
                    builder: (context, child) {
                      final angle =
                          _isSpinning ? _spinAnimation.value : _currentAngle;
                      return Transform.rotate(
                        angle: angle,
                        child: CustomPaint(
                          size: Size(wheelSize, wheelSize),
                          painter: _RoulettePainter(meals: meals),
                        ),
                      );
                    },
                  ),
                  Container(
                    width: wheelSize * 0.14,
                    height: wheelSize * 0.14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFF8B4513), width: 3.5),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 4)
                      ],
                    ),
                  ),
                  const Positioned(
                    top: 0,
                    child: Icon(
                      Icons.location_on,
                      size: 32,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: wheelSize > 200 ? 18 : 10),
          SizedBox(
            width: double.infinity,
            height: wheelSize > 200 ? 52 : 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: (meals.isEmpty || _isSpinning)
                    ? Colors.grey
                    : Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 2,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 24),
              label: Text(
                _isSpinning ? '룰렛 돌아가는 중...' : '룰렛 돌리기',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              onPressed: (meals.isEmpty || _isSpinning)
                  ? null
                  : () => _spinRoulette(meals),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedFilterCard(
    BuildContext context,
    MealProvider provider, {
    required bool isCompact,
  }) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '점심 조건 설정 🎯',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
              ),
              Text(
                '카테고리 중복 가능',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
          SizedBox(height: isCompact ? 8 : 14),
          Wrap(
            spacing: 6,
            runSpacing: isCompact ? 4 : 8,
            children: provider.categories.map((cat) {
              final isSelected = provider.selectedCategories.contains(cat);
              return FilterChip(
                label: Text(cat),
                visualDensity:
                    isCompact ? VisualDensity.compact : VisualDensity.standard,
                selected: isSelected,
                selectedColor: Theme.of(context).primaryColor,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: isCompact ? 12 : 13,
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                onSelected: _isSpinning
                    ? null
                    : (_) {
                        provider.toggleCategory(cat);
                        setState(() => _currentAngle = 0);
                      },
              );
            }).toList(),
          ),
          Divider(height: isCompact ? 20 : 32, color: Colors.grey[200]),
          if (isCompact)
            Row(
              children: [
                Expanded(
                  child: _buildSliderItem(
                    context,
                    title: '최대 예산',
                    valueText: '${provider.maxPrice.toInt()}원',
                    value: provider.maxPrice,
                    min: 4000,
                    max: 20000,
                    divisions: 16,
                    onChanged: _isSpinning
                        ? null
                        : (val) {
                            provider.setMaxPrice(val);
                            setState(() => _currentAngle = 0);
                          },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildSliderItem(
                    context,
                    title: '이동 시간',
                    valueText: '도보 ${provider.maxDistance.toInt()}분',
                    value: provider.maxDistance,
                    min: 2,
                    max: 20,
                    divisions: 9,
                    onChanged: _isSpinning
                        ? null
                        : (val) {
                            provider.setMaxDistance(val);
                            setState(() => _currentAngle = 0);
                          },
                  ),
                ),
              ],
            )
          else ...[
            _buildSliderItem(
              context,
              title: '최대 예산',
              valueText: '${provider.maxPrice.toInt()}원 이하',
              value: provider.maxPrice,
              min: 4000,
              max: 20000,
              divisions: 16,
              onChanged: _isSpinning
                  ? null
                  : (val) {
                      provider.setMaxPrice(val);
                      setState(() => _currentAngle = 0);
                    },
            ),
            const SizedBox(height: 20),
            _buildSliderItem(
              context,
              title: '최대 이동 시간',
              valueText: '도보 ${provider.maxDistance.toInt()}분 이내',
              value: provider.maxDistance,
              min: 2,
              max: 20,
              divisions: 9,
              onChanged: _isSpinning
                  ? null
                  : (val) {
                      provider.setMaxDistance(val);
                      setState(() => _currentAngle = 0);
                    },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSliderItem(
    BuildContext context, {
    required String title,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
            Text(valueText,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown)),
          ],
        ),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            overlayShape: SliderComponentShape.noOverlay,
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            activeColor: Theme.of(context).primaryColor,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _RoulettePainter extends CustomPainter {
  final List<Meal> meals;

  _RoulettePainter({required this.meals});

  final List<Color> _sliceColors = const [
    Color(0xFFFFB74D),
    Color(0xFFFF8A65),
    Color(0xFFA1887F),
    Color(0xFF81C784),
    Color(0xFF4DB6AC),
    Color(0xFF64B5F6),
    Color(0xFFBA68C8),
    Color(0xFFF06292),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final count = meals.length;
    final sliceAngle = (2 * pi) / count;
    final scale = size.width / 250.0;

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = count > 15 ? 1.0 : 2.0;

    for (int i = 0; i < count; i++) {
      final startAngle = i * sliceAngle;
      final fillPaint = Paint()
        ..color = _sliceColors[i % _sliceColors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(rect, startAngle, sliceAngle, true, fillPaint);
      canvas.drawArc(rect, startAngle, sliceAngle, true, borderPaint);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(startAngle + sliceAngle / 2);

      final baseFontSize = count <= 6
          ? 12.0
          : count <= 12
              ? 10.0
              : 8.5;
      final fontSize = baseFontSize * scale;

      String label = meals[i].name;
      if (label.length > 7) {
        label = '${label.substring(0, 6)}..';
      }

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            shadows: const [
              Shadow(color: Colors.black45, blurRadius: 2),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(radius * 0.35, -textPainter.height / 2),
      );
      canvas.restore();
    }

    final outerRing = Paint()
      ..color = const Color(0xFF8B4513)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5 * scale;
    canvas.drawCircle(center, radius, outerRing);
  }

  @override
  bool shouldRepaint(covariant _RoulettePainter oldDelegate) {
    return oldDelegate.meals != meals;
  }
}
