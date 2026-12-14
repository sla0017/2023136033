import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/meal.dart';
import '../providers/meal_provider.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  // ==================================
  // 네이버 지도 실행 (모바일 앱 우선 -> 웹 브라우저 전환)
  // ==================================

  Future<void> _openNaverMap(BuildContext context, Meal meal) async {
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
        // 네이버 지도 앱 미설치 시 2단계 웹 브라우저로 자동 전환
      }
    }

    // 2단계: 모바일 웹 지도 열기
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
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('네이버 지도를 열 수 없습니다. 네트워크 상태를 확인해주세요.'),
            ),
          );
        }
      }
    }
  }

  // ==================================
  // 새로운 메모 작성 및 기존 메모 수정
  // ==================================

  Future<void> _showMemoDialog(
    BuildContext context,
    MealProvider provider, {
    String? memoId,
    String? currentMemo,
  }) async {
    final controller = TextEditingController(
      text: currentMemo ?? '',
    );

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            memoId == null ? '새 메모 작성' : '메모 수정',
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: TextField(
              controller: controller,
              autofocus: true,
              minLines: 8,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              textAlignVertical: TextAlignVertical.top,
              decoration: const InputDecoration(
                hintText: '자유롭게 메모를 작성해 보세요.\n\n'
                    '예시)\n'
                    '가보고 싶은 식당\n'
                    '먹고 싶은 메뉴\n'
                    '친구와의 약속\n'
                    '장보기 목록',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text,
                );
              },
              child: const Text('저장'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result == null) return;

    if (!context.mounted) return;

    if (result.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('내용을 입력해 주세요.'),
        ),
      );

      return;
    }

    // 새 메모 저장
    if (memoId == null) {
      await provider.addMemo(result);
    } else {
      // 기존 메모 수정
      await provider.updateMemo(
        memoId,
        result,
      );
    }
  }

  // ==================================
  // 식당별 기존 메모 수정
  // ==================================

  Future<void> _showMealNoteDialog(
    BuildContext context,
    MealProvider provider,
    String id,
    String? currentNote,
  ) async {
    final controller = TextEditingController(
      text: currentNote ?? '',
    );

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('식당 메모 작성'),
          content: TextField(
            controller: controller,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: '예: 점심 대기시간 10분, 순두부찌개 추천',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text,
                );
              },
              child: const Text('저장'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result != null) {
      await provider.updateNote(
        id,
        result,
      );
    }
  }

  // ==================================
  // 자유 메모 삭제 확인
  // ==================================

  Future<void> _confirmDeleteMemo(
    BuildContext context,
    MealProvider provider,
    String memoId,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('메모 삭제'),
          content: const Text(
            '이 메모를 삭제할까요?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await provider.deleteMemo(memoId);
    }
  }

  // ==================================
  // 저장한 식당 삭제 확인
  // ==================================

  Future<void> _confirmDeleteSavedMeal(
    BuildContext context,
    MealProvider provider,
    Meal meal,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('저장한 식당 삭제'),
          content: Text(
            '\'${meal.name}\'을(를) 저장 목록에서 삭제할까요?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await provider.removeSavedMeal(meal.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('\'${meal.name}\'이(가) 저장 목록에서 삭제되었습니다.'),
          ),
        );
      }
    }
  }

  // ==================================
  // 메인 화면
  // ==================================

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MealProvider>(context);

    final savedMeals = provider.savedMeals;

    final memoEntries = provider.savedMemos.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),

      // 오른쪽 아래 플러스 버튼
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showMemoDialog(context, provider);
        },
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('메모 추가'),
      ),

      // 메모와 저장한 식당이 없을 때
      body: memoEntries.isEmpty && savedMeals.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  '저장된 밥집이나 메모가 없습니다.\n'
                  '아래 메모 추가 버튼을 눌러 자유롭게 작성해 보세요!',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                12,
                12,
                12,
                90,
              ),
              children: [
                // ==================================
                // 내가 작성한 자유 메모
                // ==================================

                if (memoEntries.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      4,
                      8,
                      4,
                      4,
                    ),
                    child: Text(
                      '내 메모',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...memoEntries.map((entry) {
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        vertical: 6,
                      ),
                      child: ListTile(
                        isThreeLine: true,

                        leading: const CircleAvatar(
                          child: Icon(
                            Icons.note_alt_outlined,
                          ),
                        ),

                        title: const Text(
                          '개인 메모',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        subtitle: Text(
                          entry.value,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                        ),

                        // 수정 및 삭제 버튼
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '수정',
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.deepOrange,
                                size: 20,
                              ),
                              onPressed: () {
                                _showMemoDialog(
                                  context,
                                  provider,
                                  memoId: entry.key,
                                  currentMemo: entry.value,
                                );
                              },
                            ),
                            IconButton(
                              tooltip: '삭제',
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                              ),
                              onPressed: () {
                                _confirmDeleteMemo(
                                  context,
                                  provider,
                                  entry.key,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],

                // ==================================
                // 저장한 식당 목록
                // ==================================

                if (savedMeals.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      4,
                      20,
                      4,
                      4,
                    ),
                    child: Text(
                      '저장한 식당',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...savedMeals.map((meal) {
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        vertical: 6,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            meal.category.substring(0, 1),
                          ),
                        ),
                        title: Text(
                          meal.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${meal.price}원 · 도보 ${meal.distance.toInt()}분',
                            ),
                            if (meal.userNote != null &&
                                meal.userNote!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 4,
                                ),
                                child: Text(
                                  '📝 ${meal.userNote}',
                                  style: const TextStyle(
                                    color: Colors.blueGrey,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '네이버 지도 보기',
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.map_outlined,
                                color: Color(0xFF03C75A),
                                size: 21,
                              ),
                              onPressed: () => _openNaverMap(context, meal),
                            ),
                            IconButton(
                              tooltip: '식당 메모 수정',
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.edit_note,
                                color: Colors.deepOrange,
                                size: 22,
                              ),
                              onPressed: () {
                                _showMealNoteDialog(
                                  context,
                                  provider,
                                  meal.id,
                                  meal.userNote,
                                );
                              },
                            ),
                            IconButton(
                              tooltip: '저장 삭제',
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.grey,
                                size: 21,
                              ),
                              onPressed: () {
                                _confirmDeleteSavedMeal(
                                  context,
                                  provider,
                                  meal,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }
}
