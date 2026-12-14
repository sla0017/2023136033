import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

import '../models/meal.dart';

class MealProvider with ChangeNotifier {
  late Box<Meal> _mealBox;
  late Box<String> _memoBox;
  late Box<String> _cafeteriaBox;

  final List<String> categories = ['전체', '학식', '한식', '중식', '일식', '양식', '분식'];

  List<String> _selectedCategories = ['전체'];
  double _maxPrice = 12000;
  double _maxDistance = 15;

  bool _isLoadingCafeteria = false;
  bool _isLiveSynced = false;
  String? _cafeteriaSyncDate;
  List<CafeteriaMenu> _cafeteriaMenus = [];

  static const String shinguCafeteriaUrl =
      'https://www.shingu.ac.kr/cms/FR_CON/index.do?MENU_ID=1630';

  Future<void> initHive() async {
    _mealBox = await Hive.openBox<Meal>('saved_meals');
    _memoBox = await Hive.openBox<String>('saved_memos');
    _cafeteriaBox = await Hive.openBox<String>('cafeteria_cache');

    await _seedInitialDemoDataIfNeeded();

    for (final saved in _mealBox.values) {
      if (!saved.isFavorite) {
        saved.isFavorite = true;
        await saved.save();
      }
      final index = _allMeals.indexWhere((m) => m.id == saved.id);
      if (index >= 0) {
        _allMeals[index] = saved;
      } else {
        _allMeals.insert(0, saved);
      }
    }

    _loadCachedCafeteriaMenus();
    unawaited(fetchLiveCafeteriaMenus(autoRetry: true));
  }

  Future<void> _seedInitialDemoDataIfNeeded() async {
    final hasSeeded = _cafeteriaBox.get('has_seeded_demo') == 'true';
    if (hasSeeded) return;

    if (_memoBox.isEmpty) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _memoBox.put(
        '${now - 1000}',
        '공강 50분일 때는 서관 학식이나 정문 앞 한솥도시락이 제일 빠름!',
      );
      await _memoBox.put(
        '$now',
        '이번 주 금요일 점심: 팀원들이랑 은혜떡볶이 가기로 함 (12시 10분 정문 집합)',
      );
    }

    if (_mealBox.isEmpty) {
      final sampleIds = ['3', '19'];
      final sampleNotes = {
        '3': '즉석떡볶이 2인세트 가성비 최고, 볶음밥 필수',
        '19': '치즈돈까스 추천! 11시 50분 전에 가야 웨이팅 없음',
      };

      for (final id in sampleIds) {
        final index = _allMeals.indexWhere((m) => m.id == id);
        if (index >= 0) {
          final target = _allMeals[index];
          target.isFavorite = true;
          target.userNote = sampleNotes[id];
          await _mealBox.put(target.id, target);
        }
      }
    }

    await _cafeteriaBox.put('has_seeded_demo', 'true');
  }

  // 신구대 주변 밥집 실제 데이터 50곳
  final List<Meal> _allMeals = [
    // --- [학식] ---
    Meal(
      id: '1',
      name: '신구대 서관 식당',
      category: '학식',
      price: 5500,
      distance: 2.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=신구대학교%20서관',
    ),
    Meal(
      id: '2',
      name: '신구대 미래창의관 식당',
      category: '학식',
      price: 6000,
      distance: 4.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=신구대학교%20미래창의관',
    ),

    // --- [분식] ---
    Meal(
      id: '3',
      name: '은혜떡볶이',
      category: '분식',
      price: 6000,
      distance: 5.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20은혜떡볶이',
    ),
    Meal(
      id: '4',
      name: '그랑나랑',
      category: '분식',
      price: 5500,
      distance: 4.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20그랑나랑',
    ),
    Meal(
      id: '5',
      name: '신전떡볶이 신구대점',
      category: '분식',
      price: 5500,
      distance: 5.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=신전떡볶이%20성남신구대점',
    ),
    Meal(
      id: '6',
      name: '이삭토스트 성남신구대점',
      category: '분식',
      price: 4000,
      distance: 4.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=이삭토스트%20성남신구대점',
    ),
    Meal(
      id: '7',
      name: '싸다김밥 단대오거리역점',
      category: '분식',
      price: 6500,
      distance: 12.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=싸다김밥%20단대오거리역점',
    ),

    // --- [한식] ---
    Meal(
      id: '8',
      name: '한솥도시락 신구대앞점',
      category: '한식',
      price: 5000,
      distance: 3.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=한솥도시락%20신구대앞점',
    ),
    Meal(
      id: '9',
      name: '봉구스밥버거 신구대점',
      category: '한식',
      price: 4500,
      distance: 3.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=봉구스밥버거%20신구대점',
    ),
    Meal(
      id: '10',
      name: '김밥천국 신구대점',
      category: '한식',
      price: 5500,
      distance: 3.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20김밥천국',
    ),
    Meal(
      id: '11',
      name: '고수찜닭 신구대점',
      category: '한식',
      price: 12000,
      distance: 6.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=고수찜닭%20성남신구대점',
    ),
    Meal(
      id: '12',
      name: '청진동해장국 금광점',
      category: '한식',
      price: 9000,
      distance: 8.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20청진동해장국',
    ),
    Meal(
      id: '13',
      name: '큰맘할매순대국 단대오거리점',
      category: '한식',
      price: 9000,
      distance: 12.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=큰맘할매순대국%20단대오거리점',
    ),
    Meal(
      id: '14',
      name: '지코바치킨 신구대점',
      category: '한식',
      price: 12000,
      distance: 7.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20지코바치킨',
    ),

    // --- [양식] ---
    Meal(
      id: '15',
      name: '서브웨이 성남신구대점',
      category: '양식',
      price: 7500,
      distance: 4.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=써브웨이%20성남신구대점',
    ),
    Meal(
      id: '16',
      name: '맘스터치 신구대점',
      category: '양식',
      price: 7000,
      distance: 5.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=맘스터치%20신구대점',
    ),
    Meal(
      id: '17',
      name: '맥도날드 단대오거리점',
      category: '양식',
      price: 7500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=맥도날드%20성남단대DT점',
    ),
    Meal(
      id: '18',
      name: '롤링파스타 단대오거리역점',
      category: '양식',
      price: 8500,
      distance: 12.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=롤링파스타%20성남단대오거리역점',
    ),

    // --- [일식] ---
    Meal(
      id: '19',
      name: '가츠몽 신구대점',
      category: '일식',
      price: 9500,
      distance: 5.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=가츠몽%20신구대점',
    ),
    Meal(
      id: '20',
      name: '백소정 단대오거리역점',
      category: '일식',
      price: 11000,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=백소정%20단대오거리역점',
    ),
    Meal(
      id: '21',
      name: '역전우동0410 단대오거리역점',
      category: '일식',
      price: 6000,
      distance: 12.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=역전우동0410%20단대오거리역점',
    ),
    Meal(
      id: '22',
      name: '미카도스시 단대오거리점',
      category: '일식',
      price: 15000,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=미카도스시%20성남단대오거리점',
    ),

    // --- [중식] ---
    Meal(
      id: '23',
      name: '화락수타짬뽕',
      category: '중식',
      price: 9000,
      distance: 6.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20화락수타짬뽕',
    ),
    Meal(
      id: '24',
      name: '홍콩반점0410 단대오거리역점',
      category: '중식',
      price: 8000,
      distance: 12.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=홍콩반점0410%20단대오거리역점',
    ),
    Meal(
      id: '25',
      name: '보배반점 단대오거리점',
      category: '중식',
      price: 9000,
      distance: 14.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=보배반점%20성남단대오거리점',
    ),

    // --- [분식 추가] ---
    Meal(
      id: '26',
      name: '동대문엽기떡볶이 단대오거리점',
      category: '분식',
      price: 14000,
      distance: 14.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=동대문엽기떡볶이%20단대오거리점',
    ),
    Meal(
      id: '27',
      name: '김가네 단대오거리역점',
      category: '분식',
      price: 7500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=김가네%20단대오거리역점',
    ),
    Meal(
      id: '28',
      name: '국수나무 성남단대오거리점',
      category: '분식',
      price: 8000,
      distance: 15.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=국수나무%20성남단대오거리점',
    ),
    Meal(
      id: '29',
      name: '명랑핫도그 단대오거리역점',
      category: '분식',
      price: 4500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=명랑핫도그%20단대오거리역점',
    ),

    // --- [한식 추가] ---
    Meal(
      id: '30',
      name: '싸움의고수 단대오거리점',
      category: '한식',
      price: 9500,
      distance: 14.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=싸움의고수%20단대오거리점',
    ),
    Meal(
      id: '31',
      name: '본죽&비빔밥 단대오거리점',
      category: '한식',
      price: 10500,
      distance: 14.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=본죽비빔밥%20단대오거리점',
    ),
    Meal(
      id: '32',
      name: '육쌈냉면 단대오거리역점',
      category: '한식',
      price: 9500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=육쌈냉면%20단대오거리역점',
    ),
    Meal(
      id: '33',
      name: '백채김치찌개 성남단대오거리점',
      category: '한식',
      price: 9500,
      distance: 16.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=백채김치찌개%20성남단대오거리점',
    ),
    Meal(
      id: '34',
      name: '신의주찹쌀순대 단대오거리점',
      category: '한식',
      price: 10000,
      distance: 15.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=신의주찹쌀순대%20단대오거리점',
    ),
    Meal(
      id: '35',
      name: '홍두깨손칼국수 금광점',
      category: '한식',
      price: 6000,
      distance: 11.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20홍두깨손칼국수',
    ),
    Meal(
      id: '36',
      name: '원할머니보쌈족발 단대오거리점',
      category: '한식',
      price: 13000,
      distance: 19.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=원할머니보쌈족발%20성남단대오거리점',
    ),

    // --- [양식 추가] ---
    Meal(
      id: '37',
      name: '롯데리아 단대오거리역점',
      category: '양식',
      price: 7500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=롯데리아%20단대오거리역점',
    ),
    Meal(
      id: '38',
      name: '버거킹 단대오거리역점',
      category: '양식',
      price: 8500,
      distance: 14.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=버거킹%20단대오거리역점',
    ),
    Meal(
      id: '39',
      name: '노브랜드버거 단대오거리역점',
      category: '양식',
      price: 6500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=노브랜드버거%20단대오거리역점',
    ),
    Meal(
      id: '40',
      name: '프랭크버거 성남단대오거리점',
      category: '양식',
      price: 7000,
      distance: 15.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=프랭크버거%20성남단대오거리점',
    ),
    Meal(
      id: '41',
      name: '피자스쿨 성남금광점',
      category: '양식',
      price: 10000,
      distance: 6.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=피자스쿨%20성남금광점',
    ),
    Meal(
      id: '42',
      name: '에그드랍 단대오거리역점',
      category: '양식',
      price: 5500,
      distance: 13.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=에그드랍%20단대오거리역점',
    ),

    // --- [일식 추가] ---
    Meal(
      id: '43',
      name: '미소야 단대오거리점',
      category: '일식',
      price: 9000,
      distance: 14.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=미소야%20단대오거리점',
    ),
    Meal(
      id: '44',
      name: '하루엔소쿠 단대오거리점',
      category: '일식',
      price: 10000,
      distance: 16.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=하루엔소쿠%20단대오거리점',
    ),
    Meal(
      id: '45',
      name: '동경규동 단대오거리점',
      category: '일식',
      price: 9500,
      distance: 18.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=동경규동%20단대오거리점',
    ),
    Meal(
      id: '46',
      name: '오니기리와이규동 단대오거리점',
      category: '일식',
      price: 8000,
      distance: 15.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=오니기리와이규동%20단대오거리점',
    ),

    // --- [중식 추가] ---
    Meal(
      id: '47',
      name: '탕화쿵푸마라탕 단대오거리점',
      category: '중식',
      price: 10000,
      distance: 14.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=탕화쿵푸마라탕%20단대오거리점',
    ),
    Meal(
      id: '48',
      name: '라화쿵부 단대오거리점',
      category: '중식',
      price: 10000,
      distance: 17.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=라화쿵부%20단대오거리점',
    ),
    Meal(
      id: '49',
      name: '교동짬뽕 성남단대오거리점',
      category: '중식',
      price: 9500,
      distance: 20.0,
      mapUrl:
          'https://m.map.naver.com/search2/search.naver?query=교동짬뽕%20성남단대오거리점',
    ),
    Meal(
      id: '50',
      name: '북경반점 금광점',
      category: '중식',
      price: 8000,
      distance: 8.0,
      mapUrl: 'https://m.map.naver.com/search2/search.naver?query=성남%20북경반점',
    ),
  ];

  // Getters
  List<Meal> get allMeals => _allMeals;
  List<String> get selectedCategories => _selectedCategories;
  double get maxPrice => _maxPrice;
  double get maxDistance => _maxDistance;
  List<Meal> get savedMeals => _mealBox.values.toList();
  Map<String, String> get savedMemos =>
      _memoBox.toMap().map((key, value) => MapEntry(key.toString(), value));

  bool get isLoadingCafeteria => _isLoadingCafeteria;
  bool get isLiveSynced => _isLiveSynced;
  String? get cafeteriaSyncDate => _cafeteriaSyncDate;

  bool isMealSaved(String id) => _mealBox.containsKey(id);

  List<Meal> get filteredMeals {
    return _allMeals.where((meal) {
      final matchesCategory = _selectedCategories.contains('전체') ||
          _selectedCategories.contains(meal.category);
      final matchesPrice = meal.price <= _maxPrice;
      final matchesDistance = meal.distance <= _maxDistance;

      return matchesCategory && matchesPrice && matchesDistance;
    }).toList();
  }

  void toggleCategory(String category) {
    if (category == '전체') {
      _selectedCategories = ['전체'];
    } else {
      _selectedCategories.remove('전체');

      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }

      if (_selectedCategories.isEmpty) {
        _selectedCategories = ['전체'];
      }
    }
    notifyListeners();
  }

  void setMaxPrice(double price) {
    _maxPrice = price;
    notifyListeners();
  }

  void setMaxDistance(double distance) {
    _maxDistance = distance;
    notifyListeners();
  }

  Meal? getRandomMeal() {
    final list = filteredMeals;
    if (list.isEmpty) return null;
    final random = Random();
    return list[random.nextInt(list.length)];
  }

  // =========================================================================
  // [신구대 식단 날짜 동기화 + 날짜별 캐시]
  // =========================================================================

  /// 날짜 키: 'YYYY-MM-DD'
  static String dateKey(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  static const List<String> _weekdayLabels = [
    '월',
    '화',
    '수',
    '목',
    '금',
    '토',
    '일'
  ];

  // 오래된 식단 캐시는 이 일수가 지나면 정리
  static const int _cacheKeepDays = 60;

  bool _lastSyncFailed = false;
  bool get lastSyncFailed => _lastSyncFailed;

  String? _lastSyncError;
  String? get lastSyncError => _lastSyncError;

  String _todayKey() => dateKey(DateTime.now());

  /// 오늘 날짜 기준으로 홈페이지와 다시 동기화해야 하는지 여부
  bool get needsCafeteriaSync =>
      !_isLiveSynced || _cafeteriaSyncDate != _todayKey();

  void _pruneOldMenus() {
    final now = DateTime.now();
    final limit = dateKey(
      DateTime(now.year, now.month, now.day - _cacheKeepDays),
    );
    _cafeteriaMenus.removeWhere((m) => m.date.compareTo(limit) < 0);
  }

  void _loadCachedCafeteriaMenus() {
    final rawJson = _cafeteriaBox.get('cached_menus_v5');
    _cafeteriaSyncDate = _cafeteriaBox.get('sync_date_v5');

    if (rawJson == null || rawJson.isEmpty) return;

    try {
      final List<dynamic> decoded = jsonDecode(rawJson);
      _cafeteriaMenus = decoded
          .map((e) => CafeteriaMenu(
                hall: e['hall'] ?? '서관',
                date: e['date'] ?? '',
                dayOfWeek: e['dayOfWeek'] ?? '',
                corner: e['corner'] ?? '중식',
                menuName: e['menuName'] ?? '',
                price: 0,
              ))
          .where((m) => m.date.isNotEmpty && m.menuName.isNotEmpty)
          .toList();
      _pruneOldMenus();
      _isLiveSynced = _cafeteriaMenus.isNotEmpty;
    } catch (_) {
      _cafeteriaMenus = [];
      _isLiveSynced = false;
    }
  }

  Future<void> _saveCachedCafeteriaMenus({bool markSynced = false}) async {
    final encoded = jsonEncode(_cafeteriaMenus
        .map((m) => {
              'hall': m.hall,
              'date': m.date,
              'dayOfWeek': m.dayOfWeek,
              'corner': m.corner,
              'menuName': m.menuName,
              'price': 0,
            })
        .toList());

    await _cafeteriaBox.put('cached_menus_v5', encoded);

    if (markSynced) {
      _cafeteriaSyncDate = _todayKey();
      await _cafeteriaBox.put('sync_date_v5', _cafeteriaSyncDate!);
      _isLiveSynced = _cafeteriaMenus.isNotEmpty;
    }
  }

  /// 공식 식단표 메뉴 직접 입력/수정 반영 (날짜별 저장)
  Future<void> setManualCafeteriaMenu({
    required String hall,
    required DateTime date,
    required String corner,
    required String menuName,
  }) async {
    final key = dateKey(date);
    final cleanCorner = corner.trim().isEmpty ? '중식' : corner.trim();
    final cleanMenu = menuName.trim();

    final index = _cafeteriaMenus.indexWhere(
      (m) => m.hall == hall && m.date == key && m.corner == cleanCorner,
    );

    final updated = CafeteriaMenu(
      hall: hall,
      date: key,
      dayOfWeek: _weekdayLabels[date.weekday - 1],
      corner: cleanCorner,
      menuName: cleanMenu,
      price: 0,
    );

    if (index >= 0) {
      if (cleanMenu.isEmpty) {
        _cafeteriaMenus.removeAt(index);
      } else {
        _cafeteriaMenus[index] = updated;
      }
    } else if (cleanMenu.isNotEmpty) {
      _cafeteriaMenus.add(updated);
    }

    await _saveCachedCafeteriaMenus();
    notifyListeners();
  }

  // =========================================================================
  // [신구대 식단 API]  POST https://www.shingu.ac.kr/ajaxf/FR_BST_SVC/BistroCarteInfo.do
  //  - HTML 파싱 없이 JSON을 받아 날짜별(STD_DT)로 저장
  //  - START_DAY ~ END_DAY(월~금)를 바꿔 어느 주든 조회 가능
  // =========================================================================

  static const String _bistroApiBase =
      'https://www.shingu.ac.kr/ajaxf/FR_BST_SVC';
  static const String _bistroMenuId = '1630';

  /// 웹(크롬)에서 실행할 때 쓰는 중계 서버 주소 (Vercel 프록시).
  /// 끝에 / 없이 입력. 비워 두면 학교 서버를 직접 호출하며, 웹에서는 CORS로 막힐 수 있음.
  static const String webProxyBase = 'https://flutter-jade-alpha.vercel.app';

  // 건물별 식당 코드(BISTRO_SEQ): 서관=7, 미래창의관=5 (학교 사이트에서 확인된 값)
  // 학교 쪽 코드가 바뀌어 비어 있게 되면 BistroInfo.do로 자동 탐색해서 보완함.
  final Map<String, int> _hallSeq = {'서관': 7, '미래창의관': 5};
  bool _hallSeqLoaded = false;
  bool _hallDiscoveryTried = false;
  final Set<String> _unavailableHalls = {};

  final Set<String> _inFlightWeeks = {};
  final Set<String> _loadedWeeks = {};

  /// 서관/미래창의관 식당 코드를 학교 서버에서 찾지 못했는지
  bool isHallUnavailable(String hall) => _unavailableHalls.contains(hall);

  /// 해당 날짜가 속한 주의 월요일 (주말이면 다음 주 월요일)
  static DateTime _mondayOf(DateTime d) {
    final base = d.weekday > 5
        ? DateTime(d.year, d.month, d.day + (8 - d.weekday))
        : DateTime(d.year, d.month, d.day);
    return DateTime(base.year, base.month, base.day - (base.weekday - 1));
  }

  /// API 날짜 형식: 'YYYY.MM.DD'
  static String _apiDate(DateTime d) {
    return '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';
  }

  Map<String, String> _bistroForm(int seq, String startDay, String endDay) {
    return {
      'pageNo': '1',
      'MENU_ID': _bistroMenuId,
      'GBN': '',
      'SITE_NO': '',
      'BOARD_SEQ': '',
      'BISTRO_SEQ': '$seq',
      'START_DAY': startDay,
      'END_DAY': endDay,
      'PREV_START_DAY': '',
      'PREV_END_DAY': '',
      'NEXT_START_DAY': '',
      'NEXT_END_DAY': '',
    };
  }

  /// 학교 식단 API에 POST 요청 후 JSON(Map) 반환, 실패 시 null
  Future<Map<String, dynamic>?> _postBistro(
    String endpoint,
    Map<String, String> fields,
  ) async {
    final target = '$_bistroApiBase/$endpoint';

    // 웹에서는 커스텀 헤더를 붙이면 사전 요청(preflight)이 필요해져서 붙이지 않음
    final headers = <String, String>{
      'Accept': 'application/json, text/javascript, */*; q=0.01',
      if (!kIsWeb) ...{
        'X-Requested-With': 'XMLHttpRequest',
        'Referer': shinguCafeteriaUrl,
        'Origin': 'https://www.shingu.ac.kr',
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
      },
    };

    final attempts = <Uri>[];
    if (kIsWeb && webProxyBase.isNotEmpty) {
      // Vercel 프록시: /api/proxy?e=엔드포인트 형식으로 호출
      attempts.add(Uri.parse('$webProxyBase/api/proxy?e=$endpoint'));
    }
    attempts.add(Uri.parse(target));
    if (kIsWeb) {
      // 웹(크롬)은 CORS에 막힐 수 있어 중계 서버를 마지막 수단으로 시도 (보장되지 않음)
      attempts.add(
        Uri.parse('https://corsproxy.io/?url=${Uri.encodeComponent(target)}'),
      );
    }

    for (final uri in attempts) {
      final tries = kIsWeb ? 1 : 2;
      for (int i = 0; i < tries; i++) {
        try {
          final res = await http
              .post(uri, headers: headers, body: fields)
              .timeout(const Duration(seconds: 10));
          if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
            final decoded = jsonDecode(utf8.decode(res.bodyBytes));
            if (decoded is Map<String, dynamic>) return decoded;
          }
        } catch (_) {}
      }
    }
    return null;
  }

  /// 건물별 식당 코드(BISTRO_SEQ) 준비: 저장된 값 → 없으면 BistroInfo.do로 탐색
  Future<void> _resolveHallSeqs(DateTime monday) async {
    if (!_hallSeqLoaded) {
      _hallSeqLoaded = true;
      final raw = _cafeteriaBox.get('hall_seq_v1');
      if (raw != null && raw.isNotEmpty) {
        try {
          final Map<String, dynamic> saved = jsonDecode(raw);
          saved.forEach((hall, seq) {
            if (seq is int) _hallSeq.putIfAbsent(hall, () => seq);
          });
        } catch (_) {}
      }
    }

    void refreshUnavailable() {
      _unavailableHalls
        ..clear()
        ..addAll(
          ['서관', '미래창의관'].where((h) => !_hallSeq.containsKey(h)),
        );
    }

    if (_hallSeq.containsKey('서관') && _hallSeq.containsKey('미래창의관')) {
      refreshUnavailable();
      return;
    }
    if (_hallDiscoveryTried) {
      return;
    }

    final start = _apiDate(monday);
    final end = _apiDate(DateTime(monday.year, monday.month, monday.day + 4));
    final infos = await Future.wait(
      List.generate(
        20,
        (i) => _postBistro('BistroInfo.do', _bistroForm(i + 1, start, end)),
      ),
    );

    // 응답이 하나도 없으면(네트워크 문제) 다음 동기화 때 다시 탐색
    if (infos.every((e) => e == null)) return;
    _hallDiscoveryTried = true;

    for (final info in infos) {
      final data = info?['data'];
      if (data is! Map) continue;
      final seq = data['BISTRO_SEQ'];
      if (seq is! int) continue;

      final text = '${data['BISTRO_NM'] ?? ''} ${data['LOCATION'] ?? ''}';
      if (text.contains('미래창의관')) {
        _hallSeq['미래창의관'] = seq;
      } else if (text.contains('서관')) {
        _hallSeq['서관'] = seq;
      }
    }

    await _cafeteriaBox.put('hall_seq_v1', jsonEncode(_hallSeq));
    refreshUnavailable();
  }

  List<String> _menuLines(String content) {
    return content
        .split(RegExp(r'[\r\n]+'))
        .map((e) => _cleanMenuItemLine(e.trim()))
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// 한 건물의 한 주(월~금) 식단 조회. 요청/응답 형식 오류면 null
  /// (조식은 제외하고 중식·분식만 저장)
  Future<List<CafeteriaMenu>?> _fetchHallWeek(
    String hall,
    int seq,
    DateTime monday,
  ) async {
    final friday = DateTime(monday.year, monday.month, monday.day + 4);
    final json = await _postBistro(
      'BistroCarteInfo.do',
      _bistroForm(seq, _apiDate(monday), _apiDate(friday)),
    );
    if (json == null) return null;

    final data = json['data'];
    if (data is! List) return null;

    final List<CafeteriaMenu> result = [];

    for (final row in data) {
      if (row is! Map) continue;

      final std = row['STD_DT']?.toString() ?? '';
      if (std.length != 8) continue;
      final y = int.tryParse(std.substring(0, 4));
      final m = int.tryParse(std.substring(4, 6));
      final d = int.tryParse(std.substring(6, 8));
      if (y == null || m == null || d == null) continue;

      final dt = DateTime(y, m, d);
      if (dt.weekday > 5) continue;

      for (int i = 1; i <= 5; i++) {
        final name = row['CARTE${i}_NM']?.toString().trim() ?? '';
        final isWanted =
            name.contains('중식') || name.contains('점심') || name.contains('분식');
        if (!isWanted) continue;

        final lines = _menuLines(row['CARTE${i}_CONT']?.toString() ?? '');
        if (lines.isEmpty) continue;
        // '분식없음' 같은 안내 문구만 있으면 건너뜀
        if (lines.length == 1 && lines.first.contains('없음')) continue;

        // '[한식]' '[양식]' 같은 구분 줄이 있으면 코너를 나눠서 저장
        final sections = <String, List<String>>{};
        String currentCorner = name;
        for (final line in lines) {
          final header = RegExp(r'^\[(한식|양식|일품|특식)\]$').firstMatch(line);
          if (header != null) {
            currentCorner = '$name(${header.group(1)})';
            continue;
          }
          sections.putIfAbsent(currentCorner, () => []).add(line);
        }

        sections.forEach((corner, items) {
          if (items.isEmpty) return;
          result.add(
            CafeteriaMenu(
              hall: hall,
              date: dateKey(dt),
              dayOfWeek: _weekdayLabels[dt.weekday - 1],
              corner: corner,
              menuName: items.join('\n'),
              price: 0,
            ),
          );
        });
      }
    }

    return result;
  }

  /// 새로 파싱한 식단으로 캐시 갱신: 홈페이지에 나온 (건물, 날짜)만 교체하고
  /// 홈페이지에 없는 다른 날짜의 기존 캐시/직접 입력 데이터는 그대로 유지
  void _mergeLiveMenus(List<CafeteriaMenu> fresh) {
    final replacedKeys = fresh.map((m) => '${m.hall}|${m.date}').toSet();
    _cafeteriaMenus.removeWhere(
      (m) => replacedKeys.contains('${m.hall}|${m.date}'),
    );
    _cafeteriaMenus.addAll(fresh);
    _pruneOldMenus();
  }

  /// 해당 날짜가 속한 주의 식단이 이번 실행에서 아직 동기화되지 않았다면 가져옴
  Future<void> ensureWeekLoaded(
    DateTime date, {
    bool autoRetry = false,
  }) async {
    final key = dateKey(_mondayOf(date));
    if (_loadedWeeks.contains(key)) return;
    await fetchLiveCafeteriaMenus(focusDate: date, autoRetry: autoRetry);
  }

  /// 학교 식단 API에서 [focusDate]가 속한 주(월~금)의 서관·미래창의관 식단을 가져와
  /// 날짜별로 저장. [autoRetry]가 true이면 실패 시 4초 뒤 한 번 더 자동 시도
  Future<void> fetchLiveCafeteriaMenus({
    DateTime? focusDate,
    bool autoRetry = false,
  }) async {
    final monday = _mondayOf(focusDate ?? DateTime.now());
    final weekKey = dateKey(monday);
    if (_inFlightWeeks.contains(weekKey)) return;

    _inFlightWeeks.add(weekKey);
    _isLoadingCafeteria = true;
    _lastSyncFailed = false;
    _lastSyncError = null;
    notifyListeners();

    try {
      await _resolveHallSeqs(monday);

      final startKey = dateKey(monday);
      final endKey =
          dateKey(DateTime(monday.year, monday.month, monday.day + 4));

      bool anySuccess = false;

      for (final entry in _hallSeq.entries) {
        final hall = entry.key;
        final list = await _fetchHallWeek(hall, entry.value, monday);
        if (list == null) continue;

        anySuccess = true;

        // 서버가 내용을 준 경우에만 그 주의 해당 건물 캐시를 교체
        // (빈 응답이면 기존 캐시/직접 입력 유지)
        if (list.isNotEmpty) {
          _cafeteriaMenus.removeWhere(
            (m) =>
                m.hall == hall &&
                m.date.compareTo(startKey) >= 0 &&
                m.date.compareTo(endKey) <= 0,
          );
          _cafeteriaMenus.addAll(list);
        }
      }

      if (anySuccess) {
        _pruneOldMenus();
        await _saveCachedCafeteriaMenus(markSynced: true);
        _loadedWeeks.add(weekKey);
      } else {
        _lastSyncFailed = true;
        _lastSyncError = kIsWeb
            ? '학교 서버에 연결하지 못했어요 (크롬 웹은 보안 정책으로 막혀요. 폰/에뮬레이터로 실행해 보세요)'
            : '학교 서버에 연결하지 못했어요 (네트워크를 확인해 주세요)';
      }
    } catch (_) {
      _lastSyncFailed = true;
      _lastSyncError ??= '동기화 중 알 수 없는 오류가 발생했어요';
    } finally {
      _inFlightWeeks.remove(weekKey);
      _isLoadingCafeteria = _inFlightWeeks.isNotEmpty;
      notifyListeners();
    }

    if (_lastSyncFailed && autoRetry) {
      unawaited(
        Future.delayed(
          const Duration(seconds: 4),
          () => fetchLiveCafeteriaMenus(focusDate: focusDate),
        ),
      );
    }
  }

  /// 학교 홈페이지 식단 화면의 글자를 복사해 붙여넣은 텍스트에서 식단을 가져옴
  /// (자동 동기화가 막힐 때의 대체 수단) → 가져온 '일수' 반환, 못 읽으면 0
  Future<int> importMenusFromText(String text, {required String hall}) async {
    final parsed = _parseShinguDateBlocks(text, defaultHall: hall);
    if (parsed.isEmpty) return 0;

    _mergeLiveMenus(parsed);
    await _saveCachedCafeteriaMenus();
    notifyListeners();
    return parsed.map((m) => m.date).toSet().length;
  }

  /// 신구대 공식 식단 페이지의 날짜별 블록(2026.11 / 26 / 목요일 + 조식·중식·분식) 파싱
  /// 페이지에 나온 모든 평일 날짜를 'YYYY-MM-DD' 기준으로 반환
  List<CafeteriaMenu> _parseShinguDateBlocks(
    String html, {
    required String defaultHall,
  }) {
    final List<CafeteriaMenu> results = [];

    // 불필요한 스크립트·스타일·헤더·푸터 제거
    var bodyHtml = html
        .replaceAll(
            RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), '\n')
        .replaceAll(
            RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), '\n')
        .replaceAll(
            RegExp(r'<header[\s\S]*?</header>', caseSensitive: false), '\n')
        .replaceAll(
            RegExp(r'<footer[\s\S]*?</footer>', caseSensitive: false), '\n');

    final lines = _cleanHtmlText(bodyHtml)
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final now = DateTime.now();
    int activeYear = now.year;
    int activeMonth = now.month;
    String activeHall = defaultHall;
    String? activeDate; // 'YYYY-MM-DD' (평일만)
    String? activeMealType;
    String activeCorner = '중식';
    List<String> currentMenuBuffer = [];

    /// 유효한 평일 날짜면 'YYYY-MM-DD', 아니면 null
    String? resolveDate(int y, int m, int d) {
      if (m < 1 || m > 12 || d < 1 || d > 31) return null;
      final dt = DateTime(y, m, d);
      if (dt.month != m || dt.day != d) return null;
      if (dt.weekday > 5) return null;
      return dateKey(dt);
    }

    void flushCurrentMenu() {
      if (activeDate != null &&
          activeMealType == '중식' &&
          currentMenuBuffer.isNotEmpty) {
        final joinedMenu = currentMenuBuffer.join('\n').trim();
        if (joinedMenu.isNotEmpty) {
          final date = activeDate;
          final alreadyExists = results.any(
            (r) =>
                r.hall == activeHall &&
                r.date == date &&
                r.corner == activeCorner &&
                r.menuName == joinedMenu,
          );
          if (!alreadyExists) {
            results.add(
              CafeteriaMenu(
                hall: activeHall,
                date: date,
                dayOfWeek: _weekdayLabels[DateTime.parse(date).weekday - 1],
                corner: activeCorner,
                menuName: joinedMenu,
                price: 0,
              ),
            );
          }
        }
      }
      currentMenuBuffer = [];
    }

    const dayKoreanToShort = {
      '월요일': '월',
      '화요일': '화',
      '수요일': '수',
      '목요일': '목',
      '금요일': '금',
      '토요일': '토',
      '일요일': '일',
    };

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];

      // 건물명 전환 감지
      if (line == '미래창의관' || line == '미래창의관 식당' || line.startsWith('[미래창의관]')) {
        flushCurrentMenu();
        activeHall = '미래창의관';
        continue;
      }
      if (line == '서관' ||
          line == '서관 식당' ||
          line == '학생식당' ||
          line.startsWith('[서관]')) {
        flushCurrentMenu();
        activeHall = '서관';
        continue;
      }

      // 1) '2026.11' 또는 '2026-11' 연·월 헤더 감지
      final ymMatch = RegExp(r'^(20\d{2})[.\-/](\d{1,2})$').firstMatch(line);
      if (ymMatch != null) {
        flushCurrentMenu();
        activeYear = int.parse(ymMatch.group(1)!);
        activeMonth = int.parse(ymMatch.group(2)!);
        activeMealType = null;
        continue;
      }

      // 2) '2026.11.26' 또는 '2026-11-26 (목)' 전체 날짜 감지
      final fullDateMatch =
          RegExp(r'^(20\d{2})[.\-/](\d{1,2})[.\-/](\d{1,2})').firstMatch(line);
      if (fullDateMatch != null) {
        flushCurrentMenu();
        activeYear = int.parse(fullDateMatch.group(1)!);
        activeMonth = int.parse(fullDateMatch.group(2)!);
        final dayNum = int.parse(fullDateMatch.group(3)!);

        activeDate = resolveDate(activeYear, activeMonth, dayNum);
        activeMealType = null;
        continue;
      }

      // 3) 단독 일자 숫자('26') + 다음 줄 '목요일' 패턴 감지 (신구대 공식 페이지 레이아웃)
      final dayOnlyMatch = RegExp(r'^(\d{1,2})일?$').firstMatch(line);
      if (dayOnlyMatch != null && i + 1 < lines.length) {
        final nextLine = lines[i + 1];
        if (dayKoreanToShort.containsKey(nextLine) ||
            RegExp(r'^[월화수목금토일]$').hasMatch(nextLine)) {
          flushCurrentMenu();
          final dayNum = int.parse(dayOnlyMatch.group(1)!);

          activeDate = resolveDate(activeYear, activeMonth, dayNum);
          activeMealType = null;
          i++; // 다음 줄('목요일') 소비
          continue;
        }
      }

      // 4) '11월 26일 (목)' 또는 '11.26 (목)' 패턴 감지
      final mdMatch =
          RegExp(r'^(\d{1,2})[월.\-/]\s*(\d{1,2})일?').firstMatch(line);
      if (mdMatch != null &&
          (line.contains('(') ||
              line.contains('요일') ||
              line.contains('월') ||
              line.contains('.'))) {
        final m = int.tryParse(mdMatch.group(1)!);
        final d = int.tryParse(mdMatch.group(2)!);
        if (m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
          flushCurrentMenu();
          activeMonth = m;
          activeDate = resolveDate(activeYear, activeMonth, d);
          activeMealType = null;
          continue;
        }
      }

      // 5) 식사 구분 배지 감지 (조식 / 중식 / 분식 / 석식)
      // '중식', '중식(한식)', '중식 11:30~13:30' 같은 변형도 허용
      final mealBadge = RegExp(
        r'^(조식|아침|중식|점심|석식|저녁|분식)\s*([\(\[][^\)\]]*[\)\]])?\s*(\d{1,2}:\d{2}.*)?$',
      ).firstMatch(line);
      if (mealBadge != null) {
        flushCurrentMenu();
        final kind = mealBadge.group(1)!;
        if (kind == '조식' || kind == '아침') {
          activeMealType = '조식';
        } else if (kind == '중식' || kind == '점심') {
          activeMealType = '중식';
          activeCorner = '중식${mealBadge.group(2) ?? ''}';
        } else {
          activeMealType = kind;
        }
        continue;
      }

      // 하단 안내문·원산지 문구 도달 시 종료
      if (line.startsWith('원산지') ||
          line.startsWith('※') ||
          line.contains('사정에 따라 변경') ||
          line.contains('COPYRIGHT')) {
        flushCurrentMenu();
        activeMealType = null;
        continue;
      }

      // 평일 날짜의 '중식' 블록 내부인 경우 메뉴 항목 수집
      if (activeDate != null && activeMealType == '중식') {
        final cleanedItem = _cleanMenuItemLine(line);
        if (cleanedItem.isNotEmpty) {
          currentMenuBuffer.add(cleanedItem);
        }
      }
    }

    flushCurrentMenu();
    return results;
  }

  String _cleanMenuItemLine(String rawLine) {
    final cleaned = rawLine
        .replaceAll(RegExp(r'\d{1,2},\d{3}\s*원?'), '')
        .replaceAll(RegExp(r'\d+\s*kcal', caseSensitive: false), '')
        .replaceAll(RegExp(r'\([^)]*산[^)]*\)'), '')
        .trim();

    if (cleaned.isEmpty ||
        cleaned == '-' ||
        cleaned == '미운영' ||
        cleaned == '휴무' ||
        cleaned == '등록된 식단이 없습니다.') {
      return '';
    }
    return cleaned;
  }

  String _cleanHtmlText(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(
            r'</(p|div|li|tr|td|th|dt|dd|span|strong|em|h[1-6])>',
            caseSensitive: false,
          ),
          '\n',
        )
        .replaceAll(RegExp(r'<[^>]*>'), '\n')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s*\n+'), '\n')
        .trim();
  }

  /// 특정 날짜의 식단 조회
  List<CafeteriaMenu> getCafeteriaMenusByDate(String hall, DateTime date) {
    final key = dateKey(date);
    return _cafeteriaMenus
        .where((menu) => menu.hall == hall && menu.date == key)
        .toList();
  }

  /// 특정 날짜에 등록된 식단이 있는지 (날짜 칩 표시용)
  bool hasCafeteriaMenu(String hall, DateTime date) {
    final key = dateKey(date);
    return _cafeteriaMenus.any((m) => m.hall == hall && m.date == key);
  }

  // --- [식당 CRUD] ---
  Future<void> addMeal(Meal meal) async {
    meal.isFavorite = true;
    _allMeals.insert(0, meal);
    await _mealBox.put(meal.id, meal);
    notifyListeners();
  }

  Future<void> updateMeal(Meal updatedMeal) async {
    final index = _allMeals.indexWhere((m) => m.id == updatedMeal.id);
    if (index >= 0) {
      _allMeals[index] = updatedMeal;
    }
    if (_mealBox.containsKey(updatedMeal.id)) {
      await _mealBox.put(updatedMeal.id, updatedMeal);
    }
    notifyListeners();
  }

  Future<void> deleteMeal(String id) async {
    _allMeals.removeWhere((m) => m.id == id);
    await _mealBox.delete(id);
    notifyListeners();
  }

  // --- [자유 메모 CRUD] ---
  Future<void> addMemo(String content) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await _memoBox.put(id, content);
    notifyListeners();
  }

  Future<void> updateMemo(String id, String content) async {
    await _memoBox.put(id, content);
    notifyListeners();
  }

  Future<void> deleteMemo(String id) async {
    await _memoBox.delete(id);
    notifyListeners();
  }

  // --- [식당 저장(즐겨찾기) 및 한줄 메모] ---
  Future<void> toggleFavorite(Meal meal) async {
    if (_mealBox.containsKey(meal.id)) {
      await removeSavedMeal(meal.id);
    } else {
      meal.isFavorite = true;
      await _mealBox.put(meal.id, meal);
      final index = _allMeals.indexWhere((m) => m.id == meal.id);
      if (index >= 0) {
        _allMeals[index].isFavorite = true;
      }
      notifyListeners();
    }
  }

  Future<void> removeSavedMeal(String id) async {
    await _mealBox.delete(id);
    if (id.startsWith('custom_')) {
      _allMeals.removeWhere((m) => m.id == id);
    } else {
      final index = _allMeals.indexWhere((m) => m.id == id);
      if (index >= 0) {
        _allMeals[index].isFavorite = false;
      }
    }
    notifyListeners();
  }

  Future<void> updateNote(String id, String note) async {
    final existingMeal = _mealBox.get(id);
    if (existingMeal != null) {
      existingMeal.userNote = note;
      await existingMeal.save();
    } else {
      final original = _allMeals.firstWhere((m) => m.id == id);
      original.userNote = note;
      original.isFavorite = true;
      await _mealBox.put(id, original);
    }
    notifyListeners();
  }
}
