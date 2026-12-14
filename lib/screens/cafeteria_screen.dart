import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/meal_provider.dart';

class CafeteriaScreen extends StatefulWidget {
  const CafeteriaScreen({super.key});

  @override
  State<CafeteriaScreen> createState() => _CafeteriaScreenState();
}

class _CafeteriaScreenState extends State<CafeteriaScreen>
    with WidgetsBindingObserver {
  static const List<String> _days = ['월', '화', '수', '목', '금'];

  String _selectedHall = '서관';
  late DateTime _today; // 오늘 (시간 제외)
  late DateTime _selectedDate; // 현재 보고 있는 날짜 (항상 평일)

  // ---------------------------------------------------------------------
  // 날짜 유틸
  // ---------------------------------------------------------------------

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// 오늘이 평일이면 오늘, 주말이면 다음 주 월요일
  DateTime _defaultDate(DateTime today) {
    return today.weekday <= 5 ? today : _addDays(today, 8 - today.weekday);
  }

  /// 주어진 평일이 속한 주의 월~금 날짜 5개
  List<DateTime> _weekDatesOf(DateTime date) {
    final monday = _addDays(date, -(date.weekday - 1));
    return List.generate(5, (i) => _addDays(monday, i));
  }

  String _dayLabel(DateTime d) => _days[d.weekday - 1];

  String _formatShort(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';

  /// 평일이 아니면 가까운 월요일로 보정
  DateTime _toWeekday(DateTime d) {
    if (d.weekday <= 5) return d;
    return _addDays(d, 8 - d.weekday);
  }

  String? _relativeLabel(DateTime date) {
    final diff = date.difference(_today).inDays;
    switch (diff) {
      case 0:
        return '오늘';
      case 1:
        return '내일';
      case -1:
        return '어제';
      default:
        return null;
    }
  }

  void _resetToToday() {
    _today = _dateOnly(DateTime.now());
    _selectedDate = _defaultDate(_today);
  }

  // ---------------------------------------------------------------------
  // 라이프사이클 + 동기화
  // ---------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resetToToday();

    WidgetsBinding.instance.addPostFrameCallback((_) => _syncIfNeeded());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 앱을 다시 열었을 때: 날짜가 바뀌었으면 오늘로 맞추고, 필요하면 재동기화
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    final now = _dateOnly(DateTime.now());
    if (!_isSameDate(now, _today)) {
      setState(_resetToToday);
    }
    _syncIfNeeded();
  }

  void _syncIfNeeded() {
    if (!mounted) return;
    final provider = Provider.of<MealProvider>(context, listen: false);
    // 선택한 날짜가 속한 주의 식단을 학교 서버에서 가져옴 (실행당 주 1회)
    provider.ensureWeekLoaded(_selectedDate, autoRetry: true);
  }

  // ---------------------------------------------------------------------
  // 날짜 이동
  // ---------------------------------------------------------------------

  void _moveWeek(int delta) {
    setState(() {
      _selectedDate = _addDays(_selectedDate, 7 * delta);
    });
    _syncIfNeeded();
  }

  void _goToday() {
    setState(() {
      _today = _dateOnly(DateTime.now());
      _selectedDate = _defaultDate(_today);
    });
    _syncIfNeeded();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _addDays(_today, -90),
      lastDate: _addDays(_today, 90),
      selectableDayPredicate: (d) => d.weekday <= 5,
      helpText: '식단을 볼 날짜 선택',
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = _toWeekday(_dateOnly(picked)));
      _syncIfNeeded();
    }
  }

  // ---------------------------------------------------------------------
  // 외부 링크 / 다이얼로그
  // ---------------------------------------------------------------------

  // 신구대학교 식단 홈페이지 바로 연결
  Future<void> _openSchoolHomepage() async {
    final uri = Uri.parse(MealProvider.shinguCafeteriaUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      try {
        await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('학교 홈페이지를 열 수 없습니다. 네트워크를 확인해주세요.')),
          );
        }
      }
    }
  }

  // 공식 식단표 메뉴 직접 입력/수정 다이얼로그 (선택한 날짜 기준으로 저장)
  Future<void> _showEditMenuDialog(
    BuildContext context,
    MealProvider provider, {
    String corner = '중식',
    String currentMenu = '',
  }) async {
    final menuController = TextEditingController(text: currentMenu);
    final targetDate = _selectedDate;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            '$_selectedHall · ${targetDate.month}월 ${targetDate.day}일 (${_dayLabel(targetDate)}) $corner',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: menuController,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            decoration: InputDecoration(
              labelText: '$corner 메뉴 입력',
              hintText: '공식 식단표의 중식 메뉴를 줄바꿈으로 입력하세요.\n(비우고 저장하면 삭제됩니다)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('취소', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('저장'),
            ),
          ],
        );
      },
    );

    final newText = menuController.text;
    menuController.dispose();

    if (confirmed == true) {
      await provider.setManualCafeteriaMenu(
        hall: _selectedHall,
        date: targetDate,
        corner: corner,
        menuName: newText,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newText.trim().isEmpty ? '중식 메뉴가 삭제되었습니다.' : '중식 메뉴가 저장되었습니다.',
            ),
          ),
        );
      }
    }
  }

  // 자동 동기화가 막힐 때: 홈페이지 식단 글자를 복사해 붙여넣어 한 번에 저장
  Future<void> _showImportDialog(MealProvider provider) async {
    final controller = TextEditingController();
    final hall = _selectedHall;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            '$hall 식단 붙여넣기',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '학교 홈페이지 식단 화면의 글자를 복사해서 붙여넣으면 날짜별로 한 번에 저장돼요.',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey[700]),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: controller,
                  minLines: 6,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    hintText: '여기에 붙여넣기',
                    border: OutlineInputBorder(),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      final data = await Clipboard.getData('text/plain');
                      if (data?.text != null) {
                        controller.text = data!.text!;
                      }
                    },
                    icon: const Icon(Icons.content_paste_rounded, size: 16),
                    label: const Text('클립보드에서 붙여넣기'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('취소', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('가져오기'),
            ),
          ],
        );
      },
    );

    final text = controller.text;
    controller.dispose();

    if (confirmed != true || text.trim().isEmpty) return;

    final days = await provider.importMenusFromText(text, hall: hall);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          days > 0
              ? '$hall 식단 $days일치를 저장했어요.'
              : '식단을 읽지 못했어요. 날짜와 \'중식\'이 함께 복사됐는지 확인해 주세요.',
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // UI 조각
  // ---------------------------------------------------------------------

  /// 헤더 날짜 문구 (올해가 아니면 연도 표시, 길이가 길어 잘리지 않게 간결하게)
  String _headerDateText() {
    final d = _selectedDate;
    final prefix = d.year == _today.year ? '' : '${d.year}년 ';
    return '$prefix${d.month}월 ${d.day}일 (${_dayLabel(d)})';
  }

  Widget _buildSyncStatus(MealProvider provider) {
    String text;
    Color color = Colors.grey[600]!;

    if (provider.isLoadingCafeteria) {
      text = '공식 홈페이지와 동기화 중...';
    } else if (provider.lastSyncFailed) {
      text = provider.lastSyncError ?? '동기화 실패 · 저장된 식단을 보여주고 있어요';
      color = Colors.deepOrange;
    } else if (provider.cafeteriaSyncDate != null) {
      final parts = provider.cafeteriaSyncDate!.split('-');
      text = parts.length == 3
          ? '마지막 동기화 ${int.parse(parts[1])}/${int.parse(parts[2])}'
          : '동기화 완료';
    } else {
      text = '아직 동기화되지 않았어요';
    }

    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 11.5, color: color),
    );
  }

  Widget _buildDateHeader(MealProvider provider) {
    final primary = Theme.of(context).primaryColor;
    final isSelectedToday = _isSameDate(_selectedDate, _today);
    final relative = _relativeLabel(_selectedDate);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 16, color: primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _headerDateText(),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (relative != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: primary.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    relative,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (!isSelectedToday)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _goToday,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '오늘로',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: '날짜 선택',
                visualDensity: VisualDensity.compact,
                onPressed: _pickDate,
                icon: Icon(Icons.edit_calendar_rounded, color: primary),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 6),
            child: _buildSyncStatus(provider),
          ),
        ],
      ),
    );
  }

  Widget _buildHallTabs() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: ['서관', '미래창의관'].map((hall) {
          final isSelected = _selectedHall == hall;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedHall = hall),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$hall 식당',
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWeekStrip(MealProvider provider, List<DateTime> weekDates) {
    final primary = Theme.of(context).primaryColor;

    return Column(
      children: [
        // 주 이동 (< 11.23 ~ 11.27 >)
        Row(
          children: [
            IconButton(
              tooltip: '이전 주',
              visualDensity: VisualDensity.compact,
              onPressed: () => _moveWeek(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                '${_formatShort(weekDates.first)} ~ ${_formatShort(weekDates.last)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
            ),
            IconButton(
              tooltip: '다음 주',
              visualDensity: VisualDensity.compact,
              onPressed: () => _moveWeek(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),

        // 월 ~ 금 날짜 칩 (메뉴가 있는 날은 하단 점 표시)
        Row(
          children: List.generate(weekDates.length, (index) {
            final date = weekDates[index];
            final isSelected = _isSameDate(date, _selectedDate);
            final isTodayChip = _isSameDate(date, _today);
            final hasMenu = provider.hasCafeteriaMenu(_selectedHall, date);

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDate = date),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? primary : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: isTodayChip && !isSelected
                          ? Border.all(color: primary, width: 1.5)
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(
                          _days[index],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}일',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isTodayChip
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected
                                ? Colors.white.withAlpha(230)
                                : (isTodayChip ? primary : Colors.grey[600]),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasMenu
                                ? (isSelected ? Colors.white : primary)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildEmptyState(MealProvider provider) {
    final primary = Theme.of(context).primaryColor;

    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.restaurant_menu_rounded,
                size: 36, color: Colors.grey[400]),
            const SizedBox(height: 10),
            Text(
              '${_selectedDate.month}월 ${_selectedDate.day}일 (${_dayLabel(_selectedDate)}) $_selectedHall\n등록된 중식 식단이 없습니다.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
            if (provider.isHallUnavailable(_selectedHall)) ...[
              const SizedBox(height: 8),
              Text(
                '학교 서버에서 $_selectedHall 식당 정보를 찾지 못했어요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
            if (provider.lastSyncError != null) ...[
              const SizedBox(height: 8),
              Text(
                provider.lastSyncError!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _openSchoolHomepage,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('공식 식단표 확인'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _showEditMenuDialog(context, provider),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('직접 입력'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _showImportDialog(provider),
                  icon: const Icon(Icons.content_paste_rounded, size: 16),
                  label: const Text('붙여넣기로 가져오기'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuList(MealProvider provider, List<dynamic> menus) {
    final primary = Theme.of(context).primaryColor;

    return RefreshIndicator(
      onRefresh: () =>
          provider.fetchLiveCafeteriaMenus(focusDate: _selectedDate),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: menus.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = menus[index];
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(8),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.corner,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _showEditMenuDialog(
                        context,
                        provider,
                        corner: item.corner,
                        currentMenu: item.menuName,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: Colors.grey[500],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.menuName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // build
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MealProvider>(context);
    final menus =
        provider.getCafeteriaMenusByDate(_selectedHall, _selectedDate);
    final weekDates = _weekDatesOf(_selectedDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text(
          '🍽️ 서관 · 미래창의관 점심 식단',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: true,
        toolbarHeight: 48,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          PopupMenuButton<String>(
            tooltip: '더보기',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'homepage') {
                _openSchoolHomepage();
              } else if (value == 'import') {
                _showImportDialog(provider);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'homepage',
                child: Text('학교 홈페이지에서 보기'),
              ),
              PopupMenuItem(
                value: 'import',
                child: Text('식단 붙여넣기로 가져오기'),
              ),
            ],
          ),
          IconButton(
            tooltip: '공식 홈페이지 식단 새로고침',
            onPressed: provider.isLoadingCafeteria
                ? null
                : () async {
                    await provider.fetchLiveCafeteriaMenus(
                      focusDate: _selectedDate,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            provider.lastSyncFailed
                                ? (provider.lastSyncError ??
                                    '학교 서버 응답이 지연되고 있습니다. 홈페이지 버튼을 확인해주세요.')
                                : '공식 홈페이지 중식 식단과 동기화되었습니다.',
                          ),
                        ),
                      );
                    }
                  },
            icon: provider.isLoadingCafeteria
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // 1. 선택된 날짜 + 동기화 상태 + 날짜 선택
                _buildDateHeader(provider),
                const SizedBox(height: 12),

                // 2. 건물 선택 탭 (서관 / 미래창의관)
                _buildHallTabs(),
                const SizedBox(height: 8),

                // 3. 주 이동 + 날짜 연동 요일 선택 (월 ~ 금)
                _buildWeekStrip(provider, weekDates),
                const SizedBox(height: 12),

                // 4. 선택한 날짜의 점심 식단
                Expanded(
                  child: provider.isLoadingCafeteria && menus.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : menus.isEmpty
                          ? _buildEmptyState(provider)
                          : _buildMenuList(provider, menus),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
