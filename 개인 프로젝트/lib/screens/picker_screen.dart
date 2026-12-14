import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/meal.dart';
import '../providers/meal_provider.dart';

class PickerScreen extends StatefulWidget {
  const PickerScreen({super.key});

  @override
  State<PickerScreen> createState() => _PickerScreenState();
}

class _PickerScreenState extends State<PickerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  Meal? _currentMeal;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );

    _pickMeal();
  }

  void _pickMeal() {
    final provider = Provider.of<MealProvider>(context, listen: false);
    setState(() {
      _currentMeal = provider.getRandomMeal();
    });
    _controller.forward(from: 0.0);
  }

  Future<void> _openNaverMap(String fullUrl) async {
    final uri = Uri.parse(fullUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MealProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('오늘의 추천 메뉴 🎲')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_currentMeal != null)
              ScaleTransition(
                scale: _scaleAnimation,
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(
                          label: Text(
                            _currentMeal!.category,
                            style: const TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          _currentMeal!.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildInfoItem(
                              Icons.attach_money,
                              '${_currentMeal!.price}원',
                            ),
                            _buildInfoItem(
                              Icons.directions_walk,
                              '도보 ${_currentMeal!.distance.toInt()}분',
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () => _openNaverMap(_currentMeal!.mapUrl),
                          icon: const Icon(Icons.map),
                          label: const Text('지도 앱에서 위치 보기'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              const Text('조건에 맞는 식당이 없습니다.'),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickMeal,
                  icon: const Icon(Icons.refresh),
                  label: const Text('다시 뽑기'),
                ),
                ElevatedButton.icon(
                  onPressed: _currentMeal == null
                      ? null
                      : () {
                          provider.toggleFavorite(_currentMeal!);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('저장 목록에 추가되었습니다!')),
                          );
                        },
                  icon: const Icon(Icons.bookmark),
                  label: const Text('이 밥집 저장'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[700]),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
