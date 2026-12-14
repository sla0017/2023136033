import 'package:flutter/material.dart';

void main() {
  runApp(const NoticeApp());
}

class NoticeApp extends StatelessWidget {
  const NoticeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: NoticeScreen());
  }
}

// 화면 상태 enum 정의
enum NoticeState { idle, loading, success, failure }

class NoticeScreen extends StatefulWidget {
  const NoticeScreen({super.key});

  @override
  State<NoticeScreen> createState() => _NoticeScreenState();
}

class _NoticeScreenState extends State<NoticeScreen> {
  NoticeState _state = NoticeState.idle;
  String? _notice;
  String? _error;
  bool _simulateFailure = false; // 실패 ON/OFF 스위치
  int _requestCount = 0; // 요청 횟수 확인용

  // 공지 불러오기 함수 (이 부분의 3가지 TODO만 수정한 코드입니다)
  Future<void> loadNotice() async {
    // 중복 요청 방지 (AC5)
    if (_state == NoticeState.loading) return;

    setState(() {
      // TODO_START: 임시값 idle을 loading으로 바꿉니다. 이전 결과와 오류를 지우는 코드는 이미 제공합니다.
      _state = NoticeState.loading;
      _notice = null;
      _error = null;
      _requestCount++; // 요청 횟수 증가
    });

    try {
      // 1초 대기 및 응답 대기 (모의 서비스 유지)
      final text = await fetchNotice(_simulateFailure);

      // 화면 수명 확인 (mounted 검사 유지)
      if (!mounted) return;

      setState(() {
        // TODO_SUCCESS: 받은 text를 _notice에 저장하고 success로 바꿉니다.
        _notice = text;
        _state = NoticeState.success;
      });
    } catch (error) {
      // 오류 로그 유지
      debugPrint('Error: $error');

      // 화면 수명 확인 (mounted 검사 유지)
      if (!mounted) return;

      setState(() {
        // TODO_FAILURE: _error에 '공지를 불러오지 못했습니다.'를 저장하고 failure로 바꿉니다.
        _error = '공지를 불러오지 못했습니다.';
        _state = NoticeState.failure;
      });
    }
  }

  // 모의 서비스 함수 (수정 금지 조건 준수)
  Future<String> fetchNotice(bool isFailure) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (isFailure) {
      throw Exception('Network Error');
    }
    return '6주차 실습 자료가 열렸습니다.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('6주차 비동기 공지 앱')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 실패 상태 스위치 (수정 금지 조건 준수)
            Row(
              children: [
                const Text('실패 ON/OFF: '),
                Switch(
                  value: _simulateFailure,
                  onChanged: (val) {
                    setState(() {
                      _simulateFailure = val;
                    });
                  },
                ),
              ],
            ),
            Text(
              '요청 횟수: $_requestCount',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // 상태별 UI 표시
            if (_state == NoticeState.idle)
              const Text('공지를 요청해주세요.', style: TextStyle(fontSize: 16)),
            if (_state == NoticeState.loading)
              const Center(child: CircularProgressIndicator()), // 진행 표시 (AC1)
            if (_state == NoticeState.success)
              Text(
                '$_notice',
                style: const TextStyle(color: Colors.blue, fontSize: 18),
              ), // 성공 표시 (AC2)
            if (_state == NoticeState.failure)
              Text(
                '$_error',
                style: const TextStyle(color: Colors.red, fontSize: 18),
              ), // 오류 표시 (AC3)

            const Spacer(),

            // 요청/재시도 버튼
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                // 로딩 중에는 onPressed를 null로 주어 버튼 잠금 (AC1, AC5)
                onPressed: _state == NoticeState.loading ? null : loadNotice,
                child: Text(
                  _state == NoticeState.failure ? '다시 시도' : '공지 불러오기',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
